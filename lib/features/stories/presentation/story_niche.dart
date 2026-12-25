import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/arch.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../core/ui/format.dart';
import '../../../l10n/gen/strings.dart';
import 'story_face.dart';

/// كُوّة قصة في جدار الكهف: مضاءة ما لم تُشاهد، ومطفأة بعدها.
class StoryNiche extends StatelessWidget {
  const StoryNiche({
    super.key,
    required this.group,
    required this.onTap,
    this.mine = false,
    this.width = 74,
    this.showTime = false,
  });
  final StoryGroup group;
  final VoidCallback onTap;
  final bool mine, showTime;
  final double width;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final foot = width * .14;
    final lit = !group.seen;
    final name = mine ? s.storyMine : group.authorName;
    return CavePressable(
      onTap: onTap,
      label: mine
          ? name
          : lit
          ? s.storyNewOf(name)
          : s.storySeenOf(name),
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
              height: width * 1.24,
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
                  opacity: lit || mine ? 1 : .55,
                  child: StoryFace(
                    group.stories.last,
                    fontSize: width * .145,
                    maxLines: 3,
                    padding: const EdgeInsets.fromLTRB(6, 14, 6, 4),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: CaveType.caption.copyWith(
                color: lit || mine ? t.ink : t.inkMute,
                fontWeight: lit ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            if (showTime)
              Text(
                agoOf(s, group.stories.last.createdAt),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: CaveType.micro.copyWith(color: t.inkMute),
              ),
          ],
        ),
      ),
    );
  }
}

/// كوّة فارغة: مكان ينتظر قصة.
class AddStoryNiche extends StatelessWidget {
  const AddStoryNiche({super.key, required this.onTap, this.width = 74});
  final VoidCallback onTap;
  final double width;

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
              s.storyAdd,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: CaveType.caption.copyWith(
                color: t.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
