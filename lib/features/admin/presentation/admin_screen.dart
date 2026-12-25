import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/tokens.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import 'admin_audit.dart';
import 'admin_invites.dart';
import 'admin_members.dart';
import 'admin_reports.dart';
import 'admin_requests.dart';

/// إدارة الدائرة. كل عدد يُجلب وحده: فشل واحد يظهر «—» ولا يُسقط غيره.
class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // وثائق v4.1 كشفت البريد ورمز الإشعارات لكل الأعضاء: ننقلها مرة واحدة.
    unawaited(
      ref
          .read(backendProvider)
          .purgeLegacyPrivateFields()
          .then<void>((_) {})
          .catchError((Object _) {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final me = ref.watch(meProvider);
    if (me == null || !me.isAdmin) {
      return CavePage(
        title: s.adminTitle,
        body: CaveEmpty(
          icon: LucideIcons.lock,
          title: s.errNotAllowed,
          body: s.adminLogEmptyBody,
        ),
      );
    }
    return CavePage(
      title: s.adminTitle,
      surface: false,
      body: Column(
        children: [
          Container(
            color: t.surface,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                _count(
                  ref.watch(pendingProvider).whenData((l) => l.length),
                  s.adminPending,
                ),
                _count(
                  ref
                      .watch(allMembersProvider)
                      .whenData((l) => l.where((u) => u.isApproved).length),
                  s.adminMembers,
                ),
                _count(
                  ref.watch(reportsProvider).whenData((l) => l.length),
                  s.adminReports,
                ),
                _count(
                  ref
                      .watch(invitesProvider)
                      .whenData((l) => l.where((i) => i.isUsable).length),
                  s.adminInvites,
                ),
              ],
            ),
          ),
          CaveTabs(
            index: _tab,
            labels: [
              s.adminTabRequests,
              s.adminTabMembers,
              s.adminTabReports,
              s.adminTabInvites,
              s.adminLog,
            ],
            onChanged: (i) => setState(() => _tab = i),
          ),
          Expanded(
            child: switch (_tab) {
              0 => RequestsTab(onInvite: () => setState(() => _tab = 3)),
              1 => const MembersTab(),
              2 => const ReportsTab(),
              3 => const InvitesTab(),
              _ => const AuditTab(),
            },
          ),
        ],
      ),
    );
  }

  Widget _count(AsyncValue<int> value, String label) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final n = value.value;
    final style = CaveType.title.copyWith(
      color: n == null ? t.inkMute : t.ink,
      fontSize: 24,
      height: 1.25,
    );
    final note = value.hasError ? s.adminCountFailed : s.loading;
    return Expanded(
      child: Column(
        children: [
          if (n == null)
            Tooltip(
              message: note,
              child: Text(
                value.hasError ? '—' : '…',
                style: style,
                semanticsLabel: note,
              ),
            )
          else
            RollingNumber(n, style: style),
          Text(label, style: CaveType.caption.copyWith(color: t.inkSoft)),
        ],
      ),
    );
  }
}

String statusLabel(CaveStrings s, String status) => switch (status) {
  'approved' => s.statusApproved,
  'rejected' => s.statusRejected,
  'suspended' => s.statusSuspended,
  'banned' => s.statusBanned,
  _ => s.statusPending,
};

/// البريد في وثيقة خاصة: يُقرأ وحده، وتعذره لا يخفي الطلب.
class MemberEmail extends ConsumerWidget {
  const MemberEmail(this.user, {super.key});
  final CaveUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = CaveStrings.of(context);
    final value = ref.watch(contactEmailProvider(user.id));
    final email = value.value ?? user.email;
    return Text(
      email.isNotEmpty
          ? email
          : value.isLoading
          ? s.loading
          : s.adminNoEmail,
      textDirection: email.isEmpty ? null : TextDirection.ltr,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: CaveType.caption.copyWith(color: context.cave.inkSoft),
    );
  }
}
