import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design/components.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/tokens.dart';
import '../../../core/errors.dart';
import '../../../l10n/gen/strings.dart';
import 'story_niche.dart';

/// تبويب القصص: الجدار كله، المضاء أولًا.
class StoriesScreen extends ConsumerWidget {
  const StoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final value = ref.watch(storiesProvider);
    final myId = ref.watch(myIdProvider);
    final groups = ref.watch(storyGroupsProvider);
    final fresh = groups.where((g) => !g.seen && g.authorId != myId).toList();
    final seen = groups.where((g) => g.seen && g.authorId != myId).toList();
    final mine = groups.where((g) => g.authorId == myId).firstOrNull;
    void open(StoryGroup g) => context.push(Routes.story(g.authorId));
    void add() => context.push(Routes.storyNew);

    Widget grid(List<Widget> Function(double w) make) => LayoutBuilder(
      builder: (_, b) {
        final cols = (b.maxWidth / 128).floor().clamp(2, 6);
        final w = (b.maxWidth - (cols - 1) * 14) / cols;
        return Wrap(spacing: 14, runSpacing: 18, children: make(w));
      },
    );
    Widget section(String text) => Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 12),
      child: Text(text, style: CaveType.title.copyWith(color: t.ink)),
    );
    Widget niche(StoryGroup g, double w) => StoryNiche(
      key: ValueKey(g.authorId),
      group: g,
      mine: g.authorId == myId,
      width: w,
      showTime: true,
      onTap: () => open(g),
    );
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: RisingText(
                  s.storiesTitle,
                  style: CaveType.display.copyWith(color: t.ink, fontSize: 28),
                ),
              ),
              LabeledIcon(
                icon: LucideIcons.archive,
                label: s.storyArchive,
                width: 84,
                onTap: () => context.push(Routes.storyArchive),
              ),
            ],
          ),
          Text(
            s.storiesNote,
            style: CaveType.caption.copyWith(color: t.inkSoft),
          ),
          if (!value.hasValue && value.hasError)
            CaveNotice(
              error: true,
              icon: LucideIcons.cloudOff,
              title: s.errorTitle,
              body: caveErrorText(s, value.error!),
              action: s.retry,
              actionIcon: LucideIcons.refreshCw,
              onAction: () => ref.invalidate(storiesProvider),
            )
          else if (!value.hasValue)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: CaveSkeleton(
                label: s.loading,
                child: grid(
                  (w) => [
                    for (var i = 0; i < 4; i++)
                      Bone(width: w, height: w * 1.24, arch: true),
                  ],
                ),
              ),
            )
          else ...[
            if (fresh.isEmpty && mine == null && seen.isEmpty)
              CaveNotice(
                icon: LucideIcons.lampCeiling,
                title: s.storiesEmptyTitle,
                body: s.storiesEmptyBody,
                action: s.storyAdd,
                actionIcon: LucideIcons.plus,
                onAction: add,
              )
            else ...[
              const SizedBox(height: 22),
              grid(
                (w) => [
                  AddStoryNiche(onTap: add, width: w),
                  if (mine != null) niche(mine, w),
                ],
              ),
              if (fresh.isNotEmpty) ...[
                section(s.storiesNew),
                grid((w) => [for (final g in fresh) niche(g, w)]),
              ],
              if (seen.isNotEmpty) ...[
                section(s.storiesSeen),
                grid((w) => [for (final g in seen) niche(g, w)]),
              ],
            ],
          ],
        ],
      ),
    );
  }
}
