import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'models.dart';
import 'theme.dart';
import 'screens_extra.dart';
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
            const Text('الكهف منيب'),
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
      body: StreamBuilder<List<Post>>(
        stream: backend.posts(limit: _limit),
        builder: (context, snap) {
          final posts = (snap.data ?? [])
              .where((p) => !me.blockedIds.contains(p.authorId))
              .toList();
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
                    const Icon(
                      LucideIcons.imagePlus,
                      color: CaveColors.primary,
                    ),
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
                  child: PostCard(backend: backend, me: me, post: post),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class StoriesBar extends StatelessWidget {
  const StoriesBar({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;

  Future<void> _addStory(BuildContext context) async {
    try {
      final b64 = await pickImageB64();
      if (b64 == null || !context.mounted) return;
      final caption = await showDialog<String>(
        context: context,
        builder: (context) {
          final controller = TextEditingController();
          return AlertDialog(
            title: const Text('قصتك'),
            content: TextField(
              controller: controller,
              decoration: const InputDecoration(
                hintText: 'اكتب تعليقًا (اختياري)',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, controller.text),
                child: const Text('انشر القصة'),
              ),
            ],
          );
        },
      );
      if (caption == null) return;
      await backend.addStory(imageB64: b64, caption: caption);
      if (context.mounted) showCaveOk(context, 'نُشرت قصتك، تختفي بعد 24 ساعة');
    } catch (e) {
      if (context.mounted) showCaveError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Story>>(
      stream: backend.stories(),
      builder: (context, snap) {
        final stories = snap.data ?? [];
        // قصة واحدة ظاهرة لكل صديق (الأحدث).
        final byAuthor = <String, Story>{};
        for (final s in stories) {
          byAuthor.putIfAbsent(s.authorId, () => s);
        }
        final items = byAuthor.values.toList();
        return SizedBox(
          height: 96,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _StoryBubble(
                name: 'قصتك',
                avatarB64: me.avatarB64,
                isAdd: true,
                onTap: () => _addStory(context),
              ),
              for (final story in items)
                _StoryBubble(
                  name: story.authorName,
                  avatarB64: story.authorAvatarB64,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          StoryViewer(story: story, backend: backend, me: me),
                    ),
                  ),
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

class StoryViewer extends StatefulWidget {
  const StoryViewer({
    super.key,
    required this.story,
    required this.backend,
    required this.me,
  });
  final Story story;
  final CaveBackend backend;
  final CaveUser me;
  @override
  State<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewer> {
  Story get story => widget.story;
  CaveUser get me => widget.me;

  @override
  void initState() {
    super.initState();
    widget.backend.viewStory(story).catchError((Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final bytes = b64Bytes(story.imageB64);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (bytes != null)
            Image.memory(bytes, fit: BoxFit.contain)
          else
            const Center(
              child: Icon(LucideIcons.image, color: Colors.white54, size: 64),
            ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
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
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(LucideIcons.x, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (story.authorId == me.id)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: Text(
                      'شاهدها ${story.viewers.length}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                if (story.caption.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(22),
                    child: Text(
                      story.caption,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class PostCard extends StatelessWidget {
  const PostCard({required this.backend, required this.me, required this.post});
  final CaveBackend backend;
  final CaveUser me;
  final Post post;

  @override
  Widget build(BuildContext context) {
    final liked = post.likes.contains(me.id);
    final bytes = b64Bytes(post.imageB64);
    final canDelete = post.authorId == me.id || me.isAdmin;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CaveAvatar(
                  name: post.authorName,
                  avatarB64: post.authorAvatarB64,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.authorName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        timeAgo(post.createdAt),
                        style: const TextStyle(
                          color: CaveColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (canDelete)
                  IconButton(
                    tooltip: 'حذف المنشور',
                    icon: const Icon(
                      LucideIcons.trash2,
                      size: 19,
                      color: CaveColors.muted,
                    ),
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('حذف المنشور؟'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('إلغاء'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(context, true),
                              style: FilledButton.styleFrom(
                                backgroundColor: CaveColors.danger,
                              ),
                              child: const Text('احذف'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true) await backend.deletePost(post.id);
                    },
                  ),
              ],
            ),
            if (post.text.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                post.text,
                style: const TextStyle(fontSize: 16, height: 1.5),
              ),
            ],
            if (bytes != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.memory(
                  bytes,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                _ActionButton(
                  icon: LucideIcons.heart,
                  label: '${post.likes.length}',
                  active: liked,
                  activeColor: CaveColors.danger,
                  onTap: () => backend.toggleLike(post),
                ),
                const SizedBox(width: 8),
                _ActionButton(
                  icon: LucideIcons.messageCircle,
                  label: '${post.commentCount}',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          CommentsScreen(backend: backend, me: me, post: post),
                    ),
                  ),
                ),
                const Spacer(),
                _ActionButton(
                  icon: LucideIcons.bookmark,
                  label: post.savedBy.contains(me.id) ? 'محفوظ' : 'حفظ',
                  active: post.savedBy.contains(me.id),
                  activeColor: CaveColors.accent,
                  onTap: () => backend.toggleSavePost(post),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.activeColor = CaveColors.primary,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final Color activeColor;
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          children: [
            AnimatedScale(
              scale: active ? 1.18 : 1,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutBack,
              child: Icon(
                icon,
                size: 21,
                color: active
                    ? activeColor
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: active
                    ? activeColor
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CommentsScreen extends StatefulWidget {
  const CommentsScreen({
    super.key,
    required this.backend,
    required this.me,
    required this.post,
  });
  final CaveBackend backend;
  final CaveUser me;
  final Post post;
  @override
  State<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends State<CommentsScreen> {
  final _controller = TextEditingController();
  bool _busy = false;

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      await widget.backend.addComment(widget.post, text);
      _controller.clear();
    } catch (e) {
      if (mounted) showCaveError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التعليقات')),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<CaveComment>>(
              stream: widget.backend.comments(widget.post.id),
              builder: (context, snap) {
                final comments = snap.data ?? [];
                if (comments.isEmpty) {
                  return const EmptyState(
                    icon: LucideIcons.messageCircle,
                    title: 'لا تعليقات بعد',
                    subtitle: 'كن أول من يعلّق',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: comments.length,
                  itemBuilder: (context, i) {
                    final c = comments[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CaveAvatar(
                            name: c.authorName,
                            avatarB64: c.authorAvatarB64,
                            radius: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: CaveColors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: CaveColors.line),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${c.authorName} • ${timeAgo(c.createdAt)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(c.text),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: const InputDecoration(
                        hintText: 'اكتب تعليقًا…',
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _busy ? null : _send,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(54, 54),
                      shape: const CircleBorder(),
                    ),
                    child: const Icon(LucideIcons.send, size: 20),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// إنشاء منشور: نص و/أو صورة، زر نشر واحد.
class ComposerScreen extends StatefulWidget {
  const ComposerScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;
  @override
  State<ComposerScreen> createState() => _ComposerScreenState();
}

class _ComposerScreenState extends State<ComposerScreen> {
  final _controller = TextEditingController();
  String? _imageB64;
  bool _busy = false;

  Future<void> _pick(bool camera) async {
    try {
      final b64 = await pickImageB64(camera: camera);
      if (b64 != null) setState(() => _imageB64 = b64);
    } catch (e) {
      if (mounted) showCaveError(context, e);
    }
  }

  Future<void> _publish() async {
    if (_controller.text.trim().isEmpty && _imageB64 == null) {
      showCaveError(context, 'اكتب شيئًا أو أضف صورة');
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.backend.createPost(_controller.text, imageB64: _imageB64);
      if (mounted) {
        showCaveOk(context, 'نُشر في الكهف');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showCaveError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = b64Bytes(_imageB64);
    return Scaffold(
      appBar: AppBar(title: const Text('منشور جديد')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Row(
            children: [
              CaveAvatar(name: widget.me.name, avatarB64: widget.me.avatarB64),
              const SizedBox(width: 10),
              Text(
                widget.me.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            maxLines: 6,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'ماذا يدور في الكهف اليوم؟',
            ),
          ),
          if (bytes != null) ...[
            const SizedBox(height: 14),
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Image.memory(
                    bytes,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                PositionedDirectional(
                  top: 8,
                  end: 8,
                  child: CircleAvatar(
                    backgroundColor: Colors.black54,
                    child: IconButton(
                      icon: const Icon(LucideIcons.x, color: Colors.white),
                      onPressed: () => setState(() => _imageB64 = null),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () => _pick(false),
                icon: const Icon(LucideIcons.image),
                label: const Text('صورة'),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: () => _pick(true),
                icon: const Icon(LucideIcons.camera),
                label: const Text('كاميرا'),
              ),
            ],
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: _busy ? null : _publish,
            icon: const Icon(LucideIcons.send),
            label: Text(_busy ? 'جارٍ النشر…' : 'انشر'),
          ),
        ],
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
