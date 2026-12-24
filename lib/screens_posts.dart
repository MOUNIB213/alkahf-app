import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'models.dart';
import 'pickers.dart';
import 'ui.dart';

IconData _audienceIcon(PostAudience a) => switch (a) {
  PostAudience.all => LucideIcons.users,
  PostAudience.close => LucideIcons.star,
  PostAudience.custom => LucideIcons.userCheck,
  PostAudience.me => LucideIcons.lock,
};

Ico _audienceIco(PostAudience a) => switch (a) {
  PostAudience.all => Ico.users,
  PostAudience.close => Ico.star,
  PostAudience.custom => Ico.user,
  PostAudience.me => Ico.lock,
};

/// منشور يمتد من الحافة إلى الحافة: رأس، نص، صور، تفاعلات، وأزرار.
class PostCard extends StatefulWidget {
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
  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  CaveBackend get backend => widget.backend;
  CaveUser get me => widget.me;
  Post get post => widget.post;
  bool _expanded = false;
  int _burst = 0;

  Future<void> _menu() async {
    final mine = post.authorId == me.id;
    final online = !backend.isLocal;
    final action = await showActions(context, [
      if (mine) const SheetAction('edit', Ico.edit, 'تعديل'),
      if (!post.isRestricted && online)
        const SheetAction('share', Ico.mail, 'مشاركة في محادثة'),
      if (me.isAdmin && !post.isRestricted && online)
        SheetAction(
          'pin',
          Ico.pin,
          widget.pinned ? 'إلغاء التثبيت' : 'تثبيت أعلى الرئيسية',
        ),
      if (!mine && online) const SheetAction('report', Ico.flag, 'إبلاغ'),
      if (mine || me.isAdmin)
        const SheetAction('delete', Ico.trash, 'حذف', danger: true),
    ]);
    if (action == null || !mounted) return;
    switch (action) {
      case 'edit':
        await go<void>(
          context,
          ComposerScreen(backend: backend, me: me, editing: post),
          up: true,
        );
      case 'share':
        await _share();
      case 'pin':
        await attempt(
          context,
          () => backend.pinPost(widget.pinned ? null : post.id),
          done: widget.pinned ? 'أُلغي التثبيت' : 'ثُبّت أعلى الرئيسية',
        );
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
      case 'delete':
        final ok = await confirmCave(
          context,
          'حذف المنشور؟',
          body: 'تُحذف معه صوره وتعليقاته نهائيًا.',
          action: 'احذف',
          danger: true,
        );
        if (ok && mounted) {
          await attempt(context, () => backend.deletePost(post));
        }
    }
  }

  Future<void> _share() async {
    final target = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SharePicker(backend: backend, me: me),
    );
    if (target == null || !mounted) return;
    await attempt(
      context,
      () async => backend.sharePost(
        post,
        target.startsWith('user:')
            ? await backend.openConversation(target.substring(5))
            : target,
      ),
      done: 'أُرسل المنشور',
    );
  }

  void _like() => attempt(context, () => backend.toggleLike(post));

  /// لمستان على الصورة تضيفان إعجابًا ولا تزيلانه.
  void _doubleTap() {
    setState(() => _burst++);
    if (post.reactionOf(me.id) == null) _like();
  }

  Future<void> _pickReaction(BuildContext anchor) async {
    final e = await pickReaction(anchor);
    if (e == null || !mounted) return;
    await attempt(
      context,
      () => backend.reactPost(post, e == post.reactionOf(me.id) ? null : e),
    );
  }

  void _comments() => go<void>(
    context,
    CommentsScreen(backend: backend, me: me, post: post),
    up: true,
  );

  Widget _header() => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 4, 8),
    child: Row(
      children: [
        CaveAvatar(name: post.authorName, avatarB64: post.authorAvatarB64),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                post.authorName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16.5,
                  height: 1.3,
                ),
              ),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      '${timeAgo(post.createdAt)}'
                      '${post.editedAt > 0 ? ' • مُعدّل' : ''}',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: context.muted, fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Tooltip(
                    message: 'يراه: ${post.audience.label}',
                    child: Icon(
                      _audienceIcon(post.audience),
                      size: 14,
                      color: context.muted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'خيارات المنشور',
          icon: const Icon(LucideIcons.ellipsis),
          onPressed: _menu,
        ),
      ],
    ),
  );

  Widget _text() {
    final long = post.text.length > 420 && !_expanded;
    // نص قصير بلا صورة يُعرض كبيرًا.
    final big = post.albumSize == 0 && post.text.length <= 85;
    return InkWell(
      onTap: long ? () => setState(() => _expanded = true) : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              post.text,
              maxLines: long ? 6 : null,
              overflow: long ? TextOverflow.ellipsis : null,
              style: TextStyle(fontSize: big ? 23 : 16.5, height: 1.5),
            ),
            if (long)
              Text(
                'عرض المزيد',
                style: TextStyle(
                  color: context.c.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _summary() {
    final kinds = {for (final id in post.likes) post.reactionOf(id)!}.take(3);
    final style = TextStyle(color: context.muted, fontSize: 14);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        children: [
          if (kinds.isNotEmpty) ...[
            for (final e in kinds) ReactionIcon(e, size: 21),
            const SizedBox(width: 6),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              transitionBuilder: (child, a) => ClipRect(
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, .8),
                    end: Offset.zero,
                  ).animate(a),
                  child: FadeTransition(opacity: a, child: child),
                ),
              ),
              child: Text(
                '${post.likes.length}',
                key: ValueKey(post.likes.length),
                style: style,
              ),
            ),
          ],
          const Spacer(),
          if (post.commentCount > 0)
            InkWell(
              onTap: _comments,
              child: Text(switch (post.commentCount) {
                1 => 'تعليق واحد',
                2 => 'تعليقان',
                final n && <= 10 => '$n تعليقات',
                final n => '$n تعليقًا',
              }, style: style),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mine = post.reactionOf(me.id);
    final saved = post.savedBy.contains(me.id);
    return Band(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.pinned)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 16, top: 10),
              child: Row(
                children: [
                  const Icon3D(Ico.pin, size: 22),
                  const SizedBox(width: 6),
                  Text(
                    'منشور مثبّت',
                    style: TextStyle(
                      color: context.muted,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
            ),
          _header(),
          if (post.text.isNotEmpty) _text(),
          if (post.albumSize > 0)
            Stack(
              alignment: Alignment.center,
              children: [
                _Album(backend: backend, post: post, onDoubleTap: _doubleTap),
                Positioned.fill(child: ReactionBurst(trigger: _burst)),
              ],
            ),
          if (post.likes.isNotEmpty || post.commentCount > 0) _summary(),
          const SizedBox(height: 8),
          const Divider(indent: 14, endIndent: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Row(
              children: [
                Expanded(
                  child: Builder(
                    builder: (anchor) => _PostAction(
                      icon: mine == null
                          ? const Icon3D(Ico.heart, size: 25, dim: true)
                          : ReactionIcon(mine, size: 25),
                      label: 'تفاعل',
                      semantics: 'تفاعل، ضغطة طويلة لاختيار رمز آخر',
                      active: mine != null,
                      onTap: _like,
                      onLongPress: () => _pickReaction(anchor),
                    ),
                  ),
                ),
                Expanded(
                  child: _PostAction(
                    icon: const Icon3D(Ico.chat, size: 25),
                    label: 'تعليق',
                    semantics: 'التعليقات',
                    onTap: _comments,
                  ),
                ),
                if (!post.isRestricted && !backend.isLocal)
                  Expanded(
                    child: _PostAction(
                      icon: const Icon3D(Ico.mail, size: 25),
                      label: 'إرسال',
                      semantics: 'إرسال في محادثة',
                      onTap: _share,
                    ),
                  ),
                Expanded(
                  child: _PostAction(
                    icon: Icon3D(Ico.bookmark, size: 25, dim: !saved),
                    label: saved ? 'محفوظ' : 'حفظ',
                    active: saved,
                    onTap: () =>
                        attempt(context, () => backend.toggleSavePost(post)),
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

/// زر تحت المنشور: أيقونته تقفز عند التفعيل.
class _PostAction extends StatelessWidget {
  const _PostAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.onLongPress,
    this.semantics,
    this.active = false,
  });
  final Widget icon;
  final String label;
  final String? semantics;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool active;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    toggled: active ? true : null,
    label: semantics ?? label,
    onTap: onTap,
    onLongPress: onLongPress,
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TweenAnimationBuilder<double>(
              key: ValueKey(active),
              tween: Tween(begin: active ? .4 : 1, end: 1),
              duration: Duration(milliseconds: motionOff(context) ? 0 : 520),
              curve: Curves.elasticOut,
              builder: (_, s, child) => Transform.scale(scale: s, child: child),
              child: icon,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: active ? context.c.primary : context.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// صورة واحدة بنسبتها، أو ألبوم يُتصفح وتُحمّل كل صورة عند الوصول إليها.
class _Album extends StatefulWidget {
  const _Album({
    required this.backend,
    required this.post,
    required this.onDoubleTap,
  });
  final CaveBackend backend;
  final Post post;
  final VoidCallback onDoubleTap;
  @override
  State<_Album> createState() => _AlbumState();
}

class _AlbumState extends State<_Album> {
  int _page = 0;

  Widget _image(String? b64, int i) {
    final bytes = b64Bytes(b64);
    // الشاشة نفسها قد تعرض المنشور في أكثر من مكان، فالوسم خاص بهذه النسخة.
    final tag = (this, i);
    return Semantics(
      container: true,
      image: true,
      label: 'صورة من ${widget.post.authorName}',
      child: GestureDetector(
        onTap: () => openPhoto(context, b64, hero: tag),
        onDoubleTap: widget.onDoubleTap,
        child: bytes == null
            ? const Center(child: Icon3D(Ico.picture, size: 60, dim: true))
            : Hero(
                tag: tag,
                child: Image.memory(
                  bytes,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final count = post.albumSize;
    if (count == 1) {
      return ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .68,
        ),
        child: _image(post.imageB64, 0),
      );
    }
    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        children: [
          PageView.builder(
            itemCount: count,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) => ColoredBox(
              color: context.soft,
              child: i == 0
                  ? _image(post.imageB64, 0)
                  : FutureBuilder<String?>(
                      future: widget.backend.postImage(post, i),
                      builder: (context, snap) => snap.hasError
                          ? const Center(child: Text('تعذّر تحميل الصورة'))
                          : snap.connectionState != ConnectionState.done
                          ? const Center(child: CircularProgressIndicator())
                          : _image(snap.data, i),
                    ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 12,
            child: Semantics(
              label: 'صورة ${_page + 1} من $count',
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < count; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _page ? 20 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(
                          alpha: i == _page ? 1 : .6,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: const [
                          BoxShadow(color: Colors.black38, blurRadius: 4),
                        ],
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

/// المجموعات ثم الأصدقاء في شبكة وجوه. تعيد معرّف محادثة أو «user:معرّف».
class _SharePicker extends StatelessWidget {
  const _SharePicker({required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * .55,
      child: StreamBuilder<List<CaveUser>>(
        stream: backend.users(),
        builder: (context, userSnap) => StreamBuilder<List<Conversation>>(
          stream: backend.conversations(),
          builder: (context, convSnap) {
            final people = [
              for (final g in convSnap.data ?? const <Conversation>[])
                if (g.isGroup) (g.id, g.title, g.avatarB64, false),
              for (final u in userSnap.data ?? const <CaveUser>[])
                if (u.id != me.id)
                  ('user:${u.id}', u.name, u.avatarB64, u.isOnline),
            ];
            return Column(
              children: [
                const Text(
                  'أرسل إلى',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: people.isEmpty
                      ? const EmptyState(ico: Ico.users, title: 'لا أحد بعد')
                      : GridView.extent(
                          maxCrossAxisExtent: 104,
                          childAspectRatio: .8,
                          padding: const EdgeInsets.all(12),
                          children: [
                            for (final (id, name, avatar, online) in people)
                              InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () => Navigator.pop(context, id),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    CaveAvatar(
                                      name: name,
                                      avatarB64: avatar,
                                      radius: 30,
                                      online: online,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

/// منشور واحد: من مشاركة في محادثة أو من المحفوظات أو من شبكة الصور.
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
          return const EmptyState(ico: Ico.trash, title: 'حُذف هذا المنشور');
        }
        return ListView(
          children: [PostCard(backend: backend, me: me, post: post)],
        );
      },
    ),
  );
}

/// شبكة صور ثلاثية الأعمدة من منشورات محمّلة أصلًا.
class PhotoGrid extends StatelessWidget {
  const PhotoGrid({
    super.key,
    required this.backend,
    required this.me,
    required this.posts,
  });
  final CaveBackend backend;
  final CaveUser me;
  final List<Post> posts;
  @override
  Widget build(BuildContext context) => GridView.builder(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    padding: EdgeInsets.zero,
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
      mainAxisSpacing: 2,
      crossAxisSpacing: 2,
    ),
    itemCount: posts.length,
    itemBuilder: (context, i) {
      final p = posts[i];
      final bytes = b64Bytes(p.imageB64);
      return Semantics(
        button: true,
        label: 'صورة من ${p.authorName}',
        child: InkWell(
          onTap: () => go<void>(
            context,
            PostScreen(
              backend: backend,
              me: me,
              postId: p.id,
              restricted: p.isRestricted,
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (bytes == null)
                ColoredBox(color: context.soft)
              else
                Image.memory(bytes, fit: BoxFit.cover, cacheWidth: 360),
              if (p.albumSize > 1)
                const PositionedDirectional(
                  top: 7,
                  end: 7,
                  child: Icon(
                    LucideIcons.images,
                    size: 19,
                    color: Colors.white,
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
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
    final sent = await attempt(
      context,
      () => widget.backend.addComment(
        widget.post,
        text,
        // مستوى واحد من الردود: الرد على رد ينضم إلى التعليق الأصلي.
        parentId: target?.parentId ?? target?.id,
        replyToUserId: target?.authorId,
      ),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (sent) {
        _controller.clear();
        _replyTo = null;
      }
    });
  }

  Future<void> _delete(CaveComment c) async {
    final ok = await confirmCave(
      context,
      'حذف التعليق؟',
      action: 'احذف',
      danger: true,
    );
    if (ok && mounted) {
      await attempt(
        context,
        () => widget.backend.deleteComment(widget.post, c),
      );
    }
  }

  void _report(CaveComment c) => showReportSheet(
    context,
    widget.backend,
    kind: 'comment',
    targetId: c.id,
    targetPath:
        '${widget.post.isRestricted ? 'privatePosts' : 'posts'}'
        '/${widget.post.id}/comments/${c.id}',
    authorId: c.authorId,
    authorName: c.authorName,
    excerpt: c.text,
  );

  Widget _comment(CaveComment c, bool isReply) {
    final canDelete =
        c.authorId == widget.me.id ||
        widget.post.authorId == widget.me.id ||
        widget.me.isAdmin;
    Widget action(String label, VoidCallback onTap) => InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            height: 1.2,
            fontWeight: FontWeight.w800,
            color: context.muted,
          ),
        ),
      ),
    );
    return Padding(
      padding: EdgeInsetsDirectional.only(start: isReply ? 46 : 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CaveAvatar(
            name: c.authorName,
            avatarB64: c.authorAvatarB64,
            radius: isReply ? 15 : 20,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 9),
                  decoration: BoxDecoration(
                    color: context.soft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.authorName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                      Text(c.text, style: const TextStyle(fontSize: 15.5)),
                    ],
                  ),
                ),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const SizedBox(width: 10),
                    Text(
                      timeAgo(c.createdAt),
                      style: TextStyle(color: context.muted, fontSize: 12.5),
                    ),
                    action('رد', () {
                      setState(() => _replyTo = c);
                      _focus.requestFocus();
                    }),
                    if (canDelete) action('حذف', () => _delete(c)),
                    if (c.authorId != widget.me.id && !widget.backend.isLocal)
                      action('إبلاغ', () => _report(c)),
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
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.c.surface,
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
                return const CaveLoading(
                  label: 'جارٍ تحميل التعليقات…',
                  rows: 5,
                );
              }
              final comments = threadComments([
                for (final c in snap.data!)
                  if (!widget.me.blockedIds.contains(c.authorId)) c,
              ]);
              if (comments.isEmpty) {
                return const EmptyState(
                  ico: Ico.chat,
                  title: 'لا تعليقات بعد',
                  subtitle: 'كن أول من يعلّق',
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                itemCount: comments.length,
                itemBuilder: (context, i) => Appear(
                  key: ValueKey(comments[i].$1.id),
                  order: i,
                  child: _comment(comments[i].$1, comments[i].$2),
                ),
              );
            },
          ),
        ),
        ComposerBar(
          above: _replyTo == null
              ? null
              : ReplyStrip(
                  title: 'رد على ${_replyTo!.authorName}',
                  onCancel: () => setState(() => _replyTo = null),
                ),
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                textInputAction: TextInputAction.send,
                decoration: const InputDecoration(hintText: 'اكتب تعليقًا…'),
                onSubmitted: (_) => _send(),
              ),
            ),
            const SizedBox(width: 8),
            Round3D(
              tooltip: 'إرسال التعليق',
              icon: LucideIcons.sendHorizontal,
              tone: Tone.primary,
              size: 48,
              onPressed: _busy ? null : _send,
            ),
          ],
        ),
      ],
    ),
  );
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

/// كيف فُتح محرر المنشور: على الكتابة، أو المعرض، أو الكاميرا.
enum ComposerStart { text, gallery, camera }

/// إنشاء منشور (نص، حتى 6 صور، جمهور، إشارات) أو تعديل نص منشور.
class ComposerScreen extends StatefulWidget {
  const ComposerScreen({
    super.key,
    required this.backend,
    required this.me,
    this.editing,
    this.start = ComposerStart.text,
  });
  final CaveBackend backend;
  final CaveUser me;
  final Post? editing;
  final ComposerStart start;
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
  void initState() {
    super.initState();
    if (widget.start != ComposerStart.text) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _pick(widget.start == ComposerStart.camera),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pick(bool camera) => attempt(context, () async {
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
  });

  Future<void> _chooseAudience() async {
    final key = await showActions(context, title: 'من يرى المنشور؟', [
      for (final a in PostAudience.values)
        SheetAction(a.key, _audienceIco(a), a.label),
    ]);
    if (key == null || !mounted) return;
    final chosen = PostAudience.of(key);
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
    bool noClose() =>
        (widget.backend.currentUser?.closeIds ?? const []).isEmpty;
    if (chosen == PostAudience.close && noClose()) {
      await editPrivateList(
        context,
        widget.backend,
        list: 'closeIds',
        title: 'أصدقائي المقربون',
        current: const [],
      );
      if (!mounted || noClose()) return;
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
      if (!mounted) return;
      showCaveOk(
        context,
        _editing
            ? 'حُفظ التعديل'
            : sent
            ? 'نُشر منشورك'
            : 'لا إنترنت: سيُنشر تلقائيًا عند عودة الاتصال',
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showCaveError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _grid() => GridView.count(
    crossAxisCount: _images.length == 1 ? 1 : 3,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    mainAxisSpacing: 8,
    crossAxisSpacing: 8,
    children: [
      for (final (i, image) in _images.indexed)
        Appear(
          key: ValueKey(image),
          order: i,
          scale: .6,
          curve: Curves.easeOutBack,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.memory(b64Bytes(image)!, fit: BoxFit.cover),
              ),
              PositionedDirectional(
                top: 0,
                end: 0,
                child: IconButton(
                  tooltip: 'إزالة الصورة',
                  icon: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(5),
                      child: Icon(LucideIcons.x, size: 17, color: Colors.white),
                    ),
                  ),
                  onPressed: _busy
                      ? null
                      : () => setState(() => _images.removeAt(i)),
                ),
              ),
            ],
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.c.surface,
    appBar: AppBar(
      title: Text(_editing ? 'تعديل المنشور' : 'منشور جديد'),
      actions: [
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 12),
          child: Button3D(
            _busy
                ? 'جارٍ النشر…'
                : _editing
                ? 'احفظ'
                : 'انشر',
            small: true,
            busy: _busy,
            onPressed: _publish,
          ),
        ),
      ],
    ),
    body: Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  CaveAvatar(
                    name: widget.me.name,
                    avatarB64: widget.me.avatarB64,
                    radius: 25,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.me.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                        if (!_editing && !widget.backend.isLocal)
                          ActionChip(
                            avatar: Icon3D(_audienceIco(_audience), size: 20),
                            label: Text(_audience.label),
                            tooltip: 'من يرى المنشور؟',
                            onPressed: _busy ? null : _chooseAudience,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (_audience == PostAudience.custom)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'يراه: ${[for (final u in _custom) u.name].join('، ')}',
                    style: TextStyle(color: context.muted, fontSize: 13.5),
                  ),
                ),
              const SizedBox(height: 6),
              TextField(
                controller: _controller,
                minLines: 4,
                maxLines: null,
                maxLength: 4000,
                autofocus: widget.start == ComposerStart.text,
                style: const TextStyle(fontSize: 20, height: 1.5),
                decoration: const InputDecoration(
                  hintText: 'بمَ تفكر؟',
                  hintStyle: TextStyle(fontSize: 20),
                  counterText: '',
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 12),
                ),
              ),
              if (_images.isNotEmpty) _grid(),
            ],
          ),
        ),
        if (!_editing || !widget.backend.isLocal)
          Material(
            color: context.c.surface,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: Row(
                      spacing: 12,
                      children: [
                        if (!_editing) ...[
                          Round3D(
                            tooltip: 'إضافة صور',
                            ico: Ico.picture,
                            onPressed: _busy ? null : () => _pick(false),
                          ),
                          Round3D(
                            tooltip: 'التقاط صورة',
                            ico: Ico.camera,
                            onPressed: _busy ? null : () => _pick(true),
                          ),
                        ],
                        if (!widget.backend.isLocal)
                          Round3D(
                            tooltip: 'إشارة إلى صديق',
                            ico: Ico.megaphone,
                            onPressed: _busy ? null : _mention,
                          ),
                        const Spacer(),
                        if (_images.isNotEmpty)
                          Text(
                            '${_images.length} من '
                            '${widget.backend.isLocal ? 1 : _maxImages} صور',
                            style: TextStyle(color: context.muted),
                          ),
                      ],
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
