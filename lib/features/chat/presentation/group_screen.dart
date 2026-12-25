import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design/components.dart';
import '../../../core/design/tokens.dart';
import '../../../core/media.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/format.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import '../../people/presentation/people_picker.dart';
import 'conversation_names.dart';

/// معلومات المجموعة: أعضاؤها ورمزها وسجلها. أفعال الإدارة لمشرفيها فقط.
class GroupScreen extends ConsumerWidget {
  const GroupScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final b = ref.read(backendProvider);
    final value = ref.watch(conversationProvider(id));
    final group = value.value;
    if (group == null) {
      return CavePage(
        title: s.groupInfo,
        body: value.hasValue
            ? CaveEmpty(
                icon: LucideIcons.users,
                title: s.errNotMember,
                body: s.chatsEmptyBody,
              )
            : CaveAsync(
                value: value,
                onRetry: () => ref.invalidate(conversationsProvider),
                builder: (_) => const SizedBox.shrink(),
              ),
      );
    }
    final myId = ref.watch(myIdProvider);
    final people = ref.watch(memberMapProvider);
    final admin = group.adminIds.contains(myId);

    Future<void> rename() async {
      final name = await askCave(
        context,
        title: s.groupRename,
        action: s.save,
        initial: group.title,
        maxLength: 80,
      );
      if (name != null && context.mounted) {
        await attempt(context, () => b.updateGroup(group, title: name));
      }
    }

    Future<void> photo() => attempt(context, () async {
      final b64 = await pickAvatarB64();
      if (b64 != null) await b.updateGroup(group, avatarB64: b64);
    });
    Future<void> add() async {
      final ids = await pickPeople(
        context,
        title: s.groupAdd,
        exclude: group.members.toSet(),
      );
      if (ids == null || !context.mounted) return;
      await attempt(context, () async {
        for (final x in ids) {
          if (people[x] != null) await b.addGroupMember(group, people[x]!);
        }
      });
    }

    Future<void> leave() async {
      final ok = await confirmCave(
        context,
        title: s.groupLeaveTitle,
        body: s.groupLeaveBody,
        action: s.groupLeave,
      );
      if (!ok || !context.mounted) return;
      final left = await attempt(context, () => b.leaveGroup(group));
      if (left && context.mounted) context.go(Routes.chats);
    }

    return CavePage(
      title: s.groupInfo,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          const SizedBox(height: 22),
          Center(child: ConversationAvatar(group, size: 100)),
          const SizedBox(height: 10),
          Text(
            group.title,
            textAlign: TextAlign.center,
            style: CaveType.display.copyWith(color: t.ink, fontSize: 26),
          ),
          Text(
            s.membersCount(group.members.length),
            textAlign: TextAlign.center,
            style: CaveType.caption.copyWith(color: t.inkSoft),
          ),
          const SizedBox(height: 10),
          if (admin)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final (icon, label, tap) in [
                  (LucideIcons.pencil, s.groupRename, rename),
                  (LucideIcons.camera, s.groupPhoto, photo),
                  (LucideIcons.userPlus, s.groupAdd, add),
                ])
                  LabeledIcon(
                    icon: icon,
                    label: label,
                    width: 100,
                    color: t.steel,
                    onTap: tap,
                  ),
              ],
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
            child: Text(
              s.groupCallNote,
              textAlign: TextAlign.center,
              style: CaveType.caption.copyWith(color: t.inkMute),
            ),
          ),
          SectionTitle(s.groupMembers),
          for (final id in group.members)
            CaveRow(
              key: ValueKey(id),
              leading: MemberAvatar(id: id, name: ''),
              title: id == myId
                  ? s.adminYou
                  : people[id]?.name ?? s.memberFallback,
              subtitle: group.adminIds.contains(id) ? s.groupAdminBadge : null,
              trailing: admin && id != myId
                  ? Icon(LucideIcons.ellipsis, size: 20, color: t.inkMute)
                  : null,
              onTap: id == myId
                  ? null
                  : admin
                  ? () => _member(context, ref, group, id)
                  : () => context.push(Routes.friend(id)),
            ),
          if (admin) _GroupInvite(group),
          SectionTitle(s.groupLog),
          CaveAsync(
            value: ref.watch(groupLogProvider(id)),
            onRetry: () => ref.invalidate(groupLogProvider(id)),
            loading: const RowBones(rows: 2),
            builder: (log) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (log.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      s.listEmpty,
                      style: CaveType.body.copyWith(color: t.inkMute),
                    ),
                  ),
                for (final e in log)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                    child: Text.rich(
                      TextSpan(
                        text: _logLine(s, e),
                        style: CaveType.body.copyWith(
                          color: t.ink,
                          fontSize: 15,
                        ),
                        children: [
                          TextSpan(
                            text: '   ${agoOf(s, e.at)}',
                            style: CaveType.caption.copyWith(color: t.inkMute),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
            child: CaveButton(
              s.groupLeave,
              icon: LucideIcons.logOut,
              tone: CaveTone.stopQuiet,
              onTap: leave,
            ),
          ),
        ],
      ),
    );
  }

  String _logLine(CaveStrings s, GroupLogEntry e) => switch (e.action) {
    'rename' => s.logRename(e.actorName, e.targetName),
    'avatar' => s.logAvatar(e.actorName),
    'add' => s.logAdd(e.actorName, e.targetName),
    'remove' => s.logRemove(e.actorName, e.targetName),
    'promote' => s.logPromote(e.actorName, e.targetName),
    'demote' => s.logDemote(e.actorName, e.targetName),
    'leave' => s.logLeave(e.actorName),
    'join' => s.logJoin(e.actorName),
    _ => e.actorName,
  };

  Future<void> _member(
    BuildContext context,
    WidgetRef ref,
    Conversation group,
    String id,
  ) async {
    final s = CaveStrings.of(context);
    final b = ref.read(backendProvider);
    // عضو غادر الدائرة لا وثيقة له، ويبقى إخراجه ممكنًا.
    final user =
        ref.read(memberProvider(id)) ??
        CaveUser(id: id, name: s.memberFallback, email: '');
    final isAdmin = group.adminIds.contains(id);
    final action = await showCaveActions(context, [
      SheetAction('open', LucideIcons.user, user.name),
      SheetAction(
        'admin',
        isAdmin ? LucideIcons.shieldOff : LucideIcons.shieldCheck,
        isAdmin ? s.groupDemote : s.groupPromote,
      ),
      SheetAction('remove', LucideIcons.userX, s.groupRemove, danger: true),
    ]);
    if (action == null || !context.mounted) return;
    switch (action) {
      case 'open':
        await context.push(Routes.friend(id));
      case 'admin':
        await attempt(context, () => b.setGroupAdmin(group, user, !isAdmin));
      case 'remove':
        final ok = await confirmCave(
          context,
          title: s.groupRemoveTitle(user.name),
          body: s.groupRemoveBody,
          action: s.groupRemove,
        );
        if (ok && context.mounted) {
          await attempt(context, () => b.removeGroupMember(group, user));
        }
    }
  }
}

class _GroupInvite extends ConsumerWidget {
  const _GroupInvite(this.group);
  final Conversation group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final b = ref.read(backendProvider);
    final value = ref.watch(groupInviteProvider(group.id));
    Future<void> change(Future<void> Function() run) async {
      if (await attempt(context, run)) {
        ref.invalidate(groupInviteProvider(group.id));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(s.groupInvite),
        CaveAsync(
          value: value,
          onRetry: () => ref.invalidate(groupInviteProvider(group.id)),
          loading: const RowBones(rows: 1),
          builder: (code) => CaveRow(
            leading: Icon(LucideIcons.ticket, size: 22, color: t.inkSoft),
            title: code ?? s.groupInviteNone,
            subtitle: s.groupInviteNote,
            subtitleLines: 2,
            trailing: code == null
                ? null
                : LabeledIcon(
                    icon: LucideIcons.copy,
                    label: s.copy,
                    onTap: () async {
                      await Clipboard.setData(ClipboardData(text: code));
                      if (context.mounted) showCaveToast(context, s.copied);
                    },
                  ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: CaveButton(
                  s.groupInviteNew,
                  dense: true,
                  tone: CaveTone.quiet,
                  onTap: () => change(() => b.createGroupInvite(group)),
                ),
              ),
              if (value.value != null)
                Expanded(
                  child: CaveButton(
                    s.groupInviteRevoke,
                    dense: true,
                    tone: CaveTone.stopQuiet,
                    onTap: () => change(() => b.revokeGroupInvite(group.id)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
