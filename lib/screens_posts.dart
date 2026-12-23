import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'models.dart';
import 'pickers.dart';
import 'theme.dart';
import 'ui.dart';

IconData _audienceIcon(PostAudience a) => switch (a) {
  PostAudience.all => LucideIcons.users,
  PostAudience.close => LucideIcons.star,
  PostAudience.custom => LucideIcons.userCheck,
  PostAudience.me => LucideIcons.lock,
};

class PostCard extends StatelessWidget {
  const PostCard({
    super.key,
    required this.backend,
    required this.me,
    required this.post,
    this.pinned = false,
  });
  final CaveBackend backend;
  final CaveUser me;
  final Post post;
  final bool pinned;

  Future<void> _try(
    BuildContext context,
    Future<void> Function() action, {
    String? done,
  }) async {
    try {
      await action();
      if (done != null && context.mounted) showCaveOk(context, done);
    } catch (e) {
      if (context.mounted) showCaveError(context, e);
    }
  }

  Future<void> _menu(BuildContext context, String action) async {
    switch (action) {
      case 'edit':
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) =>
                ComposerScreen(backend: backend, me: me, editing: post),
          ),
        );
      case 'delete':
        final ok = await confirmCave(
          context,
          'حذف المنشور؟',
          body: 'تُحذف معه صوره وتعليقاته نهائيًا.',
          action: 'احذف',
          danger: true,
        );
        if (ok && context.mounted) {
          await _try(context, () => backend.deletePost(post));
        }
      case 'pin':
        await _try(
          context,
          () => backend.pinPost(pinned ? null : post.id),
          done: pinned ? 'أُلغي التثبيت' : 'ثُبّت أعلى الرئيسية',
        );
      case 'share':
        await _share(context);
      case 'report':
        await showReportSheet(
          context,
          backend,
          kind: 'post',
          targetId: post.id,
          targetPath:
              '${post.isRestricted ? 'privatePosts' : 'posts'}/${post.id}',
          authorId: post.authorId,
          authorName: post.authorName,
          excerpt: post.text,
        );
    }
  }

  Future<void> _share(BuildContext context) async {
    final target = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => _ConversationPicker(backend: backend, me: me),
    );
    if (target == null || !context.mounted) return;
    await _try(
      context,
      () async => backend.sharePost(
        post,
        target.startsWith('user:')
            ? await backend.openConversation(target.substring(5))
            : target,
      ),
      done: 'شورك المنشور',
    );
  }

  void _comments(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => CommentsScreen(backend: backend, me: me, post: post),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final mine = post.authorId == me.id;
    final myReaction = post.reactionOf(me.id);
    final emojis = {for (final id in post.likes) post.reactionOf(id)!}
        .take(3)
        .join();
    final menu = {
      if (mine) 'edit': 'تعديل',
      if (!post.isRestricted && !backend.isLocal) 'share': 'مشاركة في محادثة',
      if (me.isAdmin && !post.isRestricted && !backend.isLocal)
        'pin': pinned ? 'إلغاء التثبيت' : 'تثبيت أعلى الرئيسية',
      if (!mine && !backend.isLocal) 'report': 'إبلاغ',
      if (mine || me.isAdmin) 'delete': 'حذف',
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (pinned)
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Icon(LucideIcons.pin, size: 15, color: CaveColors.primary),
                    SizedBox(width: 6),
                    Text(
                      'منشور مثبّت',
                      style: TextStyle(
                        color: CaveColors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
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
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              '${timeAgo(post.createdAt)}'
                              '${post.editedAt > 0 ? ' • مُعدّل' : ''}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: CaveColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Tooltip(
                            message: 'يراه: ${post.audience.label}',
                            child: Icon(
                              _audienceIcon(post.audience),
                              size: 13,
                              color: CaveColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (menu.isNotEmpty)
                  PopupMenuButton<String>(
                    tooltip: 'خيارات المنشور',
                    icon: const Icon(LucideIcons.ellipsis, size: 20),
                    onSelected: (a) => _menu(context, a),
                    itemBuilder: (_) => [
                      for (final e in menu.entries)
                        PopupMenuItem(value: e.key, child: Text(e.value)),
                    ],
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
            if (post.albumSize > 0) ...[
              const SizedBox(height: 12),
              _Album(backend: backend, post: post),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                _ActionButton(
                  icon: LucideIcons.heart,
                  emoji: myReaction,
                  semantics: 'تفاعل، ضغطة طويلة لاختيار رمز آخر',
                  label: '${post.likes.length}',
                  active: myReaction != null,
                  activeColor: CaveColors.danger,
                  onTap: () => _try(context, () => backend.toggleLike(post)),
                  onLongPress: () async {
                    final e = await pickReaction(context);
                    if (e != null && context.mounted) {
                      await _try(
                        context,
                        () =>
                            backend.reactPost(post, e == myReaction ? null : e),
                      );
                    }
                  },
                ),
                if (emojis.isNotEmpty)
                  Text(emojis, style: const TextStyle(fontSize: 13)),
                const SizedBox(width: 8),
                _ActionButton(
                  icon: LucideIcons.messageCircle,
                  semantics: 'التعليقات',
                  label: '${post.commentCount}',
                  onTap: () => _comments(context),
                ),
                const Spacer(),
                _ActionButton(
                  icon: LucideIcons.bookmark,
                  label: post.savedBy.contains(me.id) ? 'محفوظ' : 'حفظ',
                  active: post.savedBy.contains(me.id),
                  activeColor: CaveColors.accent,
                  onTap: () =>
                      _try(context, () => backend.toggleSavePost(post)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// صورة واحدة كما هي، أو ألبوم يُتصفح وتُحمّل كل صورة عند الوصول إليها.
class _Album extends StatefulWidget {
  const _Album({required this.backend, required this.post});
  final CaveBackend backend;
  final Post post;
  @override
  State<_Album> createState() => _AlbumState();
}

class _AlbumState extends State<_Album> {
  int _page = 0;

  void _open(String? b64) {
    final bytes = b64Bytes(b64);
    if (bytes == null) return;
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
          ),
          body: Center(
            child: InteractiveViewer(maxScale: 5, child: Image.memory(bytes)),
          ),
        ),
      ),
    );
  }

  Widget _image(String? b64, {BoxFit fit = BoxFit.cover}) {
    final bytes = b64Bytes(b64);
    return GestureDetector(
      onTap: () => _open(b64),
      child: bytes == null
          ? const Center(child: Icon(LucideIcons.imageOff))
          : Image.memory(bytes, width: double.infinity, fit: fit),
    );
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final count = post.albumSize;
    if (count == 1) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: _image(post.imageB64),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: 1,
        child: Stack(
          children: [
            PageView.builder(
              itemCount: count,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (context, i) => i == 0
                  ? _image(post.imageB64)
                  : FutureBuilder<String?>(
                      future: widget.backend.postImage(post, i),
                      builder: (context, snap) => snap.hasError
                          ? const Center(child: Text('تعذّر تحميل الصورة'))
                          : snap.connectionState != ConnectionState.done
                          ? const Center(child: CircularProgressIndicator())
                          : _image(snap.data),
                    ),
            ),
            PositionedDirectional(
              top: 10,
              end: 10,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  child: Text(
                    '${_page + 1}/$count',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// محادثاتي أولًا ثم الأصدقاء. تعيد معرّف محادثة أو «user:معرّف».
class _ConversationPicker extends StatelessWidget {
  const _ConversationPicker({required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: StreamBuilder<List<CaveUser>>(
      stream: backend.users(),
      builder: (context, userSnap) => StreamBuilder<List<Conversation>>(
        stream: backend.conversations(),
        builder: (context, convSnap) {
          final groups = (convSnap.data ?? []).where((c) => c.isGroup);
          final users = (userSnap.data ?? []).where((u) => u.id != me.id);
          return ListView(
            children: [
              const ListTile(
                title: Text(
                  'مشاركة مع',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              for (final g in groups)
                ListTile(
                  leading: CaveAvatar(name: g.title, avatarB64: g.avatarB64),
                  title: Text(g.title),
                  onTap: () => Navigator.pop(context, g.id),
                ),
              for (final u in users)
                ListTile(
                  leading: CaveAvatar(name: u.name, avatarB64: u.avatarB64),
                  title: Text(u.name),
                  onTap: () => Navigator.pop(context, 'user:${u.id}'),
                ),
            ],
          );
        },
      ),
    ),
  );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.onLongPress,
    this.emoji,
    this.semantics,
    this.active = false,
    this.activeColor = CaveColors.primary,
  });
  final IconData icon;
  final String label;
  final String? emoji, semantics;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool active;
  final Color activeColor;
  @override
  Widget build(BuildContext context) {
    final color = active
        ? activeColor
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Semantics(
      button: true,
      label: semantics,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: active ? 1.18 : 1,
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutBack,
                  child: emoji == null
                      ? Icon(icon, size: 21, color: color)
                      : Text(emoji!, style: const TextStyle(fontSize: 18)),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(fontWeight: FontWeight.w700, color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// منشور واحد: من مشاركة في محادثة أو من المحفوظات.
class PostScreen extends StatelessWidget {
  const PostScreen({
    super.key,
    required this.backend,
    required this.me,
    required this.postId,
    this.restricted = false,
  });
  final CaveBackend backend;
  final CaveUser me;
  final String postId;
  final bool restricted;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('منشور')),
    body: StreamBuilder<Post?>(
      stream: backend.post(postId, restricted: restricted),
      builder: (context, snap) {
        if (snap.hasError) {
          return const CaveErrorState(message: 'لا يمكنك رؤية هذا المنشور');
        }
        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
          return const CaveLoading(label: 'جارٍ تحميل المنشور…');
        }
        final post = snap.data;
        if (post == null) {
          return const EmptyState(
            icon: LucideIcons.fileX,
            title: 'حُذف هذا المنشور',
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [PostCard(backend: backend, me: me, post: post)],
        );
      },
    ),
  );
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

/// كل تعليق تتبعه ردوده؛ رد حُذف أصله يظهر كتعليق مستقل.
List<(CaveComment, bool)> threadComments(List<CaveComment> all) {
  final ids = {for (final c in all) c.id};
  final replies = <String, List<CaveComment>>{};
  final roots = <CaveComment>[];
  for (final c in all) {
    final parent = c.parentId;
    parent != null && ids.contains(parent)
        ? (replies[parent] ??= []).add(c)
        : roots.add(c);
  }
  return [
    for (final root in roots) ...[
      (root, false),
      for (final r in replies[root.id] ?? const <CaveComment>[]) (r, true),
    ],
  ];
}

class _CommentsScreenState extends State<CommentsScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  bool _busy = false;
  CaveComment? _replyTo;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _busy) return;
    setState(() => _busy = true);
    final target = _replyTo;
    try {
      await widget.backend.addComment(
        widget.post,
        text,
        // مستوى واحد من الردود: الرد على رد ينضم إلى التعليق الأصلي.
        parentId: target?.parentId ?? target?.id,
        replyToUserId: target?.authorId,
      );
      _controller.clear();
      _replyTo = null;
    } catch (e) {
      if (mounted) showCaveError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(CaveComment c) async {
    if (!await confirmCave(
      context,
      'حذف التعليق؟',
      action: 'احذف',
      danger: true,
    )) {
      return;
    }
    try {
      await widget.backend.deleteComment(widget.post, c);
    } catch (e) {
      if (mounted) showCaveError(context, e);
    }
  }

  Widget _comment(CaveComment c, bool isReply) {
    final post = widget.post;
    final canDelete =
        c.authorId == widget.me.id ||
        post.authorId == widget.me.id ||
        widget.me.isAdmin;
    Widget action(String label, VoidCallback onTap) => InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: CaveColors.muted,
          ),
        ),
      ),
    );
    return Padding(
      padding: EdgeInsetsDirectional.only(bottom: 6, start: isReply ? 40 : 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CaveAvatar(
            name: c.authorName,
            avatarB64: c.authorAvatarB64,
            radius: isReply ? 14 : 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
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
                Row(
                  children: [
                    action('رد', () {
                      setState(() => _replyTo = c);
                      _focus.requestFocus();
                    }),
                    if (canDelete) action('حذف', () => _delete(c)),
                    if (c.authorId != widget.me.id && !widget.backend.isLocal)
                      action(
                        'إبلاغ',
                        () => showReportSheet(
                          context,
                          widget.backend,
                          kind: 'comment',
                          targetId: c.id,
                          targetPath:
                              '${post.isRestricted ? 'privatePosts' : 'posts'}'
                              '/${post.id}/comments/${c.id}',
                          authorId: c.authorId,
                          authorName: c.authorName,
                          excerpt: c.text,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التعليقات')),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<CaveComment>>(
              stream: widget.backend.comments(
                widget.post.id,
                restricted: widget.post.isRestricted,
              ),
              builder: (context, snap) {
                if (snap.hasError) {
                  return const CaveErrorState(message: 'تعذّر تحميل التعليقات');
                }
                if (!snap.hasData) {
                  return const CaveLoading(label: 'جارٍ تحميل التعليقات…');
                }
                final comments = threadComments([
                  for (final c in snap.data!)
                    if (!widget.me.blockedIds.contains(c.authorId)) c,
                ]);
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
                  itemBuilder: (context, i) =>
                      _comment(comments[i].$1, comments[i].$2),
                );
              },
            ),
          ),
          if (_replyTo != null)
            ListTile(
              dense: true,
              leading: const Icon(LucideIcons.reply, size: 18),
              title: Text('رد على ${_replyTo!.authorName}'),
              trailing: IconButton(
                tooltip: 'إلغاء الرد',
                icon: const Icon(LucideIcons.x, size: 18),
                onPressed: () => setState(() => _replyTo = null),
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
                      focusNode: _focus,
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
                    child: const Icon(
                      LucideIcons.send,
                      size: 20,
                      semanticLabel: 'إرسال التعليق',
                    ),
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

/// من ذُكر بـ«@الاسم». الأطول أولًا: «@علي حسن» لا يشير إلى «علي» أيضًا.
List<String> mentionedIds(String text, Iterable<CaveUser> users) {
  final byLength = [...users]
    ..sort((a, b) => b.name.length.compareTo(a.name.length));
  var rest = text;
  final ids = <String>[];
  for (final u in byLength) {
    if (u.name.isEmpty || !rest.contains('@${u.name}')) continue;
    ids.add(u.id);
    rest = rest.replaceAll('@${u.name}', '');
  }
  return ids.take(50).toList();
}

/// إنشاء منشور (نص، حتى 6 صور، جمهور، إشارات) أو تعديل نص منشور.
class ComposerScreen extends StatefulWidget {
  const ComposerScreen({
    super.key,
    required this.backend,
    required this.me,
    this.editing,
  });
  final CaveBackend backend;
  final CaveUser me;
  final Post? editing;
  @override
  State<ComposerScreen> createState() => _ComposerScreenState();
}

class _ComposerScreenState extends State<ComposerScreen> {
  static const _maxImages = 6;
  late final _controller = TextEditingController(text: widget.editing?.text);

  /// ثابت لهذه المسودة، فلا يُنشر المنشور العام مرتين.
  late final String _postId = widget.backend.newContentId();
  final _images = <String>[];
  PostAudience _audience = PostAudience.all;
  List<CaveUser> _custom = const [];
  bool _busy = false;
  bool get _editing => widget.editing != null;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pick(bool camera) async {
    try {
      final room = _maxImages - _images.length;
      if (room <= 0) throw 'ست صور كحد أقصى';
      // الوضع المحلي يحفظ صورة واحدة فقط.
      final picked = camera || widget.backend.isLocal
          ? [?await pickImageB64(camera: camera)]
          : await pickImagesB64(room);
      if (!mounted || picked.isEmpty) return;
      setState(() {
        if (widget.backend.isLocal) _images.clear();
        _images.addAll(picked);
      });
    } catch (e) {
      if (mounted) showCaveError(context, e);
    }
  }

  Future<void> _chooseAudience() async {
    final chosen = await showModalBottomSheet<PostAudience>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final a in PostAudience.values)
              ListTile(
                leading: Icon(_audienceIcon(a)),
                title: Text(a.label),
                trailing: a == _audience
                    ? const Icon(LucideIcons.check, color: CaveColors.confirm)
                    : null,
                onTap: () => Navigator.pop(context, a),
              ),
          ],
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    if (chosen == PostAudience.custom) {
      final picked = await pickMembers(
        context,
        widget.backend,
        title: 'من يرى المنشور؟',
        selected: {for (final u in _custom) u.id},
      );
      if (picked == null || picked.isEmpty || !mounted) return;
      _custom = picked;
    }
    if (chosen == PostAudience.close &&
        (widget.backend.currentUser?.closeIds ?? const []).isEmpty) {
      await editPrivateList(
        context,
        widget.backend,
        list: 'closeIds',
        title: 'أصدقائي المقربون',
        current: const [],
      );
      if (!mounted ||
          (widget.backend.currentUser?.closeIds ?? const []).isEmpty) {
        return;
      }
    }
    setState(() => _audience = chosen);
  }

  Future<void> _mention() async {
    final picked = await pickMembers(
      context,
      widget.backend,
      title: 'إشارة إلى صديق',
      single: true,
    );
    if (picked == null || picked.isEmpty) return;
    final text = _controller.text;
    final at = _controller.selection.isValid
        ? _controller.selection.end
        : text.length;
    final insert =
        '${at > 0 && !text.substring(0, at).endsWith(' ') ? ' ' : ''}'
        '@${picked.first.name} ';
    _controller.value = TextEditingValue(
      text: text.replaceRange(at, at, insert),
      selection: TextSelection.collapsed(offset: at + insert.length),
    );
  }

  Future<void> _publish() async {
    if (_busy) return;
    final text = _controller.text;
    if (text.trim().isEmpty &&
        _images.isEmpty &&
        (widget.editing?.albumSize ?? 0) == 0) {
      showCaveError(context, 'اكتب شيئًا أو أضف صورة');
      return;
    }
    setState(() => _busy = true);
    try {
      final mentions = !text.contains('@')
          ? const <String>[]
          : mentionedIds(
              text,
              (await widget.backend.users().first).where(
                (u) => u.id != widget.me.id,
              ),
            );
      var sent = true;
      if (_editing) {
        await widget.backend.editPost(
          widget.editing!,
          text,
          mentions: mentions,
        );
      } else {
        sent = await widget.backend.createPost(
          text,
          imageB64: _images.firstOrNull,
          moreImages: _images.skip(1).toList(),
          audience: _audience,
          visibleTo: [for (final u in _custom) u.id],
          mentions: mentions,
          postId: _postId,
        );
      }
      if (mounted) {
        showCaveOk(
          context,
          _editing
              ? 'حُفظ التعديل'
              : sent
              ? 'نُشر في الكهف'
              : 'لا إنترنت: سيُنشر تلقائيًا عند عودة الاتصال',
        );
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
    final names = [for (final u in _custom) u.name].join('، ');
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'تعديل المنشور' : 'منشور جديد')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Row(
            children: [
              CaveAvatar(name: widget.me.name, avatarB64: widget.me.avatarB64),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.me.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              if (!_editing && !widget.backend.isLocal)
                ActionChip(
                  avatar: Icon(_audienceIcon(_audience), size: 16),
                  label: Text(_audience.label),
                  tooltip: 'من يرى المنشور؟',
                  onPressed: _busy ? null : _chooseAudience,
                ),
            ],
          ),
          if (_audience == PostAudience.custom)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'يراه: $names',
                style: const TextStyle(color: CaveColors.muted, fontSize: 13),
              ),
            ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            maxLines: 6,
            maxLength: 4000,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'ماذا يدور في الكهف اليوم؟',
              counterText: '',
            ),
          ),
          if (_images.isNotEmpty) ...[
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: _images.length == 1 ? 1 : 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: [
                for (final (i, image) in _images.indexed)
                  Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.memory(
                          b64Bytes(image)!,
                          fit: BoxFit.cover,
                        ),
                      ),
                      PositionedDirectional(
                        top: 4,
                        end: 4,
                        child: IconButton.filled(
                          tooltip: 'إزالة الصورة',
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black54,
                          ),
                          icon: const Icon(
                            LucideIcons.x,
                            size: 18,
                            color: Colors.white,
                          ),
                          onPressed: _busy
                              ? null
                              : () => setState(() => _images.removeAt(i)),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              if (!_editing) ...[
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _pick(false),
                  icon: const Icon(LucideIcons.image),
                  label: Text(
                    widget.backend.isLocal
                        ? 'صورة'
                        : 'صور ${_images.length}/$_maxImages',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _pick(true),
                  icon: const Icon(LucideIcons.camera),
                  label: const Text('كاميرا'),
                ),
              ],
              if (!widget.backend.isLocal)
                OutlinedButton.icon(
                  onPressed: _busy ? null : _mention,
                  icon: const Icon(LucideIcons.atSign),
                  label: const Text('إشارة'),
                ),
            ],
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: _busy ? null : _publish,
            icon: Icon(_editing ? LucideIcons.check : LucideIcons.send),
            label: Text(
              _busy
                  ? 'جارٍ النشر…'
                  : _editing
                  ? 'احفظ'
                  : 'انشر',
            ),
          ),
        ],
      ),
    );
  }
}
