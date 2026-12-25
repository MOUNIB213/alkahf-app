import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lucide_icons_flutter/lucide_icons_600.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../core/media.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/format.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import 'album.dart';
import 'post_actions.dart';

(IconData, String) audienceOf(CaveStrings s, PostAudience a) => switch (a) {
  PostAudience.all => (LucideIcons.users, s.audienceAll),
  PostAudience.close => (LucideIcons.lock, s.audienceClose),
  PostAudience.custom => (LucideIcons.userCheck, s.audienceCustom),
  PostAudience.me => (LucideIcons.eyeOff, s.audienceMe),
};

/// منشور: لوح حجر بعرض الشاشة. الإعجاب والحفظ يظهران فورًا ويعودان إن رُفضا.
class PostSlab extends ConsumerStatefulWidget {
  const PostSlab({
    super.key,
    required this.post,
    this.pinned = false,
    this.open = false,
  });
  final Post post;
  final bool pinned;

  /// داخل صفحة المنشور نفسها: النص كامل، ولا فتح من جديد.
  final bool open;

  @override
  ConsumerState<PostSlab> createState() => _PostSlabState();
}

class _PostSlabState extends ConsumerState<PostSlab>
    with SingleTickerProviderStateMixin {
  late final _beat = AnimationController(
    vsync: this,
    duration: CaveMotion.move,
    value: 1,
  );

  /// ما ضغطه المستخدم ولم يؤكده الخادم بعد؛ null = لا شيء معلق.
  ({String? reaction})? _reacting;
  bool? _saving;
  bool _expanded = false;

  Post get post => widget.post;
  String get _myId => ref.read(myIdProvider) ?? '';

  @override
  void didUpdateWidget(PostSlab old) {
    super.didUpdateWidget(old);
    if (old.post.id != post.id) {
      _reacting = null;
      _saving = null;
      _expanded = false;
      return;
    }
    if (_reacting?.reaction == post.reactionOf(_myId)) _reacting = null;
    if (_saving == post.savedBy.contains(_myId)) _saving = null;
  }

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  Future<void> _react(String? key) async {
    setState(() => _reacting = (reaction: key));
    if (!CaveMotion.off(context)) _beat.forward(from: 0);
    final ok = await attempt(
      context,
      () => ref.read(backendProvider).reactPost(post, key),
    );
    if (!ok && mounted) setState(() => _reacting = null);
  }

  Future<void> _save(bool on) async {
    setState(() => _saving = on);
    final ok = await attempt(
      context,
      () => ref.read(backendProvider).toggleSavePost(post),
    );
    if (!ok && mounted) setState(() => _saving = null);
  }

  Future<void> _pickReaction(String? current) async {
    final key = await showCaveSheet<String>(
      context,
      (context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 8, 14),
        child: ReactionBar(
          current: current,
          onPick: (k) => Navigator.pop(context, k),
        ),
      ),
    );
    if (key != null && mounted) await _react(key == current ? null : key);
  }

  void _openPost() {
    if (!widget.open) context.push(Routes.post(post));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final myId = ref.watch(myIdProvider) ?? '';
    final server = post.reactionOf(myId);
    final mine = _reacting == null ? server : _reacting!.reaction;
    final saved = _saving ?? post.savedBy.contains(myId);
    final likes =
        post.likes.length + (mine == null ? 0 : 1) - (server == null ? 0 : 1);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      color: t.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.pinned) _pinned(t, s),
          _head(t, s),
          if (post.text.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: _PostText(
                post: post,
                expanded: widget.open || _expanded,
                onExpand: () => setState(() => _expanded = true),
              ),
            ),
          if (post.albumSize > 0)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: PostAlbum(post: post),
            ),
          if (post.videoB64 != null) _oldVideo(t, s),
          if (likes + post.commentCount > 0) _counts(t, s, likes),
          _actions(t, s, mine, saved),
        ],
      ),
    );
  }

  Widget _pinned(CaveTokens t, CaveStrings s) => Container(
    color: t.amberTint,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Row(
      children: [
        Icon(LucideIcons.pin, size: 15, color: t.amberInk),
        const SizedBox(width: 7),
        Text(
          s.pinnedByAdmin,
          style: CaveType.caption.copyWith(
            color: t.amberInk,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );

  Widget _head(CaveTokens t, CaveStrings s) {
    final author = ref.watch(memberProvider(post.authorId));
    final (icon, audience) = audienceOf(s, post.audience);
    final meta = CaveType.caption.copyWith(color: t.inkMute);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 6, 0),
      child: Row(
        children: [
          Expanded(
            child: CavePressable(
              onTap: () => post.authorId == ref.read(myIdProvider)
                  ? context.go(Routes.me)
                  : context.push(Routes.friend(post.authorId)),
              tilt: .01,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 2),
                child: Row(
                  children: [
                    MemberAvatar(id: post.authorId, name: post.authorName),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            author?.name ?? post.authorName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: CaveType.title.copyWith(
                              color: t.ink,
                              height: 1.4,
                            ),
                          ),
                          Row(
                            children: [
                              Text(agoOf(s, post.createdAt), style: meta),
                              const SizedBox(width: 8),
                              Icon(icon, size: 13, color: t.inkMute),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  post.editedAt > 0
                                      ? '$audience، ${s.postEdited}'
                                      : audience,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: meta,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          CavePressable(
            onTap: () =>
                showPostMenu(context, ref, post, pinned: widget.pinned),
            label: s.postMenu,
            child: SizedBox.square(
              dimension: 48,
              child: Icon(LucideIcons.ellipsis, color: t.inkSoft),
            ),
          ),
        ],
      ),
    );
  }

  /// فيديوهات v4.1 محفوظة في منشوراتها؛ لا نحذفها ولا ندّعي تشغيلها هنا.
  Widget _oldVideo(CaveTokens t, CaveStrings s) => CaveRow(
    leading: Icon(LucideIcons.video, color: t.inkSoft),
    title: s.postVideo,
    trailing: Icon(LucideIcons.download, color: t.steel),
    onTap: () => attempt(context, () async {
      final saved = await saveB64File(post.videoB64, 'alkahf-${post.id}.mp4');
      if (saved && mounted) showCaveToast(context, s.fileSaved);
    }),
  );

  Widget _counts(CaveTokens t, CaveStrings s, int likes) {
    final style = CaveType.caption.copyWith(color: t.inkMute);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          CavePressable(
            onTap: post.likes.isEmpty
                ? null
                : () => showReactions(context, post),
            tilt: 0,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Text(s.likesCount(likes), style: style),
            ),
          ),
          CavePressable(
            onTap: widget.open ? null : _openPost,
            tilt: 0,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Text(s.commentsCount(post.commentCount), style: style),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actions(CaveTokens t, CaveStrings s, String? mine, bool saved) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
        child: Row(
          children: [
            _action(
              t,
              ScaleTransition(
                scale: Tween(begin: .82, end: 1.0).animate(
                  CurvedAnimation(parent: _beat, curve: CaveMotion.curve),
                ),
                child: Icon(
                  reactionIcon(mine ?? '❤️', on: mine != null),
                  size: 20,
                  color: mine != null ? t.steel : t.inkSoft,
                ),
              ),
              mine == null || mine == '❤️' ? s.like : reactionLabel(s, mine),
              mine != null,
              () => _react(mine == null ? '❤️' : null),
              hold: () => _pickReaction(mine),
            ),
            _action(
              t,
              Icon(LucideIcons.messageCircle, size: 20, color: t.inkSoft),
              s.comment,
              false,
              widget.open ? null : _openPost,
            ),
            if (!post.isRestricted)
              _action(
                t,
                Icon(LucideIcons.send, size: 20, color: t.inkSoft),
                s.share,
                false,
                () => sharePost(context, ref, post),
              ),
            _action(
              t,
              Icon(
                saved ? LucideIcons600.bookmark : LucideIcons.bookmark,
                size: 20,
                color: saved ? t.steel : t.inkSoft,
              ),
              s.save,
              saved,
              () => _save(!saved),
            ),
          ],
        ),
      );

  Widget _action(
    CaveTokens t,
    Widget icon,
    String label,
    bool on,
    VoidCallback? tap, {
    VoidCallback? hold,
  }) => Expanded(
    child: CavePressable(
      onTap: tap,
      onLongPress: hold,
      selected: on,
      child: SizedBox(
        height: 48,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: CaveType.caption.copyWith(
                  color: on ? t.steel : t.inkSoft,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// نص المنشور: يُطوى إن طال، والإشارات إلى الأصدقاء بارزة.
class _PostText extends ConsumerWidget {
  const _PostText({
    required this.post,
    required this.expanded,
    required this.onExpand,
  });
  final Post post;
  final bool expanded;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.cave;
    final style = CaveType.body.copyWith(color: t.ink);
    final people = ref.watch(memberMapProvider);
    final names = [
      // منشورات v4.1 تحمل الأسماء نفسها بدل المعرّفات.
      for (final m in post.mentions) RegExp.escape(people[m]?.name ?? m),
    ]..removeWhere((n) => n.isEmpty);
    final spans = <TextSpan>[];
    if (names.isEmpty) {
      spans.add(TextSpan(text: post.text));
    } else {
      post.text.splitMapJoin(
        RegExp('@(?:${names.join('|')})'),
        onMatch: (m) {
          spans.add(
            TextSpan(
              text: m[0],
              style: TextStyle(color: t.steel, fontWeight: FontWeight.w600),
            ),
          );
          return '';
        },
        onNonMatch: (x) {
          spans.add(TextSpan(text: x));
          return '';
        },
      );
    }
    final long =
        post.text.length > 420 || '\n'.allMatches(post.text).length > 9;
    final folded = long && !expanded;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(children: spans, style: style),
          maxLines: folded ? 8 : null,
          overflow: folded ? TextOverflow.fade : null,
        ),
        if (folded)
          CavePressable(
            onTap: onExpand,
            tilt: 0,
            child: SizedBox(
              height: 48,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  CaveStrings.of(context).showMore,
                  style: CaveType.label.copyWith(color: t.steel),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
