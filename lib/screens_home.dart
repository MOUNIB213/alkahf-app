import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'models.dart';
import 'theme.dart';
import 'screens_extra.dart';
import 'screens_posts.dart';
import 'screens_stories.dart';
import 'ui.dart';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/branding/logo.png',
                width: 36,
                height: 36,
              ),
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Text('الكهف منيب', overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'منشور جديد',
            icon: const Icon(LucideIcons.squarePlus),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ComposerScreen(backend: backend, me: me),
              ),
            ),
          ),
          IconButton(
            tooltip: 'المكالمات',
            icon: const Icon(LucideIcons.phoneCall),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CallsScreen(backend: backend, me: me),
              ),
            ),
          ),
          StreamBuilder<List<CaveNotification>>(
            stream: backend.notifications(),
            builder: (context, snap) {
              final unread = (snap.data ?? []).where((n) => !n.read).length;
              return IconButton(
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text('$unread'),
                  child: const Icon(LucideIcons.bell),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => NotificationsScreen(backend: backend),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<Post?>(
        stream: backend.pinnedPost(),
        builder: (context, pinSnap) => _feed(pinSnap.data),
      ),
    );
  }

  Widget _feed(Post? pinned) => StreamBuilder<List<Post>>(
    stream: backend.posts(limit: _limit),
    builder: (context, snap) {
      if (me.blockedIds.contains(pinned?.authorId)) pinned = null;
      final posts = [
        ?pinned,
        for (final p in snap.data ?? const <Post>[])
          if (p.id != pinned?.id && !me.blockedIds.contains(p.authorId)) p,
      ];
      final header = <Widget>[
        StoriesBar(backend: backend, me: me),
        const SizedBox(height: 14),
        InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ComposerScreen(backend: backend, me: me),
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: CaveColors.line),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: CaveColors.primary,
                  child: Text(
                    me.name.isEmpty ? '؟' : me.name[0],
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'شارك لحظة مع أصدقائك…',
                    style: TextStyle(
                      color: Theme.of(context).hintColor,
                      fontSize: 15,
                    ),
                  ),
                ),
                const Icon(LucideIcons.imagePlus, color: CaveColors.primary),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (snap.hasError)
          CaveErrorState(message: '${snap.error}')
        else if (snap.connectionState == ConnectionState.waiting &&
            posts.isEmpty)
          const Padding(
            padding: EdgeInsets.all(40),
            child: CaveLoading(label: 'جارٍ تحميل المنشورات…'),
          )
        else if (posts.isEmpty)
          const EmptyState(
            icon: LucideIcons.flame,
            title: 'الكهف هادئ بعد',
            subtitle: 'شارك أول لحظة من صندوق النشر بالأعلى',
          ),
      ];
      // builder: تُبنى البطاقات الظاهرة فقط بدل كل المنشورات وصورها.
      return NotificationListener<ScrollNotification>(
        onNotification: (n) => _onScroll(n, snap.data?.length ?? 0),
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
          itemCount: header.length + posts.length,
          itemBuilder: (context, i) {
            if (i < header.length) return header[i];
            final post = posts[i - header.length];
            return Padding(
              key: ValueKey(post.id),
              padding: const EdgeInsets.only(bottom: 14),
              child: PostCard(
                backend: backend,
                me: me,
                post: post,
                pinned: post.id == pinned?.id,
              ),
            );
          },
        ),
      );
    },
  );
}

class StoriesBar extends StatelessWidget {
  const StoriesBar({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Story>>(
      stream: backend.stories(),
      builder: (context, snap) {
        final groups = groupStories(snap.data ?? const [], me);
        return SizedBox(
          height: 96,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _StoryBubble(
                name: 'قصتك',
                avatarB64: me.avatarB64,
                isAdd: true,
                onTap: () => openStoryComposer(context, backend),
              ),
              for (final group in groups)
                _StoryBubble(
                  name: group.first.authorId == me.id
                      ? 'قصصي'
                      : group.last.authorName,
                  avatarB64: group.last.authorAvatarB64,
                  onTap: () => openStories(context, backend, me, group),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _StoryBubble extends StatelessWidget {
  const _StoryBubble({
    required this.name,
    this.avatarB64,
    this.isAdd = false,
    required this.onTap,
  });
  final String name;
  final String? avatarB64;
  final bool isAdd;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(40),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: isAdd
                    ? null
                    : const LinearGradient(
                        colors: [CaveColors.mint, CaveColors.primary],
                      ),
                border: isAdd
                    ? Border.all(color: CaveColors.line, width: 2)
                    : null,
              ),
              child: Stack(
                children: [
                  CaveAvatar(name: name, avatarB64: avatarB64, radius: 30),
                  if (isAdd)
                    const PositionedDirectional(
                      end: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 11,
                        backgroundColor: CaveColors.primary,
                        child: Icon(
                          LucideIcons.plus,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 5),
            SizedBox(
              width: 68,
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, required this.backend});
  final CaveBackend backend;

  IconData _icon(String kind) => switch (kind) {
    'like' => LucideIcons.heart,
    'comment' => LucideIcons.messageCircle,
    'reply' => LucideIcons.reply,
    'mention' => LucideIcons.atSign,
    'story' => LucideIcons.circlePlay,
    'group' => LucideIcons.users,
    'message' => LucideIcons.messagesSquare,
    'call' => LucideIcons.phoneIncoming,
    _ => LucideIcons.bell,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإشعارات'),
        actions: [
          TextButton(
            onPressed: () => backend.markNotificationsRead(),
            child: const Text('تعليم الكل كمقروء'),
          ),
        ],
      ),
      body: StreamBuilder<List<CaveNotification>>(
        stream: backend.notifications(),
        builder: (context, snap) {
          final items = snap.data ?? [];
          if (items.isEmpty) {
            return const EmptyState(
              icon: LucideIcons.bell,
              title: 'لا إشعارات بعد',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final n = items[i];
              return Card(
                color: n.read ? null : CaveColors.mintSoft,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: CaveColors.blueSoft,
                    child: Icon(_icon(n.kind), color: CaveColors.primary),
                  ),
                  title: Text('${n.fromName} ${n.text}'),
                  subtitle: Text(timeAgo(n.createdAt)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
