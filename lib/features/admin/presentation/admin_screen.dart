import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/gen/strings.dart';

class JoinRequest {
  const JoinRequest({
    required this.name,
    required this.email,
    required this.when,
    this.code,
  });
  final String name, email, when;
  final String? code;
}

/// إدارة الدائرة. كل عدد يُجلب وحده: فشل واحد يظهر «—» ولا يُسقط غيره.
class AdminScreen extends StatelessWidget {
  const AdminScreen({
    super.key,
    required this.requests,
    this.pending,
    this.members,
    this.reports,
    this.invites,
    this.tab = 0,
  });
  final List<JoinRequest> requests;

  /// null = تعذّر جلب هذا العدد وحده.
  final int? pending, members, reports, invites;
  final int tab;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    return Scaffold(
      appBar: CaveTopBar(
        backLabel: s.back,
        onBack: () => Navigator.maybePop(context),
        title: Text(
          s.adminTitle,
          style: CaveType.heading.copyWith(color: t.ink),
        ),
      ),
      body: Column(
        children: [
          Container(
            color: t.surface,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                _count(t, s, pending, s.adminPending),
                _count(t, s, members, s.adminMembers),
                _count(t, s, reports, s.adminReports),
                _count(t, s, invites, s.adminInvites),
              ],
            ),
          ),
          _Tabs(
            index: tab,
            labels: [
              s.adminTabRequests,
              s.adminTabMembers,
              s.adminTabReports,
              s.adminTabInvites,
              s.adminLog,
            ],
          ),
          Expanded(
            child: requests.isEmpty
                ? SingleChildScrollView(
                    child: CaveNotice(
                      icon: LucideIcons.doorOpen,
                      title: s.adminEmptyTitle,
                      body: s.adminEmptyBody,
                      action: s.adminEmptyAction,
                      actionIcon: LucideIcons.ticket,
                      onAction: () {},
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.only(bottom: 24),
                    children: [for (final r in requests) _request(t, s, r)],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _count(CaveTokens t, CaveStrings s, int? n, String label) {
    final style = CaveType.title.copyWith(
      color: n == null ? t.inkMute : t.ink,
      fontSize: 24,
      height: 1.25,
    );
    return Expanded(
      child: Column(
        children: [
          if (n == null)
            Tooltip(
              message: s.adminCountFailed,
              child: Text(
                '—',
                style: style,
                semanticsLabel: s.adminCountFailed,
              ),
            )
          else
            RollingNumber(n, style: style),
          Text(label, style: CaveType.caption.copyWith(color: t.inkSoft)),
        ],
      ),
    );
  }

  Widget _request(CaveTokens t, CaveStrings s, JoinRequest r) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
    color: t.surface,
    child: Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CaveAvatar(name: r.name, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.name, style: CaveType.title.copyWith(color: t.ink)),
                  Text(
                    r.email,
                    textDirection: TextDirection.ltr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: CaveType.caption.copyWith(color: t.inkSoft),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s.adminJoined(r.when),
                    style: CaveType.caption.copyWith(color: t.inkMute),
                  ),
                  Text(
                    r.code == null
                        ? s.adminNoInvite
                        : s.adminWithInvite(r.code!),
                    style: CaveType.caption.copyWith(color: t.inkMute),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: CaveButton(
                s.approve,
                dense: true,
                tone: CaveTone.go,
                icon: LucideIcons.check,
                onTap: () {},
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: CaveButton(
                s.reject,
                dense: true,
                tone: CaveTone.stopQuiet,
                onTap: () {},
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.index, required this.labels});
  final int index;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: t.surface,
        border: Border(bottom: BorderSide(color: t.line)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            for (final (i, l) in labels.indexed)
              CavePressable(
                onTap: () {},
                selected: i == index,
                tilt: 0,
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        width: 3,
                        color: i == index ? t.mint : Colors.transparent,
                      ),
                    ),
                  ),
                  child: Text(
                    l,
                    style: CaveType.label.copyWith(
                      color: i == index ? t.ink : t.inkMute,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
