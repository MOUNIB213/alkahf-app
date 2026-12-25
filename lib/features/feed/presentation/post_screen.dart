import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design/components.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../core/errors.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/format.dart';
import '../../../core/ui/send_bar.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import '../../people/presentation/report_sheet.dart';
import 'feed_screen.dart';
import 'post_actions.dart';
import 'post_slab.dart';

/// المنشور كاملًا وتعليقاته حيّة.
class PostScreen extends ConsumerStatefulWidget {
  const PostScreen({super.key, required this.postKey});
  final PostKey postKey;

  @override
  ConsumerState<PostScreen> createState() => _PostScreenState();
}

class _PostScreenState extends ConsumerState<PostScreen> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  CaveComment? _replyTo;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _send(Post post) async {
    final text = _text.text.trim();
    if (text.isEmpty || _busy) return;
    setState(() => _busy = true);
    final reply = _replyTo;
    final ok = await attempt(
      context,
      () => ref
          .read(backendProvider)
          .addComment(
            post,
            text,
            parentId: reply?.parentId ?? reply?.id,
            replyToUserId: reply?.authorId,
          ),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!ok) return;
      _replyTo = null;
      _text.clear();
    });
  }

  Future<void> _menu(Post post, CaveComment c) async {
    final s = CaveStrings.of(context);
    final me = ref.read(meProvider)!;
    final mine = c.authorId == me.id;
    final action = await showCaveActions(context, [
      SheetAction('reply', LucideIcons.reply, s.commentReply),
      if (!mine) SheetAction('report', LucideIcons.flag, s.report),
      if (mine || post.authorId == me.id || me.isAdmin)
        SheetAction('delete', LucideIcons.trash2, s.delete, danger: true),
    ]);
    if (action == null || !mounted) return;
    switch (action) {
      case 'reply':
        _reply(c);
      case 'report':
        await showReportSheet(
          context,
          kind: 'comment',
          targetId: c.id,
          targetPath: '${postPath(post)}/comments/${c.id}',
          authorId: c.authorId,
          authorName: c.authorName,
          excerpt: c.text,
        );
      case 'delete':
        final ok = await confirmCave(
          context,
          title: s.commentDeleteTitle,
          body: c.text,
          action: s.delete,
        );
        if (ok && mounted) {
          await attempt(
            context,
            () => ref.read(backendProvider).deleteComment(post, c),
          );
        }
    }
  }

  void _reply(CaveComment c) {
    setState(() => _replyTo = c);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final s = CaveStrings.of(context);
    final value = ref.watch(postProvider(widget.postKey));
    // من أُخرج من جمهور منشور خاص يرفضه الخادم: الجواب نفسه، لم يعد هنا.
    final gone =
        value.hasError && caveErrorOf(value.error!) == CaveError.notAllowed;
    final post = value.value;
    final pinned = ref.watch(pinnedPostProvider).value?.id == widget.postKey.id;
    return CavePage(
      title: s.postTitle,
      surface: false,
      bottom: post == null
          ? null
          : SendBar(
              controller: _text,
              focus: _focus,
              hint: s.commentHint,
              busy: _busy,
              maxLength: 2000,
              onSend: () => _send(post),
              above: _replyTo == null
                  ? null
                  : ReplyStrip(
                      title: s.commentReplyTo(_replyTo!.authorName),
                      body: _replyTo!.text,
                      onCancel: () => setState(() => _replyTo = null),
                    ),
            ),
      body: gone || (value.hasValue && post == null)
          ? CaveEmpty(
              icon: LucideIcons.fileX,
              title: s.postGoneTitle,
              body: s.postGoneBody,
            )
          : CaveAsync(
              value: value,
              onRetry: () => ref.invalidate(postProvider(widget.postKey)),
              loading: const PostBones(image: true),
              builder: (_) => ListView(
                children: [
                  PostSlab(post: post!, open: true, pinned: pinned),
                  SectionTitle(s.commentsTitle),
                  _comments(s, post),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  Widget _comments(CaveStrings s, Post post) => CaveAsync(
    value: ref.watch(commentsProvider(widget.postKey)),
    onRetry: () => ref.invalidate(commentsProvider(widget.postKey)),
    loading: const RowBones(rows: 3),
    builder: (all) {
      if (all.isEmpty) {
        return CaveNotice(
          icon: LucideIcons.messageCircle,
          title: s.commentsEmptyTitle,
          body: s.commentsEmptyBody,
        );
      }
      final ids = {for (final c in all) c.id};
      final roots = [
        // رد حُذف أصله يبقى ظاهرًا وحده.
        for (final c in all)
          if (c.parentId == null || !ids.contains(c.parentId)) c,
      ];
      return Column(
        children: [
          for (final c in roots) ...[
            _Comment(c, onReply: () => _reply(c), onMenu: () => _menu(post, c)),
            for (final r in all)
              if (r.parentId == c.id)
                _Comment(
                  r,
                  nested: true,
                  onReply: () => _reply(r),
                  onMenu: () => _menu(post, r),
                ),
          ],
        ],
      );
    },
  );
}

class _Comment extends ConsumerWidget {
  const _Comment(
    this.c, {
    required this.onReply,
    required this.onMenu,
    this.nested = false,
  });
  final CaveComment c;
  final bool nested;
  final VoidCallback onReply, onMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final name = ref.watch(memberProvider(c.authorId))?.name ?? c.authorName;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(nested ? 58 : 16, 6, 16, 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CavePressable(
            onTap: c.authorId == ref.watch(myIdProvider)
                ? null
                : () => context.push(Routes.friend(c.authorId)),
            label: name,
            child: MemberAvatar(
              id: c.authorId,
              name: c.authorName,
              size: nested ? 30 : 36,
              showOnline: false,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CavePressable(
                  onTap: onMenu,
                  onLongPress: onMenu,
                  tilt: .01,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(13, 8, 13, 10),
                    decoration: BoxDecoration(
                      color: t.surface,
                      borderRadius: BorderRadius.circular(CaveSpace.rControl),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: CaveType.label.copyWith(color: t.ink),
                        ),
                        Text(
                          c.text,
                          style: CaveType.body.copyWith(
                            color: t.ink,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    const SizedBox(width: 13),
                    Text(
                      agoOf(s, c.createdAt),
                      style: CaveType.caption.copyWith(color: t.inkMute),
                    ),
                    CavePressable(
                      onTap: onReply,
                      tilt: 0,
                      child: SizedBox(
                        height: 48,
                        width: 56,
                        child: Center(
                          child: Text(
                            s.commentReply,
                            style: CaveType.caption.copyWith(
                              color: t.steel,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
