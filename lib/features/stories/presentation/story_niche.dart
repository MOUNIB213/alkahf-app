import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/arch.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/gen/strings.dart';

class StoryItem {
  const StoryItem({
    required this.author,
    this.image,
    this.caption = '',
    this.time = '',
    this.seen = false,
  });
  final String author, caption, time;
  final ImageProvider? image;
  final bool seen;
}

/// كُوّة قصة في جدار الكهف: مضاءة ما لم تُشاهد، ومطفأة بعدها.
class StoryNiche extends StatelessWidget {
  const StoryNiche({
    super.key,
    required this.story,
    required this.onTap,
    this.width = 74,
    this.showCaption = false,
  });
  final StoryItem story;
  final VoidCallback onTap;
  final double width;
  final bool showCaption;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final h = width * 1.24;
    final foot = width * .14;
    final lit = !story.seen;
    return CavePressable(
      onTap: onTap,
      label: lit ? s.storyNewOf(story.author) : s.storySeenOf(story.author),
      shape: ArchBorder(foot: foot),
      ink: t.amber,
      child: SizedBox(
        width: width,
        child: Column(
          children: [
            // انطفاء الكوّة بعد المشاهدة هو حركة القصص الخاصة بها.
            AnimatedContainer(
              duration: CaveMotion.off(context)
                  ? Duration.zero
                  : CaveMotion.sheet,
              curve: CaveMotion.curve,
              width: width,
              height: h,
              padding: EdgeInsets.all(lit ? 5 : 3),
              decoration: ShapeDecoration(
                color: lit ? t.amberTint : t.surface,
                shape: ArchBorder(
                  foot: foot,
                  side: BorderSide(
                    color: lit ? t.amber : t.line,
                    width: lit ? 2.5 : 1.5,
                  ),
                ),
              ),
              child: ClipPath(
                clipper: ShapeBorderClipper(
                  shape: ArchBorder(foot: foot - 4 < 0 ? 0 : foot - 4),
                ),
                child: Opacity(
                  opacity: lit ? 1 : .55,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (story.image != null)
                        Image(image: story.image!, fit: BoxFit.cover)
                      else
                        ColoredBox(
                          color: t.rail,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(6, 14, 6, 4),
                              child: Text(
                                story.caption,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: CaveType.heading.copyWith(
                                  color: t.railInk,
                                  fontSize: width * .145,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              story.author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: CaveType.caption.copyWith(
                color: lit ? t.ink : t.inkMute,
                fontWeight: lit ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            if (showCaption)
              Text(
                story.time,
                style: CaveType.micro.copyWith(color: t.inkMute),
              ),
          ],
        ),
      ),
    );
  }
}

/// كوّتي الفارغة: مكان ينتظر قصة.
class AddStoryNiche extends StatelessWidget {
  const AddStoryNiche({
    super.key,
    required this.onTap,
    this.width = 74,
    this.showCaption = false,
  });
  final VoidCallback onTap;
  final double width;
  final bool showCaption;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    return CavePressable(
      onTap: onTap,
      label: s.storyAdd,
      shape: ArchBorder(foot: width * .14),
      child: SizedBox(
        width: width,
        child: Column(
          children: [
            Container(
              width: width,
              height: width * 1.24,
              decoration: ShapeDecoration(
                color: t.sunken,
                shape: ArchBorder(foot: width * .14),
              ),
              child: Icon(LucideIcons.plus, size: 26, color: t.ink),
            ),
            const SizedBox(height: 5),
            Text(
              s.storyMine,
              style: CaveType.caption.copyWith(
                color: t.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (showCaption)
              Text(
                s.storyAdd,
                style: CaveType.micro.copyWith(color: t.inkMute),
              ),
          ],
        ),
      ),
    );
  }
}

/// تبويب القصص: الجدار كله، المضاء أولًا.
class StoriesScreen extends StatelessWidget {
  const StoriesScreen({
    super.key,
    required this.stories,
    required this.onOpen,
    required this.onAdd,
  });
  final List<StoryItem> stories;
  final ValueChanged<StoryItem> onOpen;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final fresh = stories.where((e) => !e.seen).toList();
    final seen = stories.where((e) => e.seen).toList();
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
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          RisingText(
            s.storiesTitle,
            style: CaveType.display.copyWith(color: t.ink, fontSize: 28),
          ),
          Text(
            s.storiesNote,
            style: CaveType.caption.copyWith(color: t.inkSoft),
          ),
          section(s.storiesNew),
          grid(
            (w) => [
              AddStoryNiche(onTap: onAdd, width: w, showCaption: true),
              for (final e in fresh)
                StoryNiche(
                  story: e,
                  width: w,
                  showCaption: true,
                  onTap: () => onOpen(e),
                ),
            ],
          ),
          if (seen.isNotEmpty) ...[
            section(s.storiesSeen),
            grid(
              (w) => [
                for (final e in seen)
                  StoryNiche(
                    story: e,
                    width: w,
                    showCaption: true,
                    onTap: () => onOpen(e),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
