import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/components.dart';
import '../../../core/design/tokens.dart';
import '../../../core/media.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/format.dart';
import '../../../core/ui/widgets.dart';
import '../../../data/config.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import 'admin_screen.dart';

class MembersTab extends ConsumerStatefulWidget {
  const MembersTab({super.key});

  @override
  ConsumerState<MembersTab> createState() => _MembersTabState();
}

class _MembersTabState extends ConsumerState<MembersTab> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final myId = ref.watch(myIdProvider);
    return CaveAsync(
      value: ref.watch(allMembersProvider),
      onRetry: () => ref.invalidate(allMembersProvider),
      builder: (all) {
        final shown = [
          for (final u in all)
            if (u.name.contains(_query)) u,
        ];
        return ColoredBox(
          color: t.surface,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v.trim()),
                  decoration: InputDecoration(
                    hintText: s.adminMembersSearch,
                    prefixIcon: const Icon(LucideIcons.search, size: 20),
                  ),
                ),
              ),
              if (all.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(28),
                  child: Text(
                    s.adminMembersEmpty,
                    textAlign: TextAlign.center,
                    style: CaveType.body.copyWith(color: t.inkSoft),
                  ),
                ),
              for (final u in shown)
                CaveRow(
                  key: ValueKey(u.id),
                  // المرفوض والموقوف ليسا في بث الأعضاء العام: صورته من هنا.
                  leading: CaveAvatar(
                    name: u.name,
                    image: b64Image(u.avatarB64),
                    online: u.isOnline,
                  ),
                  title: u.id == myId ? '${u.name} (${s.adminYou})' : u.name,
                  subtitle: [
                    u.isAdmin ? s.roleAdmin : s.roleMember,
                    statusLabel(s, u.status),
                    presenceOf(s, u),
                  ].join('، '),
                  subtitleLines: 2,
                  titleColor: u.isApproved ? null : t.inkSoft,
                  trailing: u.id == myId
                      ? null
                      : Icon(LucideIcons.ellipsis, size: 20, color: t.inkMute),
                  onTap: u.id == myId ? null : () => _menu(u),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _menu(CaveUser u) async {
    final s = CaveStrings.of(context);
    final b = ref.read(backendProvider);
    // المالك لا يُنزع ولا يوقف (القواعد ترفض ذلك أيضًا).
    final email = await ref
        .read(contactEmailProvider(u.id).future)
        .catchError((Object _) => u.email);
    if (!mounted) return;
    final owner = email == CaveConfig.adminEmail;
    final actions = [
      if (!u.isApproved)
        SheetAction('approved', LucideIcons.userCheck, s.actRestore),
      if (u.isApproved && !owner) ...[
        SheetAction(
          u.isAdmin ? 'demote' : 'promote',
          u.isAdmin ? LucideIcons.shieldOff : LucideIcons.shieldCheck,
          u.isAdmin ? s.actDemote : s.actPromote,
        ),
        SheetAction('suspended', LucideIcons.circlePause, s.actSuspend),
      ],
      SheetAction('revoke', LucideIcons.monitorX, s.actRevoke),
      if (u.status != 'banned' && !owner)
        SheetAction('banned', LucideIcons.ban, s.actBan, danger: true),
    ];
    final action = await showCaveActions(
      context,
      actions,
      header: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Builder(
              builder: (context) => Text(
                u.name,
                style: CaveType.heading.copyWith(color: context.cave.ink),
              ),
            ),
            MemberEmail(u),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    final label = actions.firstWhere((a) => a.value == action).label;
    final ok = await confirmCave(
      context,
      title: s.actConfirm(label, u.name),
      body: s.actConfirmBody,
      action: label,
      danger: action != 'approved' && action != 'promote',
    );
    if (!ok || !mounted) return;
    await attempt(
      context,
      () => switch (action) {
        'promote' ||
        'demote' => b.setUserRole(u.id, admin: action == 'promote'),
        'revoke' => b.revokeSessions(u),
        _ => b.setUserStatus(u.id, action),
      },
      done: s.adminDone,
    );
  }
}
