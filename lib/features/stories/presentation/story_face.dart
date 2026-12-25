import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/media.dart';
import '../../../domain/models.dart';

/// خلفيات القصة النصية؛ يُحفظ رقمها فقط. ألوان الحجر والضوء، والنص عليها
/// أبيض بتباين AA (مفحوص في tokens_test).
const storyBackgrounds = [
  [Color(0xFF1B3D66), Color(0xFF0A1F44)],
  [Color(0xFF0F6B5C), Color(0xFF0A3F3C)],
  [Color(0xFF3A4964), Color(0xFF1C2638)],
  [Color(0xFF8A5310), Color(0xFF4B2C0A)],
];

BoxDecoration storyDecoration(int i) => BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: storyBackgrounds[i.clamp(0, storyBackgrounds.length - 1)],
  ),
);

/// وجه القصة: صورتها، أو نصها على خلفيته.
class StoryFace extends StatelessWidget {
  const StoryFace(
    this.story, {
    super.key,
    this.fontSize = 28,
    this.maxLines,
    this.padding = const EdgeInsets.all(28),
    this.fit = BoxFit.cover,
  });
  final Story story;
  final double fontSize;
  final int? maxLines;
  final EdgeInsets padding;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final image = b64Image(story.imageB64);
    if (image != null) {
      return Image(
        image: image,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
      );
    }
    return Container(
      decoration: storyDecoration(story.background),
      alignment: Alignment.center,
      padding: padding,
      child: Text(
        story.caption,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: CaveType.heading.copyWith(
          color: Colors.white,
          fontSize: fontSize,
        ),
      ),
    );
  }
}
