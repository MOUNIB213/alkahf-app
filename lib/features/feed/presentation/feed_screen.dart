import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lucide_icons_flutter/lucide_icons_600.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/gen/strings.dart';
import '../../stories/presentation/story_niche.dart';

class PostItem {
  const PostItem({
    required this.id,
    required this.author,
    required this.time,
    required this.text,
    this.avatar,
    this.images = const [],
    this.likes = 0,
    this.comments = 0,
    this.liked = false,
    this.saved = false,
    this.pinned = false,
    this.online = false,
    this.closeOnly = false,
  });
  final String id, author, time, text;
  final ImageProvider? avatar;
  final List<ImageProvider> images;
  final int likes, comments;
  final bool liked, saved, pinned, online, closeOnly;
}

enum FeedState { loading, ready, error }

/// الرئيسية: ألواح حجر بعرض الشاشة يفصلها ظل، لا بطاقات متشابهة.
class FeedScreen extends StatelessWidget {
  const FeedScreen({
    super.key,
    required this.me,
    this.state = FeedState.ready,
    this.posts = const [],
    this.stories = const [],
    this.unreadNotifications = 0,
    this.onRefresh,
  });
  final String me;
  final FeedState state;
  final List<PostItem> posts;
  final List<StoryItem> stories;
  final int unreadNotifications;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    return Column(
      children: [
        Container(
          height: 68 + MediaQuery.paddingOf(context).top,
          color: t.surface,
          padding: EdgeInsetsDirectional.only(
            top: MediaQuery.paddingOf(context).top,
            start: 16,
            end: 4,
          ),
          child: Row(
            children: [
              CaveWordmark(s.appName, size: 27),
              const Spacer(),
              LabeledIcon(
                icon: LucideIcons.plus,
                label: s.create,
                onTap: () {},
              ),
              LabeledIcon(
                icon: LucideIcons.phone,
                label: s.calls,
                onTap: () {},
              ),
              LabeledIcon(
                icon: LucideIcons.bell,
                label: s.notifications,
                badge: unreadNotifications,
                onTap: () {},
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: t.onPrimary,
            backgroundColor: t.primary,
            onRefresh: onRefresh ?? () async {},
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                ColoredBox(
                  color: t.surface,
                  child: Column(
                    children: [
                      if (state == FeedState.ready) _stories(context),
                      if (state == FeedState.loading) const _StoryBones(),
                      _composer(context, t, s),
                    ],
                  ),
                ),
                ...switch (state) {
                  FeedState.loading => [
                    CaveSkeleton(
                      label: s.loading,
                      child: const Column(
                        children: [_PostBones(), _PostBones(image: true)],
                      ),
                    ),
                  ],
                  FeedState.error => [
                    CaveNotice(
                      error: true,
                      icon: LucideIcons.wifiOff,
                      title: s.feedErrorTitle,
                      body: s.feedErrorBody,
                      action: s.retry,
                      actionIcon: LucideIcons.refreshCw,
                      onAction: () {},
                    ),
                  ],
                  FeedState.ready when posts.isEmpty => [
                    CaveNotice(
                      icon: LucideIcons.image,
                      title: s.feedEmptyTitle,
                      body: s.feedEmptyBody,
                      action: s.feedEmptyAction,
                      actionIcon: LucideIcons.plus,
                      onAction: () {},
                    ),
                  ],
                  FeedState.ready => [
                    for (final p in posts)
                      PostSlab(key: ValueKey(p.id), post: p),
                  ],
                },
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _stories(BuildContext context) => SizedBox(
    height: 104 + MediaQuery.textScalerOf(context).scale(22),
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      children: [
        AddStoryNiche(onTap: () {}),
        for (final e in stories) ...[
          const SizedBox(width: 10),
          StoryNiche(story: e, onTap: () {}),
        ],
      ],
    ),
  );

  Widget _composer(
    BuildContext context,
    CaveTokens t,
    CaveStrings s,
  ) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 8, 10),
    child: Row(
      children: [
        CaveAvatar(name: me, size: 40),
        const SizedBox(width: 10),
        Expanded(
          child: CavePressable(
            onTap: () {},
            tilt: .02,
            child: Container(
              height: 48,
              alignment: AlignmentDirectional.centerStart,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: t.canvas,
                borderRadius: BorderRadius.circular(CaveSpace.rControl),
              ),
              child: Text(
                s.composerHint,
                style: CaveType.body.copyWith(color: t.inkMute, height: 1.3),
              ),
            ),
          ),
        ),
        LabeledIcon(icon: LucideIcons.image, label: s.addPhoto, onTap: () {}),
      ],
    ),
  );
}

class PostSlab extends StatefulWidget {
  const PostSlab({super.key, required this.post});
  final PostItem post;

  @override
  State<PostSlab> createState() => _PostSlabState();
}

class _PostSlabState extends State<PostSlab>
    with SingleTickerProviderStateMixin {
  late bool _liked = widget.post.liked;
  late bool _saved = widget.post.saved;
  late final _beat = AnimationController(
    vsync: this,
    duration: CaveMotion.move,
    value: 1,
  );

  @override
  void didUpdateWidget(PostSlab old) {
    super.didUpdateWidget(old);
    // الحقيقة من المستودع دائمًا، لا من لمسة سابقة ولا من منشور آخر.
    if (old.post.id != widget.post.id || old.post.liked != widget.post.liked) {
      _liked = widget.post.liked;
    }
    if (old.post.id != widget.post.id || old.post.saved != widget.post.saved) {
      _saved = widget.post.saved;
    }
  }

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final p = widget.post;
    final likes = p.likes + (_liked ? 1 : 0) - (p.liked ? 1 : 0);
    final count = CaveType.caption.copyWith(color: t.inkMute);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      color: t.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (p.pinned)
            Container(
              color: t.amberTint,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  Icon(LucideIcons.pin, size: 15, color: t.amberInk),
                  const SizedBox(width: 7),
                  Text(
                    s.pinnedByAdmin,
                    style: CaveType.caption.copyWith(
                      color: t.amberInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 6, 0),
            child: Row(
              children: [
                CaveAvatar(name: p.author, image: p.avatar, online: p.online),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.author,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: CaveType.title.copyWith(
                          color: t.ink,
                          height: 1.4,
                        ),
                      ),
                      Row(
                        children: [
                          Text(p.time, style: count),
                          const SizedBox(width: 8),
                          Icon(
                            p.closeOnly ? LucideIcons.lock : LucideIcons.users,
                            size: 13,
                            color: t.inkMute,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              p.closeOnly ? s.audienceClose : s.audienceAll,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: count,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                CavePressable(
                  onTap: () {},
                  label: s.postMenu,
                  child: SizedBox.square(
                    dimension: 48,
                    child: Icon(LucideIcons.ellipsis, color: t.inkSoft),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Text(p.text, style: CaveType.body.copyWith(color: t.ink)),
          ),
          if (p.images.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Row(
                  children: [
                    for (final (i, img) in p.images.take(2).indexed) ...[
                      if (i > 0) const SizedBox(width: 3),
                      Expanded(
                        child: Image(
                          image: img,
                          fit: BoxFit.cover,
                          height: double.infinity,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          if (likes + p.comments > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(s.likesCount(likes), style: count),
                  Text(s.commentsCount(p.comments), style: count),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
            child: Row(
              children: [
                _action(
                  ScaleTransition(
                    scale: Tween(begin: .82, end: 1.0).animate(
                      CurvedAnimation(parent: _beat, curve: CaveMotion.curve),
                    ),
                    child: Icon(
                      _liked ? LucideIcons600.heart : LucideIcons.heart,
                      size: 20,
                      color: _liked ? t.steel : t.inkSoft,
                    ),
                  ),
                  s.like,
                  _liked,
                  () {
                    setState(() => _liked = !_liked);
                    if (!CaveMotion.off(context)) _beat.forward(from: 0);
                  },
                ),
                _action(
                  Icon(LucideIcons.messageCircle, size: 20, color: t.inkSoft),
                  s.comment,
                  false,
                  () {},
                ),
                _action(
                  Icon(LucideIcons.send, size: 20, color: t.inkSoft),
                  s.share,
                  false,
                  () {},
                ),
                _action(
                  Icon(
                    _saved ? LucideIcons600.bookmark : LucideIcons.bookmark,
                    size: 20,
                    color: _saved ? t.steel : t.inkSoft,
                  ),
                  s.save,
                  _saved,
                  () => setState(() => _saved = !_saved),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _action(Widget icon, String label, bool on, VoidCallback tap) {
    final t = context.cave;
    return Expanded(
      child: CavePressable(
        onTap: tap,
        selected: on,
        child: SizedBox(
          height: 48,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon,
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CaveType.caption.copyWith(
                    color: on ? t.steel : t.inkSoft,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StoryBones extends StatelessWidget {
  const _StoryBones();

  @override
  Widget build(BuildContext context) => CaveSkeleton(
    label: CaveStrings.of(context).loading,
    child: SizedBox(
      height: 126,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < 6; i++)
              const Padding(
                padding: EdgeInsetsDirectional.only(end: 10),
                child: Bone(width: 74, height: 92, arch: true),
              ),
          ],
        ),
      ),
    ),
  );
}

class _PostBones extends StatelessWidget {
  const _PostBones({this.image = false});
  final bool image;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 8),
    color: context.cave.surface,
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Bone(width: 44, height: 49, arch: true),
            SizedBox(width: 11),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Bone(width: 118, height: 14),
                SizedBox(height: 8),
                Bone(width: 78, height: 11),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Bone(width: double.infinity, height: 13),
        const SizedBox(height: 10),
        const Bone(width: 190, height: 13),
        if (image) ...[
          const SizedBox(height: 14),
          const Bone(width: double.infinity, height: 150),
        ],
      ],
    ),
  );
}
