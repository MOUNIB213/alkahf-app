import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/components.dart';
import '../../../core/design/tokens.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/format.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import '../../calls/presentation/call_screen.dart';
import '../../chat/presentation/new_chat_screen.dart';
import '../../people/presentation/report_sheet.dart';
import 'profile_parts.dart';

/// صديق: قوسه الكبير، ثم الأفعال الثلاثة كبيرة وبأسمائها قبل أي شيء آخر.
class FriendScreen extends ConsumerWidget {
  const FriendScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final members = ref.watch(membersProvider);
    final user = ref.watch(memberProvider(id));
    final me = ref.watch(meProvider);
    if (user == null) {
      return CavePage(
        title: s.reportUser,
        body: members.hasValue
            ? CaveEmpty(
                icon: LucideIcons.userX,
                title: s.memberGone,
                body: s.errMemberMissing,
              )
            : CaveAsync(
                value: members,
                onRetry: () => ref.invalidate(membersProvider),
                builder: (_) => const SizedBox.shrink(),
              ),
      );
    }
    final blocked = me?.blockedIds.contains(id) ?? false;
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          ColoredBox(
            color: t.surface,
            child: Column(
              children: [
                ProfileHead(
                  user: user,
                  status: presenceOf(s, user),
                  corner: LabeledIcon(
                    icon: LucideIcons.arrowRight,
                    label: s.back,
                    onTap: () => Navigator.maybePop(context),
                  ),
                ),
                if (blocked)
                  CaveNotice(
                    icon: LucideIcons.ban,
                    title: s.blockedNote,
                    body: s.blockedComposer,
                    action: s.unblockAction,
                    onAction: () => attempt(
                      context,
                      () => ref.read(backendProvider).toggleBlock(id),
                    ),
                  )
                else
                  _actions(context, ref, s),
                LabeledIcon(
                  icon: LucideIcons.ellipsis,
                  label: s.profileMore,
                  width: 170,
                  color: t.inkSoft,
                  onTap: () => _more(context, ref, user),
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
          if (!blocked) ...[
            SectionTitle(s.profilePosts),
            AuthorPosts(
              id,
              emptyTitle: s.friendPostsEmptyTitle,
              emptyBody: s.friendPostsEmptyBody(user.name),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _actions(BuildContext context, WidgetRef ref, CaveStrings s) {
    final actions = [
      (
        LucideIcons.messageCircle,
        s.message,
        () => openChatWith(context, ref, id),
      ),
      (
        LucideIcons.phone,
        s.callVoice,
        () => startCall(context, ref, id, video: false),
      ),
      (
        LucideIcons.video,
        s.callVideo,
        () => startCall(context, ref, id, video: true),
      ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            for (final (i, (icon, label, tap)) in actions.indexed)
              Expanded(
                child: BigAction(
                  icon: icon,
                  label: label,
                  primary: i == 0,
                  onTap: tap,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _more(BuildContext context, WidgetRef ref, CaveUser user) async {
    final s = CaveStrings.of(context);
    final b = ref.read(backendProvider);
    final me = ref.read(meProvider)!;
    final close = me.closeIds.contains(id);
    final muted = me.mutedIds.contains(id);
    final blocked = me.blockedIds.contains(id);
    final action = await showCaveActions(context, [
      SheetAction(
        'close',
        close ? LucideIcons.userMinus : LucideIcons.userPlus,
        close ? s.closeRemove : s.closeAdd,
      ),
      SheetAction(
        'mute',
        muted ? LucideIcons.bell : LucideIcons.bellOff,
        muted ? s.unmuteAction : s.muteAction,
      ),
      SheetAction('report', LucideIcons.flag, s.report),
      if (!blocked)
        SheetAction('block', LucideIcons.ban, s.blockAction, danger: true),
    ]);
    if (action == null || !context.mounted) return;
    switch (action) {
      case 'close':
        await attempt(
          context,
          () => b.setPrivateList('closeIds', [
            for (final x in me.closeIds)
              if (x != id) x,
            if (!close) id,
          ]),
          done: s.saved,
        );
      case 'mute':
        await attempt(
          context,
          () => b.toggleMuteUser(id),
          done: muted ? s.saved : s.muteNote,
        );
      case 'report':
        await showReportSheet(
          context,
          kind: 'user',
          targetId: id,
          targetPath: 'users/$id',
          authorId: id,
          authorName: user.name,
          excerpt: user.bio,
        );
      case 'block':
        final ok = await confirmCave(
          context,
          title: s.blockTitle(user.name),
          body: s.blockBody,
          action: s.blockAction,
        );
        if (ok && context.mounted) {
          await attempt(context, () => b.toggleBlock(id));
        }
    }
  }
}
