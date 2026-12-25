import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/tokens.dart';
import '../../../core/ui/format.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import 'admin_screen.dart';

class AuditTab extends ConsumerWidget {
  const AuditTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = CaveStrings.of(context);
    return CaveAsync(
      value: ref.watch(auditProvider),
      onRetry: () => ref.invalidate(auditProvider),
      builder: (all) => all.isEmpty
          ? CaveEmpty(
              icon: LucideIcons.scrollText,
              title: s.adminLogEmptyTitle,
              body: s.adminLogEmptyBody,
            )
          : ColoredBox(
              color: context.cave.surface,
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 10),
                children: [
                  for (final e in all)
                    CaveRow(
                      key: ValueKey(e.id),
                      title: auditLine(s, e),
                      subtitle: agoOf(s, e.at),
                    ),
                ],
              ),
            ),
    );
  }
}

String auditLine(CaveStrings s, AuditEntry e) => switch (e.action) {
  'promote' => s.auditPromote(e.actorName, e.targetName),
  'demote' => s.auditDemote(e.actorName, e.targetName),
  'revoke_sessions' => s.auditRevoke(e.actorName, e.targetName),
  'report_removed' => s.auditReportRemoved(e.actorName, e.targetName),
  'report_dismissed' => s.auditReportDismissed(e.actorName, e.targetName),
  _ => s.auditStatus(
    e.actorName,
    e.targetName,
    statusLabel(s, e.fromStatus),
    statusLabel(s, e.toStatus),
  ),
};
