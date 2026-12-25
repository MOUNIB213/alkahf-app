import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design/components.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../core/errors.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import '../../stories/presentation/story_niche.dart';
import 'post_slab.dart';

/// الرئيسية: ألواح حجر بعرض الشاشة يفصلها ظل، لا بطاقات متشابهة.
class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 900) _more();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _more() {
    final posts = ref.read(postsProvider);
    final limit = ref.read(feedLimitProvider);
    // صفحة ناقصة = وصلنا إلى الآخر؛ وصفحة قيد الجلب لا تُطلب مرتين.
    if (posts.isLoading || (posts.value?.length ?? 0) < limit) return;
    ref.read(feedLimitProvider.notifier).more();
  }

  Future<void> _refresh() async {
    ref
      ..invalidate(postsProvider)
      ..invalidate(storiesProvider)
      ..invalidate(pinnedPostProvider);
    try {
      await ref.read(postsProvider.future);
    } catch (_) {
      // الخطأ يظهر في القائمة نفسها.
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final posts = ref.watch(postsProvider);
    final pinned = ref.watch(pinnedPostProvider).value;
    final blocked = ref.watch(meProvider.select((u) => u?.blockedIds)) ?? [];
    final list = [
      for (final p in posts.value ?? const <Post>[])
        if (p.id != pinned?.id && !blocked.contains(p.authorId)) p,
    ];
    final empty = posts.hasValue && list.isEmpty && pinned == null;
    return Column(
      children: [
        _bar(t, s),
        Expanded(
          child: RefreshIndicator(
            color: t.onPrimary,
            backgroundColor: t.primary,
            onRefresh: _refresh,
            child: CustomScrollView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: ColoredBox(
                    color: t.surface,
                    child: Column(
                      children: [const _StoryStrip(), _composer(t, s)],
                    ),
                  ),
                ),
                if (pinned != null)
                  SliverToBoxAdapter(
                    child: PostSlab(
                      key: ValueKey('pinned-${pinned.id}'),
                      post: pinned,
                      pinned: true,
                    ),
                  ),
                if (!posts.hasValue && posts.hasError)
                  SliverToBoxAdapter(
                    child: CaveNotice(
                      error: true,
                      icon: LucideIcons.cloudOff,
                      title: s.feedErrorTitle,
                      body: caveErrorText(s, posts.error!),
                      action: s.retry,
                      actionIcon: LucideIcons.refreshCw,
                      onAction: () => ref.invalidate(postsProvider),
                    ),
                  )
                else if (!posts.hasValue)
                  SliverToBoxAdapter(
                    child: CaveSkeleton(
                      label: s.loading,
                      child: const Column(
                        children: [PostBones(), PostBones(image: true)],
                      ),
                    ),
                  )
                else if (empty)
                  SliverToBoxAdapter(
                    child: CaveNotice(
                      icon: LucideIcons.image,
                      title: s.feedEmptyTitle,
                      body: s.feedEmptyBody,
                      action: s.feedEmptyAction,
                      actionIcon: LucideIcons.plus,
                      onAction: () => context.push(Routes.compose),
                    ),
                  )
                else
                  SliverList.builder(
                    itemCount: list.length,
                    itemBuilder: (_, i) =>
                        PostSlab(key: ValueKey(list[i].id), post: list[i]),
                  ),
                if (posts.hasValue && posts.isLoading)
                  SliverToBoxAdapter(
                    child: CaveSkeleton(
                      label: s.loading,
                      child: const PostBones(),
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _bar(CaveTokens t, CaveStrings s) => Container(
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
          onTap: () => context.push(Routes.compose),
        ),
        LabeledIcon(
          icon: LucideIcons.phone,
          label: s.calls,
          onTap: () => context.push(Routes.calls),
        ),
        LabeledIcon(
          icon: LucideIcons.bell,
          label: s.notifications,
          badge: (ref.watch(shownNotificationsProvider).value ?? const [])
              .where((n) => !n.read)
              .length,
          onTap: () => context.push(Routes.notifications),
        ),
      ],
    ),
  );

  Widget _composer(CaveTokens t, CaveStrings s) {
    final me = ref.watch(meProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 10),
      child: Row(
        children: [
          MemberAvatar(id: me?.id ?? '', name: me?.name ?? '', size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: CavePressable(
              onTap: () => context.push(Routes.compose),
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
          LabeledIcon(
            icon: LucideIcons.image,
            label: s.addPhoto,
            onTap: () => context.push('${Routes.compose}?images=1'),
          ),
        ],
      ),
    );
  }
}

/// شريط القصص مستقل: تعذّره لا يمس المنشورات.
class _StoryStrip extends ConsumerWidget {
  const _StoryStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = CaveStrings.of(context);
    final stories = ref.watch(storiesProvider);
    final myId = ref.watch(myIdProvider);
    if (stories.isLoading && !stories.hasValue) {
      return CaveSkeleton(
        label: s.loading,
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
    final groups = ref.watch(storyGroupsProvider);
    return SizedBox(
      height: 104 + MediaQuery.textScalerOf(context).scale(22),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
        children: [
          AddStoryNiche(onTap: () => context.push(Routes.storyNew)),
          for (final g in groups) ...[
            const SizedBox(width: 10),
            StoryNiche(
              group: g,
              mine: g.authorId == myId,
              onTap: () => context.push(Routes.story(g.authorId)),
            ),
          ],
        ],
      ),
    );
  }
}

class PostBones extends StatelessWidget {
  const PostBones({super.key, this.image = false});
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
