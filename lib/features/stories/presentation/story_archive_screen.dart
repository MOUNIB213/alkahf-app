import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/arch.dart';
import '../../../core/design/components.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/format.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import 'story_face.dart';

/// قصصي المنطفئة، لا يراها غيري.
class StoryArchiveScreen extends ConsumerWidget {
  const StoryArchiveScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = CaveStrings.of(context);
    return CavePage(
      title: s.storyArchive,
      body: CaveAsync(
        value: ref.watch(storyArchiveProvider),
        onRetry: () => ref.invalidate(storyArchiveProvider),
        builder: (all) => all.isEmpty
            ? CaveEmpty(
                icon: LucideIcons.archive,
                title: s.storyArchiveEmptyTitle,
                body: s.storyArchiveEmptyBody,
              )
            : GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 150,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 12,
                  mainAxisExtent:
                      158 + MediaQuery.textScalerOf(context).scale(26),
                ),
                itemCount: all.length,
                itemBuilder: (context, i) => _Item(all[i]),
              ),
      ),
    );
  }
}

class _Item extends ConsumerWidget {
  const _Item(this.story);
  final Story story;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final s = CaveStrings.of(context);
    final delete = await showCaveSheet<bool>(
      context,
      (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: MediaQuery.sizeOf(context).height * .55,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(CaveSpace.rControl),
                child: StoryFace(story, fit: BoxFit.contain),
              ),
            ),
            if (story.imageB64 != null && story.caption.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(story.caption, style: CaveType.body),
              ),
            const SizedBox(height: 10),
            Text(
              s.storyViews(story.viewCount),
              style: CaveType.caption.copyWith(color: context.cave.inkSoft),
            ),
            const SizedBox(height: 12),
            CaveButton(
              s.delete,
              icon: LucideIcons.trash2,
              tone: CaveTone.stopQuiet,
              onTap: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
    if (delete != true || !context.mounted) return;
    final ok = await confirmCave(
      context,
      title: s.storyDeleteTitle,
      body: s.archiveDeleteBody,
      action: s.delete,
    );
    if (ok && context.mounted) {
      await attempt(
        context,
        () => ref.read(backendProvider).deleteArchivedStory(story.id),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = CaveStrings.of(context);
    final when = agoOf(s, story.createdAt);
    return CavePressable(
      onTap: () => _open(context, ref),
      label: s.storySeenOf(when),
      shape: const ArchBorder(),
      child: Column(
        children: [
          Expanded(
            child: ClipPath(
              clipper: const ShapeBorderClipper(shape: ArchBorder()),
              child: StoryFace(
                story,
                fontSize: 14,
                maxLines: 4,
                padding: const EdgeInsets.fromLTRB(10, 24, 10, 8),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            when,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: CaveType.caption.copyWith(color: context.cave.inkMute),
          ),
        ],
      ),
    );
  }
}
