import 'dart:async';
import 'dart:math';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'models.dart';
import 'pickers.dart';
import 'screens_home.dart';
import 'ui.dart';

/// خلفيات القصة النصية؛ يُحفظ الرقم فقط. بلا بنفسجي ولا وردي.
const storyBackgrounds = [
  [Color(0xFF38A8F8), Color(0xFF1558C9)],
  [Color(0xFF3FD8B9), Color(0xFF0D7A68)],
  [Color(0xFF3B5B92), Color(0xFF0A1F44)],
  [Color(0xFFFFA64D), Color(0xFFD9541E)],
];

BoxDecoration storyDecoration(int i) => BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: storyBackgrounds[i.clamp(0, storyBackgrounds.length - 1)],
  ),
);

/// قصص كل صديق معًا: قصصي أولًا ثم الأحدث، وداخل كل مجموعة من الأقدم.
List<List<Story>> groupStories(List<Story> stories, CaveUser me) {
  final groups = <String, List<Story>>{};
  for (final s in stories) {
    if (me.storyMutedIds.contains(s.authorId)) continue;
    if (me.blockedIds.contains(s.authorId)) continue;
    (groups[s.authorId] ??= []).add(s);
  }
  for (final g in groups.values) {
    g.sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }
  return groups.values.toList()..sort((a, b) {
    if (a.first.authorId == me.id) return -1;
    if (b.first.authorId == me.id) return 1;
    return b.last.createdAt.compareTo(a.last.createdAt);
  });
}

void openStories(
  BuildContext context,
  CaveBackend backend,
  CaveUser me,
  List<Story> stories, {
  bool archive = false,
}) => go<void>(
  context,
  StoryViewer(stories: stories, backend: backend, me: me, archive: archive),
  up: true,
);

void openStoryComposer(BuildContext context, CaveBackend backend) =>
    go<void>(context, StoryComposerScreen(backend: backend), up: true);

/// القصص: شبكة أغلفة، وزر إنشاء مجسّم.
class StoriesScreen extends StatelessWidget {
  const StoriesScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.c.surface,
    appBar: AppBar(
      toolbarHeight: 64,
      title: const Text('القصص'),
      actions: [
        Round3D(
          tooltip: 'أرشيف قصصي',
          ico: Ico.archive,
          size: 42,
          onPressed: () =>
              go<void>(context, StoryArchiveScreen(backend: backend, me: me)),
        ),
        const SizedBox(width: 9),
        CaveHeaderActions(backend: backend, me: me),
      ],
    ),
    body: StreamBuilder<List<Story>>(
      stream: backend.stories(),
      builder: (context, snap) {
        if (snap.hasError) return CaveErrorState(message: '${snap.error}');
        if (!snap.hasData) {
          return const CaveLoading(label: 'جارٍ تحميل القصص…');
        }
        final groups = groupStories(snap.data!, me);
        if (groups.isEmpty) {
          return EmptyState(
            ico: Ico.stories,
            title: 'لا قصص اليوم',
            subtitle: 'انشر قصتك الأولى، تبقى 24 ساعة ثم تختفي',
            action: 'أضف قصة',
            onAction: () => openStoryComposer(context, backend),
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.all(12),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 240,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: .64,
          ),
          itemCount: groups.length + 1,
          itemBuilder: (context, i) => Appear(
            key: ValueKey(i == 0 ? '' : groups[i - 1].first.authorId),
            order: i,
            child: i == 0
                ? _AddStory(
                    me: me,
                    onTap: () => openStoryComposer(context, backend),
                  )
                : _StoryTile(
                    group: groups[i - 1],
                    mine: groups[i - 1].first.authorId == me.id,
                    onTap: () =>
                        openStories(context, backend, me, groups[i - 1]),
                  ),
          ),
        );
      },
    ),
  );
}

class _AddStory extends StatelessWidget {
  const _AddStory({required this.me, required this.onTap});
  final CaveUser me;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Press3D(
    tone: Tone.plain,
    radius: 24,
    semanticLabel: 'أضف قصة',
    onPressed: onTap,
    child: const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon3D(Ico.camera, size: 84),
        SizedBox(height: 14),
        Center(child: Text('قصتي', style: TextStyle(fontSize: 18))),
      ],
    ),
  );
}

class _StoryTile extends StatelessWidget {
  const _StoryTile({
    required this.group,
    required this.mine,
    required this.onTap,
  });
  final List<Story> group;
  final bool mine;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final story = group.last;
    return Material(
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            StoryCover(story: story),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.center,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xB3000A1C)],
                ),
              ),
            ),
            PositionedDirectional(
              top: 8,
              start: 8,
              child: StoryRing(
                count: group.length,
                child: CaveAvatar(
                  name: story.authorName,
                  avatarB64: story.authorAvatarB64,
                  radius: 20,
                ),
              ),
            ),
            PositionedDirectional(
              start: 14,
              end: 14,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mine ? 'قصصي' : story.authorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    timeAgo(story.createdAt),
                    style: const TextStyle(color: Colors.white, fontSize: 13),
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

class StoryComposerScreen extends StatefulWidget {
  const StoryComposerScreen({super.key, required this.backend});
  final CaveBackend backend;
  @override
  State<StoryComposerScreen> createState() => _StoryComposerScreenState();
}

class _StoryComposerScreenState extends State<StoryComposerScreen> {
  final _text = TextEditingController();
  String? _image;
  int _background = 0;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pick(bool camera) => attempt(context, () async {
    final image = await pickImageB64(camera: camera);
    if (image != null && mounted) setState(() => _image = image);
  });

  Future<void> _publish() async {
    if (_busy) return;
    if (_image == null && _text.text.trim().isEmpty) {
      showCaveError(context, 'اكتب نصًا أو اختر صورة');
      return;
    }
    setState(() => _busy = true);
    final ok = await attempt(
      context,
      () => widget.backend.addStory(
        imageB64: _image,
        caption: _text.text,
        background: _background,
      ),
      done: 'نُشرت قصتك، تختفي بعد 24 ساعة',
    );
    if (!mounted) return;
    ok ? Navigator.pop(context) : setState(() => _busy = false);
  }

  Widget _backgrounds() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < storyBackgrounds.length; i++)
        Semantics(
          button: true,
          selected: i == _background,
          label: 'خلفية ${i + 1}',
          child: InkResponse(
            onTap: () => setState(() => _background = i),
            child: SizedBox.square(
              dimension: 50,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  width: i == _background ? 42 : 32,
                  height: i == _background ? 42 : 32,
                  decoration: storyDecoration(i).copyWith(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: i == _background ? 3.5 : 1.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final bytes = b64Bytes(_image);
    return Scaffold(
      backgroundColor: Colors.black,
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        decoration: bytes == null
            ? storyDecoration(_background)
            : const BoxDecoration(
                gradient: LinearGradient(colors: [Colors.black, Colors.black]),
              ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                child: Row(
                  children: [
                    Round3D(
                      tooltip: 'إغلاق',
                      icon: LucideIcons.x,
                      tone: Tone.glass,
                      size: 44,
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Spacer(),
                    Button3D(
                      _busy ? 'جارٍ النشر…' : 'انشر القصة',
                      small: true,
                      tone: Tone.plain,
                      busy: _busy,
                      onPressed: _publish,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (bytes != null) Image.memory(bytes, fit: BoxFit.contain),
                    Align(
                      alignment: bytes == null
                          ? Alignment.center
                          : Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: TextField(
                          controller: _text,
                          maxLength: 500,
                          maxLines: null,
                          textAlign: TextAlign.center,
                          cursorColor: Colors.white,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: bytes == null ? 30 : 20,
                            fontWeight: FontWeight.w800,
                          ),
                          decoration: InputDecoration(
                            filled: bytes != null,
                            fillColor: Colors.black54,
                            counterText: '',
                            hintText: bytes == null
                                ? 'اكتب قصتك…'
                                : 'تعليق (اختياري)',
                            hintStyle: TextStyle(
                              color: Colors.white70,
                              fontSize: bytes == null ? 30 : 18,
                              fontWeight: FontWeight.w700,
                            ),
                            focusedBorder: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (bytes == null) _backgrounds(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 18,
                  children: [
                    Round3D(
                      tooltip: 'صورة من المعرض',
                      ico: Ico.picture,
                      tone: Tone.glass,
                      size: 56,
                      onPressed: () => _pick(false),
                    ),
                    Round3D(
                      tooltip: 'التقاط صورة',
                      ico: Ico.camera,
                      tone: Tone.glass,
                      size: 56,
                      onPressed: () => _pick(true),
                    ),
                    if (bytes != null)
                      Round3D(
                        tooltip: 'إزالة الصورة',
                        ico: Ico.trash,
                        tone: Tone.glass,
                        size: 56,
                        onPressed: () => setState(() => _image = null),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// عارض قصص صديق واحد: تقدّم تلقائي، لمس للتنقل، ضغط مطوّل للإيقاف.
class StoryViewer extends StatefulWidget {
  const StoryViewer({
    super.key,
    required this.stories,
    required this.backend,
    required this.me,
    this.archive = false,
  });
  final List<Story> stories;
  final CaveBackend backend;
  final CaveUser me;
  final bool archive;
  @override
  State<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewer>
    with SingleTickerProviderStateMixin {
  late final _progress =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) _go(1);
        });
  final _reply = TextEditingController();
  final _focus = FocusNode();
  late final List<Story> _stories = [...widget.stories];
  int _index = 0;
  int _step = 1;
  int _burst = 0;
  Ico _burstIco = Ico.heart;
  Story get _story => _stories[_index];
  bool get _mine => _story.authorId == widget.me.id;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => _focus.hasFocus ? _pause() : _resume());
    _show();
  }

  @override
  void dispose() {
    _progress.dispose();
    _reply.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _pause() => _progress.stop();
  void _resume() {
    if (mounted && !_progress.isCompleted) _progress.forward();
  }

  void _show() {
    _progress.forward(from: 0);
    if (!widget.archive) {
      unawaited(widget.backend.viewStory(_story).catchError((Object _) {}));
    }
  }

  void _go(int step) {
    // أُغلق العارض أثناء حركة الخروج: لا نغلق الشاشة التي تحته.
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final next = _index + step;
    if (next >= _stories.length) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _step = step;
      _index = max(0, next);
    });
    _show();
  }

  /// يوقف التقدّم أثناء نافذة أو قائمة، ثم يكمله.
  Future<void> _paused(Future<void> Function() action) async {
    _pause();
    await attempt(context, action);
    _resume();
  }

  Future<void> _react(String emoji) => _paused(() async {
    setState(() {
      _burstIco = caveReactions[emoji] ?? Ico.heart;
      _burst++;
    });
    await widget.backend.reactStory(_story, emoji);
  });

  Future<void> _sendReply() async {
    final text = _reply.text.trim();
    if (text.isEmpty) return;
    _focus.unfocus();
    await _paused(() async {
      await widget.backend.replyStory(_story, text);
      _reply.clear();
      if (mounted) showCaveOk(context, 'أُرسل ردك في الرسائل');
    });
  }

  Future<void> _delete() => _paused(() async {
    if (!await confirmCave(
      context,
      'حذف القصة؟',
      action: 'احذف',
      danger: true,
    )) {
      return;
    }
    widget.archive
        ? await widget.backend.deleteArchivedStory(_story.id)
        : await widget.backend.deleteStory(_story);
    if (mounted) Navigator.pop(context);
  });

  Future<void> _menu() => _paused(() async {
    final action = await showActions(context, const [
      SheetAction('mute', Ico.mute, 'كتم قصصه'),
      SheetAction('report', Ico.flag, 'إبلاغ', danger: true),
    ]);
    if (action == 'mute') {
      final me = widget.backend.currentUser ?? widget.me;
      await widget.backend.setPrivateList('storyMutedIds', [
        ...me.storyMutedIds,
        _story.authorId,
      ]);
      if (!mounted) return;
      showCaveOk(context, 'كُتمت قصص ${_story.authorName}');
      Navigator.pop(context);
    } else if (action == 'report' && mounted) {
      await showReportSheet(
        context,
        widget.backend,
        kind: 'story',
        targetId: _story.id,
        targetPath: 'stories/${_story.id}',
        authorId: _story.authorId,
        authorName: _story.authorName,
        excerpt: _story.caption,
      );
    }
  });

  Future<void> _viewers(List<StoryView> views) => _paused(
    () => showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: StreamBuilder<List<CaveUser>>(
          stream: widget.backend.users(),
          builder: (context, snap) {
            final users = {for (final u in snap.data ?? <CaveUser>[]) u.id: u};
            return ListView(
              children: [
                ListTile(
                  leading: const Icon3D(Ico.eye, size: 32),
                  title: Text(
                    'شاهدها ${views.length} • '
                    'تفاعل ${views.where((v) => v.reaction.isNotEmpty).length}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                for (final v in views)
                  ListTile(
                    leading: CaveAvatar(
                      name: users[v.userId]?.name ?? '؟',
                      avatarB64: users[v.userId]?.avatarB64,
                    ),
                    title: Text(users[v.userId]?.name ?? 'عضو'),
                    subtitle: Text(timeAgo(v.at)),
                    trailing: v.reaction.isEmpty
                        ? null
                        : ReactionIcon(v.reaction, size: 30),
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _bars() => Row(
    children: [
      for (var i = 0; i < _stories.length; i++)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: AnimatedBuilder(
              animation: _progress,
              builder: (_, _) => LinearProgressIndicator(
                minHeight: 4,
                borderRadius: BorderRadius.circular(4),
                color: Colors.white,
                backgroundColor: Colors.white30,
                value: i < _index
                    ? 1
                    : i == _index
                    ? _progress.value
                    : 0,
              ),
            ),
          ),
        ),
    ],
  );

  Widget _footer() {
    if (widget.archive) {
      return Text(
        'شاهدها ${_story.viewCount}',
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white),
      );
    }
    if (_mine) {
      return StreamBuilder<List<StoryView>>(
        key: ValueKey(_story.id),
        stream: widget.backend.storyViews(_story),
        builder: (context, snap) {
          final views = snap.data ?? const <StoryView>[];
          return Center(
            child: Button3D(
              'شاهدها ${views.length}',
              ico: Ico.eye,
              tone: Tone.glass,
              small: true,
              onPressed: () => _viewers(views),
            ),
          );
        },
      );
    }
    if (widget.backend.isLocal) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ReactionRow(onPick: _react, size: 38),
        const SizedBox(height: 6),
        TextField(
          controller: _reply,
          focusNode: _focus,
          maxLength: 1000,
          textInputAction: TextInputAction.send,
          style: const TextStyle(color: Colors.white),
          onSubmitted: (_) => _sendReply(),
          decoration: InputDecoration(
            counterText: '',
            fillColor: Colors.black38,
            hintText: 'رد على ${_story.authorName}…',
            hintStyle: const TextStyle(color: Colors.white),
            suffixIcon: IconButton(
              tooltip: 'إرسال الرد',
              icon: const Icon(LucideIcons.sendHorizontal, color: Colors.white),
              onPressed: _sendReply,
            ),
          ),
        ),
      ],
    );
  }

  /// كل قصة وجه من مكعب يدور إلى التالية.
  Widget _cube(Widget child, Animation<double> a) {
    final dir = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
    return AnimatedBuilder(
      animation: a,
      child: child,
      builder: (context, child) {
        // يُحسب هنا لا عند البناء: القصة الداخلة تصبح خارجة بعد الانتقال.
        final entering = child!.key == ValueKey(_story.id);
        final turn = (1 - a.value) * (entering ? 1 : -1) * _step * dir;
        return Transform(
          alignment: turn > 0 ? Alignment.centerLeft : Alignment.centerRight,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .0011)
            ..translateByDouble(
              turn * MediaQuery.sizeOf(context).width,
              0,
              0,
              1,
            )
            ..rotateY(-turn * pi / 2.4),
          child: child,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final story = _story;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSwitcher(
            duration: Duration(milliseconds: motionOff(context) ? 0 : 420),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: _cube,
            child: _StoryPage(key: ValueKey(story.id), story: story),
          ),
          // في العربية التالي جهة اليسار، كاتجاه القراءة.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onLongPressStart: (_) => _pause(),
            onLongPressEnd: (_) => _resume(),
            onVerticalDragEnd: (d) {
              if ((d.primaryVelocity ?? 0) > 500) Navigator.pop(context);
            },
            onTapUp: (d) {
              if (_focus.hasFocus) return _focus.unfocus();
              final left =
                  d.localPosition.dx < MediaQuery.sizeOf(context).width / 2;
              _go(left == rtl ? 1 : -1);
            },
          ),
          Center(
            child: SizedBox.square(
              dimension: 300,
              child: ReactionBurst(trigger: _burst, ico: _burstIco),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _bars(),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      CaveAvatar(
                        name: story.authorName,
                        avatarB64: story.authorAvatarB64,
                        radius: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              story.authorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                height: 1.3,
                              ),
                            ),
                            Text(
                              timeAgo(story.createdAt),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_mine)
                        IconButton(
                          tooltip: 'حذف القصة',
                          icon: const Icon(
                            LucideIcons.trash2,
                            color: Colors.white,
                          ),
                          onPressed: _delete,
                        )
                      else if (!widget.backend.isLocal)
                        IconButton(
                          tooltip: 'خيارات القصة',
                          icon: const Icon(
                            LucideIcons.ellipsis,
                            color: Colors.white,
                          ),
                          onPressed: _menu,
                        ),
                      IconButton(
                        tooltip: 'إغلاق',
                        icon: const Icon(LucideIcons.x, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Spacer(),
                  if (story.imageB64 != null && story.caption.isNotEmpty)
                    Center(
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          story.caption,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  _footer(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// محتوى القصة وحده: الصورة فوق نسخة ضبابية منها، أو النص على خلفيته.
class _StoryPage extends StatelessWidget {
  const _StoryPage({super.key, required this.story});
  final Story story;
  @override
  Widget build(BuildContext context) {
    final bytes = b64Bytes(story.imageB64);
    if (bytes != null) {
      return ColoredBox(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
              child: Opacity(
                opacity: .55,
                child: Image.memory(bytes, fit: BoxFit.cover, cacheWidth: 120),
              ),
            ),
            Image.memory(bytes, fit: BoxFit.contain),
          ],
        ),
      );
    }
    return DecoratedBox(
      decoration: storyDecoration(story.background),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Text(
            story.caption,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 31,
              height: 1.45,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

/// غلاف قصة: صورتها أو خلفيتها ونصها.
class StoryCover extends StatelessWidget {
  const StoryCover({super.key, required this.story});
  final Story story;
  @override
  Widget build(BuildContext context) {
    final bytes = b64Bytes(story.imageB64);
    if (bytes != null) {
      return Image.memory(bytes, fit: BoxFit.cover, cacheWidth: 480);
    }
    return DecoratedBox(
      decoration: storyDecoration(story.background),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 56, 12, 56),
        child: Center(
          child: Text(
            story.caption,
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 17,
            ),
          ),
        ),
      ),
    );
  }
}

/// قصصي المنتهية، لا يراها غيري.
class StoryArchiveScreen extends StatelessWidget {
  const StoryArchiveScreen({
    super.key,
    required this.backend,
    required this.me,
  });
  final CaveBackend backend;
  final CaveUser me;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.c.surface,
    appBar: AppBar(title: const Text('أرشيف قصصي')),
    body: StreamBuilder<List<Story>>(
      stream: backend.storyArchive(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const CaveErrorState(message: 'تعذّر تحميل الأرشيف');
        }
        if (!snap.hasData) return const CaveLoading();
        final stories = snap.data!;
        if (stories.isEmpty) {
          return const EmptyState(
            ico: Ico.archive,
            title: 'الأرشيف فارغ',
            subtitle: 'قصصك المنتهية تنتقل إلى هنا، ولا يراها غيرك',
          );
        }
        return GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 2,
            crossAxisSpacing: 2,
            childAspectRatio: .62,
          ),
          itemCount: stories.length,
          itemBuilder: (context, i) => InkWell(
            onTap: () =>
                openStories(context, backend, me, [stories[i]], archive: true),
            child: StoryCover(story: stories[i]),
          ),
        );
      },
    ),
  );
}
