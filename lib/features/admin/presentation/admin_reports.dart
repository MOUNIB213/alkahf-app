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
import '../../people/presentation/report_sheet.dart';

class ReportsTab extends ConsumerWidget {
  const ReportsTab({super.key});

  Future<void> _close(
    BuildContext context,
    WidgetRef ref,
    Report r, {
    required bool remove,
  }) async {
    final s = CaveStrings.of(context);
    if (remove) {
      final ok = await confirmCave(
        context,
        title: s.reportRemoveTitle,
        body: s.reportRemoveBody,
        action: s.reportRemove,
      );
      if (!ok || !context.mounted) return;
    }
    await attempt(
      context,
      () => ref.read(backendProvider).closeReport(r, removeContent: remove),
      done: s.adminDone,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    return CaveAsync(
      value: ref.watch(reportsProvider),
      onRetry: () => ref.invalidate(reportsProvider),
      builder: (all) => all.isEmpty
          ? CaveEmpty(
              icon: LucideIcons.flag,
              title: s.adminReportsEmptyTitle,
              body: s.adminReportsEmptyBody,
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                for (final r in all)
                  Container(
                    key: ValueKey(r.id),
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(16),
                    color: t.surface,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          reasonLabel(s, r.reason),
                          style: CaveType.title.copyWith(color: t.ink),
                        ),
                        Text(
                          '${s.reportBy(r.reporterName)} '
                          '${s.reportAbout(reportKindLabel(s, r.kind), r.targetAuthorName)}  '
                          '${agoOf(s, r.at)}',
                          style: CaveType.caption.copyWith(color: t.inkSoft),
                        ),
                        if (r.excerpt.isNotEmpty) ...[
                          Container(
                            margin: const EdgeInsets.symmetric(vertical: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: t.canvas,
                              borderRadius: BorderRadius.circular(
                                CaveSpace.rControl,
                              ),
                            ),
                            child: Text(
                              r.excerpt,
                              style: CaveType.body.copyWith(
                                color: t.ink,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          Text(
                            s.reportUnverified,
                            style: CaveType.micro.copyWith(color: t.inkMute),
                          ),
                        ],
                        if (r.note.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              r.note,
                              style: CaveType.body.copyWith(
                                color: t.inkSoft,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        const SizedBox(height: 12),
                        Row(
                          spacing: 8,
                          children: [
                            if (r.removable)
                              Expanded(
                                child: CaveButton(
                                  s.reportRemove,
                                  dense: true,
                                  tone: CaveTone.stopQuiet,
                                  onTap: () =>
                                      _close(context, ref, r, remove: true),
                                ),
                              ),
                            Expanded(
                              child: CaveButton(
                                s.reportDismiss,
                                dense: true,
                                tone: CaveTone.quiet,
                                onTap: () =>
                                    _close(context, ref, r, remove: false),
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
