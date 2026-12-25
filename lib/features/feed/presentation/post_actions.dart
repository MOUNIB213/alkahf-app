import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design/tokens.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import '../../chat/presentation/conversation_names.dart';
import '../../people/presentation/report_sheet.dart';

String postPath(Post p) =>
    '${p.isRestricted ? 'privatePosts' : 'posts'}/${p.id}';

/// ما يراه كل دور: صاحبه يعدّل ويحذف، والمدير يثبّت ويحذف، وغيرهما يبلّغ.
Future<void> showPostMenu(
  BuildContext context,
  WidgetRef ref,
  Post post, {
  required bool pinned,
}) async {
  final s = CaveStrings.of(context);
  final me = ref.read(meProvider);
  if (me == null) return;
  final b = ref.read(backendProvider);
  final mine = post.authorId == me.id;
  final action = await showCaveActions(context, [
    if (mine) SheetAction('edit', LucideIcons.pencil, s.edit),
    if (!post.isRestricted) SheetAction('share', LucideIcons.send, s.postShare),
    if (me.isAdmin && !post.isRestricted)
      SheetAction(
        'pin',
        pinned ? LucideIcons.pinOff : LucideIcons.pin,
        pinned ? s.postUnpin : s.postPin,
      ),
    if (!mine) SheetAction('report', LucideIcons.flag, s.report),
    if (mine || me.isAdmin)
      SheetAction('delete', LucideIcons.trash2, s.delete, danger: true),
  ]);
  if (action == null || !context.mounted) return;
  switch (action) {
    case 'edit':
      await context.push(Routes.compose, extra: post);
    case 'share':
      await sharePost(context, ref, post);
    case 'pin':
      await attempt(context, () => b.pinPost(pinned ? null : post.id));
    case 'report':
      await showReportSheet(
        context,
        kind: 'post',
        targetId: post.id,
        targetPath: postPath(post),
        authorId: post.authorId,
        authorName: post.authorName,
        excerpt: post.text,
      );
    case 'delete':
      final ok = await confirmCave(
        context,
        title: s.postDeleteTitle,
        body: s.postDeleteBody,
        action: s.delete,
      );
      if (ok && context.mounted) {
        await attempt(context, () => b.deletePost(post));
      }
  }
}

/// إرسال منشور عام إلى محادثة قائمة. الخاص لا يخرج من جمهوره.
Future<void> sharePost(BuildContext context, WidgetRef ref, Post post) async {
  final s = CaveStrings.of(context);
  final id = await showCaveSheet<String>(
    context,
    (context) => SizedBox(
      height: MediaQuery.sizeOf(context).height * .7,
      child: Consumer(
        builder: (context, ref, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Text(
                s.postShare,
                style: CaveType.heading.copyWith(color: context.cave.ink),
              ),
            ),
            Expanded(
              child: CaveAsync(
                value: ref.watch(conversationsProvider),
                onRetry: () => ref.invalidate(conversationsProvider),
                builder: (all) => all.isEmpty
                    ? CaveEmpty(
                        icon: LucideIcons.messageCircle,
                        title: s.chatsEmptyTitle,
                        body: s.chatsEmptyBody,
                      )
                    : ListView(
                        children: [
                          for (final c in all)
                            CaveRow(
                              leading: ConversationAvatar(c, size: 42),
                              title: conversationName(ref, s, c),
                              onTap: () => Navigator.pop(context, c.id),
                            ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  if (id == null || !context.mounted) return;
  await attempt(
    context,
    () => ref.read(backendProvider).sharePost(post, id),
    done: s.postShared,
  );
}

Future<void> showReactions(BuildContext context, Post post) =>
    showCaveSheet<void>(
      context,
      (context) => Consumer(
        builder: (context, ref, _) {
          final s = CaveStrings.of(context);
          final people = ref.watch(memberMapProvider);
          return ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: 10),
            children: [
              for (final id in post.likes)
                CaveRow(
                  leading: MemberAvatar(id: id, name: '', size: 40),
                  title: people[id]?.name ?? s.memberFallback,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        reactionLabel(s, post.reactionOf(id)!),
                        style: CaveType.caption.copyWith(
                          color: context.cave.inkSoft,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        reactionIcon(post.reactionOf(id)!, on: true),
                        size: 20,
                        color: context.cave.steel,
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
