import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'models.dart';
import 'pickers.dart';
import 'theme.dart';
import 'ui.dart';

/// خلفيات القصة النصية؛ يُحفظ الرقم فقط. ألوان الهوية بلا بنفسجي ولا وردي.
const storyBackgrounds = [
  [Color(0xFF0A1F44), Color(0xFF1565D8)],
  [Color(0xFF0B5D4E), Color(0xFF2EC4A6)],
  [Color(0xFF1B2838), Color(0xFF4A6178)],
  [Color(0xFF7A3E12), Color(0xFFD98032)],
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
}) => Navigator.push(
  context,
  MaterialPageRoute<void>(
    builder: (_) => StoryViewer(
      stories: stories,
      backend: backend,
      me: me,
      archive: archive,
    ),
  ),
);

void openStoryComposer(BuildContext context, CaveBackend backend) =>
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => StoryComposerScreen(backend: backend),
      ),
    );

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

  Future<void> _pick(bool camera) async {
    try {
      final image = await pickImageB64(camera: camera);
      if (image != null && mounted) setState(() => _image = image);
    } catch (e) {
      if (mounted) showCaveError(context, e);
    }
  }

  Future<void> _publish() async {
    if (_busy) return;
    if (_image == null && _text.text.trim().isEmpty) {
      showCaveError(context, 'اكتب نصًا أو اختر صورة');
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.backend.addStory(
        imageB64: _image,
        caption: _text.text,
        background: _background,
      );
      if (!mounted) return;
      showCaveOk(context, 'نُشرت قصتك، تختفي بعد 24 ساعة');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        showCaveError(context, e);
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = b64Bytes(_image);
    return Scaffold(
      appBar: AppBar(title: const Text('قصة جديدة')),
      body: Column(
        children: [
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(16),
              clipBehavior: Clip.antiAlias,
              decoration: storyDecoration(_background)
                  .copyWith(borderRadius: BorderRadius.circular(24)),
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
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.black26,
                          counterText: '',
                          hintText: bytes == null
                              ? 'اكتب قصتك…'
                              : 'تعليق (اختياري)',
                          hintStyle: const TextStyle(color: Colors.white70),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (bytes == null)
                for (var i = 0; i < storyBackgrounds.length; i++)
                  Semantics(
                    button: true,
                    selected: i == _background,
                    label: 'خلفية ${i + 1}',
                    child: InkWell(
                      onTap: () => setState(() => _background = i),
                      customBorder: const CircleBorder(),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: storyDecoration(i).copyWith(
                            shape: BoxShape.circle,
                            border: i == _background
                                ? Border.all(color: CaveColors.mint, width: 3)
                                : null,
                          ),
                        ),
                      ),
                    ),
                  )
              else
                TextButton.icon(
                  onPressed: () => setState(() => _image = null),
                  icon: const Icon(LucideIcons.x),
                  label: const Text('إزالة الصورة'),
                ),
              IconButton(
                tooltip: 'صورة من المعرض',
                onPressed: () => _pick(false),
                icon: const Icon(LucideIcons.image),
              ),
              IconButton(
                tooltip: 'التقاط صورة',
                onPressed: () => _pick(true),
                icon: const Icon(LucideIcons.camera),
              ),
            ],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: _busy ? null : _publish,
                icon: const Icon(LucideIcons.send),
                label: Text(_busy ? 'جارٍ النشر…' : 'انشر القصة'),
              ),
            ),
          ),
        ],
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
    setState(() => _index = next < 0 ? 0 : next);
    _show();
  }

  /// يوقف التقدّم أثناء نافذة أو قائمة، ثم يكمله.
  Future<void> _paused(Future<void> Function() action) async {
    _pause();
    try {
      await action();
    } catch (e) {
      if (mounted) showCaveError(context, e);
    }
    _resume();
  }

  Future<void> _react(String emoji) => _paused(() async {
    await widget.backend.reactStory(_story, emoji);
    if (mounted) showCaveOk(context, 'أُرسل تفاعلك $emoji');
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

  Future<void> _menu(String action) => _paused(() async {
    if (action == 'mute') {
      final me = widget.backend.currentUser ?? widget.me;
      await widget.backend.setPrivateList('storyMutedIds', [
        ...me.storyMutedIds,
        _story.authorId,
      ]);
      if (!mounted) return;
      showCaveOk(context, 'كُتمت قصص ${_story.authorName}');
      Navigator.pop(context);
    } else {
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
                    trailing: Text(
                      v.reaction,
                      style: const TextStyle(fontSize: 22),
                    ),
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
                minHeight: 3,
                borderRadius: BorderRadius.circular(3),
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
        style: const TextStyle(color: Colors.white70),
      );
    }
    if (_mine) {
      return StreamBuilder<List<StoryView>>(
        key: ValueKey(_story.id),
        stream: widget.backend.storyViews(_story),
        builder: (context, snap) {
          final views = snap.data ?? const <StoryView>[];
          return TextButton.icon(
            onPressed: () => _viewers(views),
            icon: const Icon(LucideIcons.eye, color: Colors.white),
            label: Text(
              'شاهدها ${views.length}',
              style: const TextStyle(color: Colors.white),
            ),
          );
        },
      );
    }
    if (widget.backend.isLocal) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final e in caveReactions)
              IconButton(
                tooltip: 'تفاعل $e',
                icon: Text(e, style: const TextStyle(fontSize: 24)),
                onPressed: () => _react(e),
              ),
          ],
        ),
        TextField(
          controller: _reply,
          focusNode: _focus,
          maxLength: 1000,
          style: const TextStyle(color: Colors.white),
          onSubmitted: (_) => _sendReply(),
          decoration: InputDecoration(
            counterText: '',
            filled: true,
            fillColor: Colors.white12,
            hintText: 'رد على ${_story.authorName}…',
            hintStyle: const TextStyle(color: Colors.white70),
            suffixIcon: IconButton(
              tooltip: 'إرسال الرد',
              icon: const Icon(LucideIcons.send, color: Colors.white),
              onPressed: _sendReply,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final story = _story;
    final bytes = b64Bytes(story.imageB64);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (bytes != null)
            Image.memory(bytes, fit: BoxFit.contain)
          else
            DecoratedBox(
              decoration: storyDecoration(story.background),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(30),
                  child: Text(
                    story.caption,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      height: 1.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          // في العربية التالي جهة اليسار، كاتجاه القراءة.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onLongPressStart: (_) => _pause(),
            onLongPressEnd: (_) => _resume(),
            onTapUp: (d) {
              if (_focus.hasFocus) return _focus.unfocus();
              final left =
                  d.localPosition.dx < MediaQuery.sizeOf(context).width / 2;
              _go(left == rtl ? 1 : -1);
            },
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
                        radius: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${story.authorName} • ${timeAgo(story.createdAt)}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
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
                        PopupMenuButton<String>(
                          tooltip: 'خيارات القصة',
                          icon: const Icon(
                            LucideIcons.ellipsis,
                            color: Colors.white,
                          ),
                          onOpened: _pause,
                          onCanceled: _resume,
                          onSelected: _menu,
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'mute',
                              child: Text('كتم قصصه'),
                            ),
                            PopupMenuItem(
                              value: 'report',
                              child: Text('إبلاغ'),
                            ),
                          ],
                        ),
                      IconButton(
                        tooltip: 'إغلاق',
                        icon: const Icon(LucideIcons.x, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Spacer(),
                  if (bytes != null && story.caption.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black45,
                        borderRadius: BorderRadius.circular(14),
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

/// غلاف قصة: صورتها أو خلفيتها ونصها.
class StoryCover extends StatelessWidget {
  const StoryCover({super.key, required this.story});
  final Story story;
  @override
  Widget build(BuildContext context) {
    final bytes = b64Bytes(story.imageB64);
    if (bytes != null) return Image.memory(bytes, fit: BoxFit.cover);
    return DecoratedBox(
      decoration: storyDecoration(story.background),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 56),
        child: Center(
          child: Text(
            story.caption,
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 16,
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
            icon: LucideIcons.archive,
            title: 'الأرشيف فارغ',
            subtitle: 'قصصك المنتهية تنتقل إلى هنا، ولا يراها غيرك',
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.all(14),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.65,
          ),
          itemCount: stories.length,
          itemBuilder: (context, i) => InkWell(
            onTap: () =>
                openStories(context, backend, me, [stories[i]], archive: true),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: StoryCover(story: stories[i]),
            ),
          ),
        );
      },
    ),
  );
}
