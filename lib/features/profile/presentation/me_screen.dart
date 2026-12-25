import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design/tokens.dart';
import '../../../core/ui/widgets.dart';
import '../../../l10n/gen/strings.dart';
import 'profile_parts.dart';

class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final me = ref.watch(meProvider);
    if (me == null) return const SizedBox.shrink();
    final rows = [
      (LucideIcons.pencil, s.meEdit, Routes.editProfile),
      if (me.isAdmin) (LucideIcons.shieldCheck, s.meAdmin, Routes.admin),
      (LucideIcons.bookmark, s.meSaved, Routes.saved),
      (LucideIcons.archive, s.storyArchive, Routes.storyArchive),
      (LucideIcons.bluetooth, s.meNearby, Routes.nearby),
      (LucideIcons.settings, s.meSettings, Routes.settings),
    ];
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        ColoredBox(
          color: t.surface,
          child: Column(
            children: [
              ProfileHead(
                user: me,
                status: me.isAdmin ? s.roleAdmin : s.roleMember,
              ),
              const SizedBox(height: 14),
              for (final (icon, label, to) in rows)
                CaveRow(
                  leading: Icon(icon, size: 22, color: t.steel),
                  title: label,
                  trailing:
                      to == Routes.admin &&
                          (ref.watch(pendingProvider).value ?? const [])
                              .isNotEmpty
                      ? Badge(
                          backgroundColor: t.stop,
                          textColor: t.onStop,
                          label: Text(
                            '${ref.watch(pendingProvider).value!.length}',
                          ),
                        )
                      : Icon(
                          LucideIcons.chevronLeft,
                          size: 20,
                          color: t.inkMute,
                        ),
                  onTap: () => context.push(to),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
        SectionTitle(s.mePosts),
        AuthorPosts(
          me.id,
          emptyTitle: s.mePostsEmptyTitle,
          emptyBody: s.mePostsEmptyBody,
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
