import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/components.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/format.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import '../../people/presentation/report_sheet.dart';
import 'story_face.dart';

/// قصص صديق ثم من بعده. تتوقف باللمس المطوّل والكتابة وكل نافذة.
class StoryViewer extends ConsumerStatefulWidget {
  const StoryViewer({super.key, required this.author});
  final String author;

  @override
  ConsumerState<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends ConsumerState<StoryViewer>
    with SingleTickerProviderStateMixin {
  late final _clock =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) _go(1);
        });
  final _reply = TextEditingController();
  final _focus = FocusNode();

  /// لقطة عند الفتح: وصول قصة جديدة لا يبدّل ما أمامك.
  late final List<Story> _stories;
  int _at = 0;

  Story get _story => _stories[_at];
  bool get _mine => _story.authorId == ref.read(myIdProvider);

  @override
  void initState() {
    super.initState();
    final groups = ref.read(storyGroupsProvider);
    final start = groups.indexWhere((g) => g.authorId == widget.author);
    _stories = start < 0
        ? const []
        : [
            ...groups[start].stories,
            // قصصي وحدها؛ وعند صديق أكمل إلى من لم أشاهد بعده.
            if (widget.author != ref.read(myIdProvider))
              for (final g in groups.skip(start + 1))
                if (!g.seen) ...g.stories,
          ];
    if (_stories.isEmpty) return;
    final seen = ref.read(seenStoriesProvider);
    final fresh = groups[start].stories.indexWhere((s) => !seen.contains(s.id));
    _at = !_mine && fresh > 0 ? fresh : 0;
    _focus.addListener(() => _focus.hasFocus ? _pause() : _resume());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _show();
    });
  }

  @override
  void dispose() {
    _clock.dispose();
    _reply.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _pause() => _clock.stop();
  void _resume() {
    if (mounted && !_clock.isCompleted) _clock.forward();
  }

  void _show() {
    _clock.forward(from: 0);
    if (_mine) return;
    ref.read(seenStoriesProvider.notifier).add(_story.id);
    unawaited(
      ref.read(backendProvider).viewStory(_story).catchError((Object _) {}),
    );
  }

  void _go(int step) {
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final next = _at + step;
    if (next >= _stories.length) return Navigator.pop(context);
    setState(() => _at = next < 0 ? 0 : next);
    _show();
  }

  Future<void> _paused(Future<void> Function() action) async {
    _pause();
    await attempt(context, action);
    _resume();
  }

  Future<void> _sendReply() async {
    final text = _reply.text.trim();
    if (text.isEmpty) return;
    _focus.unfocus();
    await _paused(() async {
      await ref.read(backendProvider).replyStory(_story, text);
      _reply.clear();
      if (mounted) showCaveToast(context, CaveStrings.of(context).storyReplied);
    });
  }

  Future<void> _menu() => _paused(() async {
    final s = CaveStrings.of(context);
    final b = ref.read(backendProvider);
    final story = _story;
    final action = await showCaveActions(context, [
      if (_mine)
        SheetAction('delete', LucideIcons.trash2, s.delete, danger: true)
      else ...[
        SheetAction('mute', LucideIcons.bellOff, s.storyMute),
        SheetAction('report', LucideIcons.flag, s.report),
      ],
    ]);
    if (action == null || !mounted) return;
    switch (action) {
      case 'delete':
        final ok = await confirmCave(
          context,
          title: s.storyDeleteTitle,
          body: s.storyDeleteBody,
          action: s.delete,
        );
        if (!ok) return;
        await b.deleteStory(story);
        if (mounted) Navigator.pop(context);
      case 'mute':
        await b.setPrivateList('storyMutedIds', [
          ...?ref.read(meProvider)?.storyMutedIds,
          story.authorId,
        ]);
        if (!mounted) return;
        showCaveToast(context, s.storyMuted(story.authorName));
        Navigator.pop(context);
      case 'report':
        await showReportSheet(
          context,
          kind: 'story',
          targetId: story.id,
          targetPath: 'stories/${story.id}',
          authorId: story.authorId,
          authorName: story.authorName,
          excerpt: story.caption,
        );
    }
  });

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    if (_stories.isEmpty) {
      return CavePage(
        title: s.storiesTitle,
        body: CaveEmpty(
          icon: LucideIcons.lampCeiling,
          title: s.errContentGone,
          body: s.storiesNote,
        ),
      );
    }
    final story = _story;
    return Scaffold(
      backgroundColor: t.rail,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: StoryBars(
                count: _stories
                    .where((e) => e.authorId == story.authorId)
                    .length,
                index: _stories
                    .take(_at)
                    .where((e) => e.authorId == story.authorId)
                    .length,
                clock: _clock,
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 4, 6),
              child: Row(
                children: [
                  MemberAvatar(
                    id: story.authorId,
                    name: story.authorName,
                    size: 36,
                    showOnline: false,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _mine ? s.storyMine : story.authorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: CaveType.title.copyWith(
                            color: t.railInk,
                            height: 1.3,
                          ),
                        ),
                        Text(
                          agoOf(s, story.createdAt),
                          style: CaveType.micro.copyWith(color: t.railMute),
                        ),
                      ],
                    ),
                  ),
                  LabeledIcon(
                    icon: LucideIcons.ellipsis,
                    label: s.more,
                    color: t.railInk,
                    onTap: _menu,
                  ),
                  LabeledIcon(
                    icon: LucideIcons.x,
                    label: s.close,
                    color: t.railInk,
                    onTap: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(CaveSpace.rSheet),
                  child: StoryStage(
                    story: story,
                    onNext: () => _go(1),
                    onPrevious: () => _go(-1),
                    onHold: _pause,
                    onRelease: _resume,
                    onUnfocus: _focus.hasFocus ? _focus.unfocus : null,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: _mine ? _views(t, s, story) : _answer(t, s, story),
        ),
      ),
    );
  }

  Widget _views(CaveTokens t, CaveStrings s, Story story) {
    final views = ref.watch(storyViewsProvider(story)).value ?? const [];
    return CavePressable(
      onTap: views.isEmpty
          ? null
          : () => _paused(
              () => showCaveSheet<void>(
                context,
                (context) => _ViewersSheet(views),
              ),
            ),
      ink: t.railInk,
      child: SizedBox(
        height: 60,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.eye, color: t.railInk, size: 20),
            const SizedBox(width: 8),
            Text(
              s.storyViews(views.length),
              style: CaveType.label.copyWith(color: t.railInk),
            ),
          ],
        ),
      ),
    );
  }

  Widget _answer(CaveTokens t, CaveStrings s, Story story) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ReactionBar(
          color: t.railInk,
          onPick: (k) => _paused(() async {
            await ref.read(backendProvider).reactStory(story, k);
            if (mounted) showCaveToast(context, reactionLabel(s, k));
          }),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _reply,
                focusNode: _focus,
                maxLength: 1000,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendReply(),
                decoration: InputDecoration(
                  hintText: s.storyReplyHint(story.authorName),
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(width: 8),
            CavePressable(
              onTap: _sendReply,
              label: s.send,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: t.go,
                  borderRadius: BorderRadius.circular(CaveSpace.rControl),
                ),
                child: Icon(LucideIcons.send, size: 22, color: t.onGo),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class StoryBars extends StatelessWidget {
  const StoryBars({
    super.key,
    required this.count,
    required this.index,
    required this.clock,
  });
  final int count, index;
  final Animation<double> clock;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    return Row(
      children: [
        for (var i = 0; i < count; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: AnimatedBuilder(
                animation: clock,
                builder: (_, _) => LinearProgressIndicator(
                  minHeight: 3,
                  borderRadius: BorderRadius.circular(3),
                  color: t.amber,
                  backgroundColor: t.railInk.withValues(alpha: .25),
                  value: i < index
                      ? 1
                      : i == index
                      ? clock.value
                      : 0,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// القصة نفسها، ونصفاها: التالي إلى اليسار كاتجاه القراءة.
class StoryStage extends StatelessWidget {
  const StoryStage({
    super.key,
    required this.story,
    required this.onNext,
    required this.onPrevious,
    this.onHold,
    this.onRelease,
    this.onUnfocus,
  });
  final Story story;
  final VoidCallback onNext, onPrevious;
  final VoidCallback? onHold, onRelease, onUnfocus;

  @override
  Widget build(BuildContext context) {
    final s = CaveStrings.of(context);
    Widget half(String label, VoidCallback tap) => Expanded(
      child: Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onUnfocus ?? tap,
          onLongPressStart: (_) => onHold?.call(),
          onLongPressEnd: (_) => onRelease?.call(),
        ),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSwitcher(
          duration: CaveMotion.off(context) ? Duration.zero : CaveMotion.move,
          child: StoryFace(story, key: ValueKey(story.id), fit: BoxFit.contain),
        ),
        if (story.imageB64 != null && story.caption.isNotEmpty)
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              color: const Color(0x99030812),
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
              child: Text(
                story.caption,
                textAlign: TextAlign.center,
                style: CaveType.body.copyWith(color: Colors.white),
              ),
            ),
          ),
        Row(
          children: [
            half(s.storyPrevious, onPrevious),
            half(s.storyNext, onNext),
          ],
        ),
      ],
    );
  }
}

class _ViewersSheet extends ConsumerWidget {
  const _ViewersSheet(this.views);
  final List<StoryView> views;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final people = ref.watch(memberMapProvider);
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        SectionTitle(s.storyViews(views.length)),
        for (final v in views)
          CaveRow(
            leading: MemberAvatar(id: v.userId, name: '', size: 40),
            title: people[v.userId]?.name ?? s.memberFallback,
            subtitle: agoOf(s, v.at),
            trailing: v.reaction.isEmpty
                ? null
                : Icon(
                    reactionIcon(v.reaction, on: true),
                    color: t.steel,
                    semanticLabel: reactionLabel(s, v.reaction),
                  ),
          ),
      ],
    );
  }
}
