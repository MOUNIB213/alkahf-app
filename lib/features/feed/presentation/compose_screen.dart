import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/components.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../core/media.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import '../../people/presentation/people_picker.dart';
import 'post_slab.dart';

/// كتابة منشور أو تعديل نصه. الجمهور ظاهر قبل النشر، لا بعده.
class ComposeScreen extends ConsumerStatefulWidget {
  const ComposeScreen({super.key, this.editing, this.pickImages = false});
  final Post? editing;

  /// من زر «صورة» في الرئيسية: يفتح الاختيار مباشرة.
  final bool pickImages;

  @override
  ConsumerState<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends ConsumerState<ComposeScreen> {
  static const _maxImages = 6;
  late final _text = TextEditingController(text: widget.editing?.text);

  /// ثابت لكل مسودة: إعادة المحاولة بعد انقطاع لا تنشر مرتين.
  late final _postId = ref.read(backendProvider).newContentId();
  final _images = <String>[];
  late final _mentions = {...?widget.editing?.mentions};
  PostAudience _audience = PostAudience.all;
  List<String> _custom = const [];
  bool _busy = false;

  bool get _editing => widget.editing != null;
  bool get _dirty =>
      _images.isNotEmpty || _text.text.trim() != (widget.editing?.text ?? '');

  @override
  void initState() {
    super.initState();
    if (widget.pickImages) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _addImages());
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _addImages() => attempt(context, () async {
    final picked = await pickImagesB64(_maxImages - _images.length);
    if (mounted && picked.isNotEmpty) setState(() => _images.addAll(picked));
  });

  Future<void> _mention() async {
    final picked = await pickPeople(
      context,
      title: CaveStrings.of(context).composeMention,
    );
    if (picked == null || !mounted) return;
    final people = ref.read(memberMapProvider);
    final names = [
      for (final id in picked)
        if (people[id] != null) '@${people[id]!.name}',
    ];
    if (names.isEmpty) return;
    _mentions.addAll(picked);
    final before = _text.text.trimRight();
    _text.text = '${before.isEmpty ? '' : '$before '}${names.join(' ')} ';
  }

  /// من حُذف اسمه من النص لا يصله إشعار.
  List<String> _liveMentions() {
    final people = ref.read(memberMapProvider);
    return [
      for (final id in _mentions)
        if (_text.text.contains('@${people[id]?.name ?? id}')) id,
    ];
  }

  Future<void> _chooseAudience(PostAudience a) async {
    if (a == PostAudience.custom) {
      final picked = await pickPeople(
        context,
        title: CaveStrings.of(context).audienceCustom,
        initial: _custom,
      );
      if (picked == null || picked.isEmpty || !mounted) return;
      _custom = picked;
    }
    setState(() => _audience = a);
  }

  Future<void> _publish() async {
    if (_busy) return;
    setState(() => _busy = true);
    final s = CaveStrings.of(context);
    final b = ref.read(backendProvider);
    final me = ref.read(meProvider)!;
    var sent = true;
    final ok = await attempt(context, () async {
      if (_editing) {
        await b.editPost(
          widget.editing!,
          _text.text,
          mentions: _liveMentions(),
        );
      } else {
        sent = await b.createPost(
          _text.text,
          imageB64: _images.firstOrNull,
          moreImages: _images.skip(1).toList(),
          audience: _audience,
          visibleTo: switch (_audience) {
            PostAudience.all => const [],
            PostAudience.close => me.closeIds,
            PostAudience.custom => _custom,
            PostAudience.me => const [],
          },
          mentions: _liveMentions(),
          postId: _postId,
        );
      }
    });
    if (!mounted) return;
    if (!ok) return setState(() => _busy = false);
    showCaveToast(
      context,
      _editing
          ? s.saved
          : sent
          ? s.composeSaved
          : s.composeQueued,
    );
    Navigator.pop(context);
  }

  Future<void> _leave() async {
    final s = CaveStrings.of(context);
    final ok = await confirmCave(
      context,
      title: s.composeDiscardTitle,
      body: s.composeDiscardBody,
      action: s.composeDiscard,
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final me = ref.watch(meProvider);
    return ListenableBuilder(
      listenable: _text,
      builder: (context, _) {
        final ready =
            _text.text.trim().isNotEmpty ||
            _images.isNotEmpty ||
            (widget.editing?.albumSize ?? 0) > 0;
        return PopScope(
          canPop: _busy || !_dirty,
          onPopInvokedWithResult: (popped, _) {
            if (!popped) _leave();
          },
          child: CavePage(
            title: _editing ? s.composeEdit : s.composeTitle,
            actions: [
              SizedBox(
                width: 96,
                child: CaveButton(
                  _editing ? s.save : s.composePublish,
                  dense: true,
                  tone: CaveTone.go,
                  busy: _busy,
                  onTap: ready ? _publish : null,
                ),
              ),
              const SizedBox(width: 6),
            ],
            body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MemberAvatar(id: me?.id ?? '', name: me?.name ?? ''),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _text,
                        autofocus: !widget.pickImages,
                        minLines: 4,
                        maxLines: 14,
                        maxLength: 4000,
                        style: CaveType.body.copyWith(
                          color: t.ink,
                          fontSize: 18,
                        ),
                        decoration: InputDecoration(
                          hintText: s.composeHint,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          counterText: '',
                          contentPadding: const EdgeInsets.only(top: 8),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_images.isNotEmpty) ...[
                  Text(
                    s.composeImages(_images.length),
                    style: CaveType.caption.copyWith(color: t.inkSoft),
                  ),
                  const SizedBox(height: 8),
                  _thumbs(t, s),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (!_editing && _images.length < _maxImages)
                      IntrinsicWidth(
                        child: CaveButton(
                          s.composeAdd,
                          dense: true,
                          icon: LucideIcons.image,
                          tone: CaveTone.quiet,
                          onTap: _addImages,
                        ),
                      ),
                    IntrinsicWidth(
                      child: CaveButton(
                        s.composeMention,
                        dense: true,
                        icon: LucideIcons.atSign,
                        tone: CaveTone.quiet,
                        onTap: _mention,
                      ),
                    ),
                  ],
                ),
                if (!_editing) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 26, bottom: 6),
                    child: Text(
                      s.composeAudience,
                      style: CaveType.title.copyWith(color: t.ink),
                    ),
                  ),
                  for (final a in PostAudience.values) _audienceRow(t, s, a),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _audienceRow(CaveTokens t, CaveStrings s, PostAudience a) {
    final (icon, label) = audienceOf(s, a);
    final on = a == _audience;
    final closeCount = ref.watch(meProvider)?.closeIds.length ?? 0;
    final usable = a != PostAudience.close || closeCount > 0;
    return Opacity(
      opacity: usable ? 1 : .6,
      child: CaveRow(
        leading: Icon(icon, size: 22, color: on ? t.steel : t.inkSoft),
        title: label,
        subtitle: switch (a) {
          PostAudience.all => s.audienceAllNote,
          PostAudience.close => s.audienceCloseNote(closeCount),
          PostAudience.custom =>
            _custom.isEmpty ? null : s.listCount(_custom.length),
          PostAudience.me => s.audienceMeNote,
        },
        subtitleLines: 2,
        selected: on,
        trailing: Icon(
          on ? LucideIcons.circleCheck : LucideIcons.circle,
          color: on ? t.steel : t.lineStrong,
        ),
        onTap: usable ? () => _chooseAudience(a) : null,
      ),
    );
  }

  Widget _thumbs(CaveTokens t, CaveStrings s) => SizedBox(
    height: 108,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: _images.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, i) => Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(CaveSpace.rControl),
            child: Image(
              image: b64Image(_images[i])!,
              width: 108,
              height: 108,
              fit: BoxFit.cover,
            ),
          ),
          PositionedDirectional(
            top: 0,
            end: 0,
            child: CavePressable(
              onTap: () => setState(() => _images.removeAt(i)),
              label: s.composeRemoveImage(i + 1),
              child: SizedBox.square(
                dimension: 48,
                child: Center(
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: t.rail,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(LucideIcons.x, size: 18, color: t.railInk),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
