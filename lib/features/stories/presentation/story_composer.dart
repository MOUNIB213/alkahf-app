import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/components.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../core/media.dart';
import '../../../core/ui/feedback.dart';
import '../../../l10n/gen/strings.dart';
import 'story_face.dart';

class StoryComposer extends ConsumerStatefulWidget {
  const StoryComposer({super.key});

  @override
  ConsumerState<StoryComposer> createState() => _StoryComposerState();
}

class _StoryComposerState extends ConsumerState<StoryComposer> {
  final _text = TextEditingController();
  String? _image;
  int _background = 0;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pick({bool camera = false}) => attempt(context, () async {
    final image = await pickImageB64(camera: camera);
    if (image != null && mounted) setState(() => _image = image);
  });

  Future<void> _publish() async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await attempt(
      context,
      () => ref
          .read(backendProvider)
          .addStory(
            imageB64: _image,
            caption: _text.text.trim(),
            background: _background,
          ),
      done: CaveStrings.of(context).storyPublished,
    );
    if (!mounted) return;
    ok ? Navigator.pop(context) : setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final image = b64Image(_image);
    final field = TextField(
      controller: _text,
      maxLength: 500,
      maxLines: image == null ? 8 : 3,
      minLines: 1,
      textAlign: TextAlign.center,
      cursorColor: Colors.white,
      style: (image == null ? CaveType.heading : CaveType.body).copyWith(
        color: Colors.white,
        fontSize: image == null ? 28 : 17,
      ),
      decoration: InputDecoration(
        hintText: s.storyHint,
        hintStyle: CaveType.heading.copyWith(
          color: Colors.white.withValues(alpha: .75),
          fontSize: image == null ? 28 : 17,
        ),
        filled: false,
        counterText: '',
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
      ),
    );
    return Scaffold(
      backgroundColor: t.rail,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  LabeledIcon(
                    icon: LucideIcons.x,
                    label: s.close,
                    color: t.railInk,
                    onTap: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Text(
                      s.storyCompose,
                      textAlign: TextAlign.center,
                      style: CaveType.heading.copyWith(
                        color: t.railInk,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  LabeledIcon(
                    icon: LucideIcons.image,
                    label: s.storyPhoto,
                    color: t.railInk,
                    onTap: _pick,
                  ),
                  LabeledIcon(
                    icon: LucideIcons.camera,
                    label: s.storyCamera,
                    color: t.railInk,
                    onTap: () => _pick(camera: true),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(CaveSpace.rSheet),
                  child: image == null
                      ? Container(
                          decoration: storyDecoration(_background),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          alignment: Alignment.center,
                          child: field,
                        )
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            Image(image: image, fit: BoxFit.cover),
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: ColoredBox(
                                color: const Color(0x99030812),
                                child: field,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
            if (image == null)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < storyBackgrounds.length; i++)
                    CavePressable(
                      onTap: () => setState(() => _background = i),
                      label: s.storyBackground(i + 1),
                      selected: i == _background,
                      child: SizedBox.square(
                        dimension: 52,
                        child: Center(
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: storyDecoration(i).copyWith(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: i == _background
                                    ? t.railInk
                                    : t.railMute,
                                width: i == _background ? 3 : 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              )
            else
              LabeledIcon(
                icon: LucideIcons.trash2,
                label: s.storyRemovePhoto,
                width: 130,
                color: t.railInk,
                onTap: () => setState(() => _image = null),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.storyAudience,
                    textAlign: TextAlign.center,
                    style: CaveType.caption.copyWith(color: t.railMute),
                  ),
                  const SizedBox(height: 10),
                  ListenableBuilder(
                    listenable: _text,
                    builder: (_, _) => CaveButton(
                      s.storyPublish,
                      tone: CaveTone.go,
                      busy: _busy,
                      onTap: _image == null && _text.text.trim().isEmpty
                          ? null
                          : _publish,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
