import 'package:flutter/material.dart';

import 'backend.dart';
import 'models.dart';
import 'screens_extra.dart';
import 'screens_posts.dart';
import 'screens_stories.dart';
import 'ui.dart';

/// المكالمات والإشعارات في متناول اليد من كل تبويب.
class CaveHeaderActions extends StatelessWidget {
  const CaveHeaderActions({
    super.key,
    required this.backend,
    required this.me,
    this.compose = false,
  });
  final CaveBackend backend;
  final CaveUser me;
  final bool compose;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(end: 12, bottom: 2),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 9,
      children: [
        if (compose)
          Round3D(
            tooltip: 'منشور جديد',
            ico: Ico.edit,
            size: 42,
            onPressed: () =>
                go<void>(context, ComposerScreen(backend: backend, me: me)),
          ),
        Round3D(
          tooltip: 'المكالمات',
          ico: Ico.phone,
          size: 42,
          onPressed: () =>
              go<void>(context, CallsScreen(backend: backend, me: me)),
        ),
        StreamBuilder<List<CaveNotification>>(
          stream: backend.notifications(),
          builder: (context, snap) => Round3D(
            tooltip: 'الإشعارات',
            ico: Ico.bell,
            size: 42,
            badge: (snap.data ?? const []).where((n) => !n.read).length,
            onPressed: () =>
                go<void>(context, NotificationsScreen(backend: backend)),
          ),
        ),
      ],
    ),
  );
}

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;
  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  CaveBackend get backend => widget.backend;
  CaveUser get me => widget.me;
  static const _page = 20;
  int _limit = _page;

  bool _onScroll(ScrollNotification n, int loaded) {
    if (n.metrics.axis == Axis.vertical &&
        n.metrics.extentAfter < 600 &&
        loaded >= _limit) {
      setState(() => _limit += _page);
    }
    return false;
  }

  void _compose([ComposerStart start = ComposerStart.text]) => go<void>(
    context,
    ComposerScreen(backend: backend, me: me, start: start),
    up: true,
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: StreamBuilder<Post?>(
      stream: backend.pinnedPost(),
      builder: (context, pin) => StreamBuilder<List<Post>>(
        stream: backend.posts(limit: _limit),
        builder: (context, snap) => _feed(pin.data, snap),
      ),
    ),
  );

  Widget _feed(Post? pinned, AsyncSnapshot<List<Post>> snap) {
    if (me.blockedIds.contains(pinned?.authorId)) pinned = null;
    final posts = [
      ?pinned,
      for (final p in snap.data ?? const <Post>[])
        if (p.id != pinned?.id && !me.blockedIds.contains(p.authorId)) p,
    ];
    return NotificationListener<ScrollNotification>(
      onNotification: (n) => _onScroll(n, snap.data?.length ?? 0),
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            snap: true,
            toolbarHeight: 64,
            title: Text(
              'الكهف منيب',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                color: context.c.primary,
              ),
            ),
            actions: [
              CaveHeaderActions(backend: backend, me: me, compose: true),
            ],
          ),
          SliverToBoxAdapter(
            child: Band(
              gap: 0,
              child: StoriesBar(backend: backend, me: me),
            ),
          ),
          SliverToBoxAdapter(
            child: _ComposePrompt(me: me, onTap: _compose),
          ),
          if (snap.hasError)
            SliverToBoxAdapter(child: CaveErrorState(message: '${snap.error}'))
          else if (!snap.hasData && posts.isEmpty)
            const SliverToBoxAdapter(
              child: Band(child: CaveLoading(label: 'جارٍ تحميل المنشورات…')),
            )
          else if (posts.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(
                ico: Ico.camera,
                title: 'لا منشورات بعد',
                subtitle: 'كن أول من يشارك صورة أو خبرًا مع الأصدقاء',
                action: 'أول منشور',
                onAction: _compose,
              ),
            ),
          SliverList.builder(
            itemCount: posts.length,
            findChildIndexCallback: (key) {
              final i = posts.indexWhere((p) => ValueKey(p.id) == key);
              return i < 0 ? null : i;
            },
            itemBuilder: (context, i) => PostCard(
              key: ValueKey(posts[i].id),
              backend: backend,
              me: me,
              post: posts[i],
              pinned: posts[i].id == pinned?.id,
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }
}

/// «بمَ تفكر؟» مع اختصارين للصور والكاميرا.
class _ComposePrompt extends StatelessWidget {
  const _ComposePrompt({required this.me, required this.onTap});
  final CaveUser me;
  final void Function([ComposerStart start]) onTap;
  @override
  Widget build(BuildContext context) => Band(
    child: Column(
      children: [
        const Divider(),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 12),
          child: Row(
            children: [
              CaveAvatar(name: me.name, avatarB64: me.avatarB64, radius: 21),
              const SizedBox(width: 10),
              Expanded(
                child: Material(
                  color: context.soft,
                  borderRadius: BorderRadius.circular(24),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => onTap(),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 46),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        'بمَ تفكر؟',
                        style: TextStyle(color: context.muted, fontSize: 16),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Round3D(
                tooltip: 'نشر صورة',
                ico: Ico.picture,
                size: 42,
                onPressed: () => onTap(ComposerStart.gallery),
              ),
              const SizedBox(width: 8),
              Round3D(
                tooltip: 'التقاط صورة ونشرها',
                ico: Ico.camera,
                size: 42,
                onPressed: () => onTap(ComposerStart.camera),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class StoriesBar extends StatelessWidget {
  const StoriesBar({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Story>>(
    stream: backend.stories(),
    builder: (context, snap) {
      final groups = groupStories(snap.data ?? const [], me);
      return SizedBox(
        height: 86 + MediaQuery.textScalerOf(context).scale(22),
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
          children: [
            _StoryBubble(
              name: 'قصتك',
              avatar: CaveAvatar(
                name: me.name,
                avatarB64: me.avatarB64,
                radius: 32,
              ),
              add: true,
              onTap: () => openStoryComposer(context, backend),
            ),
            for (final (i, group) in groups.indexed)
              Appear(
                key: ValueKey(group.first.authorId),
                order: i,
                scale: .7,
                dy: 0,
                curve: Curves.easeOutBack,
                child: _StoryBubble(
                  name: group.first.authorId == me.id
                      ? 'قصصي'
                      : group.last.authorName,
                  count: group.length,
                  avatar: CaveAvatar(
                    name: group.last.authorName,
                    avatarB64: group.last.authorAvatarB64,
                    radius: 32,
                  ),
                  onTap: () => openStories(context, backend, me, group),
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _StoryBubble extends StatelessWidget {
  const _StoryBubble({
    required this.name,
    required this.avatar,
    required this.onTap,
    this.add = false,
    this.count = 1,
  });
  final String name;
  final Widget avatar;
  final bool add;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: SizedBox(
      width: 86,
      child: Column(
        children: [
          Stack(
            children: [
              if (add)
                Padding(padding: const EdgeInsets.all(6), child: avatar)
              else
                StoryRing(count: count, child: avatar),
              if (add)
                PositionedDirectional(
                  end: 2,
                  bottom: 4,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: context.c.surface, width: 2.5),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF4C9BFF), CaveColors.primary],
                      ),
                    ),
                    child: const Icon(Icons.add, size: 18, color: Colors.white),
                  ),
                ),
            ],
          ),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    ),
  );
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, required this.backend});
  final CaveBackend backend;

  static Ico _ico(String kind) => switch (kind) {
    'like' => Ico.heart,
    'comment' || 'reply' || 'message' => Ico.chat,
    'mention' => Ico.megaphone,
    'story' => Ico.stories,
    'group' => Ico.users,
    'call' => Ico.phone,
    _ => Ico.bell,
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.c.surface,
    appBar: AppBar(
      title: const Text('الإشعارات'),
      actions: [
        TextButton(
          onPressed: () => attempt(context, backend.markNotificationsRead),
          child: const Text('قراءة الكل'),
        ),
      ],
    ),
    body: StreamBuilder<List<CaveNotification>>(
      stream: backend.notifications(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const CaveErrorState(message: 'تعذّر تحميل الإشعارات');
        }
        if (!snap.hasData) return const CaveLoading(rows: 7);
        final items = snap.data!;
        if (items.isEmpty) {
          return const EmptyState(
            ico: Ico.bell,
            title: 'لا إشعارات بعد',
            subtitle: 'تفاعلات أصدقائك وتعليقاتهم تظهر هنا',
          );
        }
        return ListView.builder(
          itemCount: items.length,
          itemBuilder: (context, i) {
            final n = items[i];
            return Appear(
              key: ValueKey(n.id),
              order: i,
              child: ListTile(
                tileColor: n.read
                    ? null
                    : context.c.primaryContainer.withValues(alpha: .55),
                leading: SizedBox(
                  width: 54,
                  child: Stack(
                    children: [
                      CaveAvatar(name: n.fromName, radius: 24),
                      PositionedDirectional(
                        end: 0,
                        bottom: 0,
                        child: Icon3D(_ico(n.kind), size: 25),
                      ),
                    ],
                  ),
                ),
                title: Text.rich(
                  TextSpan(
                    text: '${n.fromName} ',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                    children: [
                      TextSpan(
                        text: n.text,
                        style: const TextStyle(fontWeight: FontWeight.w400),
                      ),
                    ],
                  ),
                ),
                subtitle: Text(timeAgo(n.createdAt)),
                trailing: n.read
                    ? null
                    : Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: context.c.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
              ),
            );
          },
        );
      },
    ),
  );
}
