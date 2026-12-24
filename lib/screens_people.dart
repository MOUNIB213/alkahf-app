import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'models.dart';
import 'pickers.dart';
import 'screens_chat.dart';
import 'screens_posts.dart';
import 'ui.dart';

/// رأس الملف الشخصي: غلاف حي، وصورة تتوسط حافته، والاسم والنبذة.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.user,
    this.line,
    this.children = const [],
  });
  final CaveUser user;
  final String? line;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Band(
    child: Column(
      children: [
        SizedBox(
          height: 196,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              const Positioned.fill(bottom: 60, child: LiquidBackground()),
              Positioned(
                bottom: 0,
                child: GestureDetector(
                  onTap: () =>
                      openPhoto(context, user.avatarB64, hero: 'me-${user.id}'),
                  child: Hero(
                    tag: 'me-${user.id}',
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: context.c.surface,
                        shape: BoxShape.circle,
                      ),
                      child: CaveAvatar(
                        name: user.name,
                        avatarB64: user.avatarB64,
                        radius: 58,
                        online: user.isOnline,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            children: [
              Text(
                user.name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 27,
                  height: 1.3,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (line != null)
                Text(line!, style: TextStyle(color: context.muted)),
              if (user.bio.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    user.bio,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, height: 1.55),
                  ),
                ),
              ...children,
            ],
          ),
        ),
      ],
    ),
  );
}

/// منشورات عضو من أحدث ما حُمّل للرئيسية، بلا استعلام إضافي.
class RecentPostsOf extends StatelessWidget {
  const RecentPostsOf({
    super.key,
    required this.backend,
    required this.me,
    required this.userId,
    required this.title,
  });
  final CaveBackend backend;
  final CaveUser me;
  final String userId, title;
  @override
  Widget build(BuildContext context) => StreamBuilder<List<Post>>(
    stream: backend.posts(),
    builder: (context, snap) {
      final posts = [
        for (final p in snap.data ?? const <Post>[])
          if (p.authorId == userId) p,
      ];
      if (posts.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Band(gap: 2, child: SectionTitle(title)),
          for (final p in posts)
            PostCard(key: ValueKey(p.id), backend: backend, me: me, post: p),
        ],
      );
    },
  );
}

/// ملف صديق: رسالة ومكالمة، ثم الخصوصية معه، ثم أحدث منشوراته.
class FriendProfileScreen extends StatelessWidget {
  const FriendProfileScreen({
    super.key,
    required this.backend,
    required this.me,
    required this.friend,
  });
  final CaveBackend backend;
  final CaveUser me;
  final CaveUser friend;

  Future<void> _toggle(
    BuildContext context,
    String list,
    List<String> ids,
    String on,
    String off,
  ) {
    final has = ids.contains(friend.id);
    return attempt(
      context,
      () => backend.setPrivateList(list, [
        for (final id in ids)
          if (id != friend.id) id,
        if (!has) friend.id,
      ]),
      done: has ? off : on,
    );
  }

  Future<void> _block(BuildContext context, bool blocked) async {
    if (!blocked) {
      final ok = await confirmCave(
        context,
        'حظر ${friend.name}؟',
        body: 'لن يستطيع مراسلتك ولا الاتصال بك حتى تلغي الحظر.',
        action: 'احظر',
        danger: true,
      );
      if (!ok || !context.mounted) return;
    }
    await attempt(
      context,
      () => backend.toggleBlock(friend.id),
      done: blocked ? 'أُلغي الحظر' : 'حُظر',
    );
  }

  /// حسابي الحي، حتى تتبع أزرار الكتم والحظر حالتها الفعلية.
  @override
  Widget build(BuildContext context) => StreamBuilder<CaveUser?>(
    stream: backend.authState(),
    initialData: me,
    builder: (context, snap) => _body(context, snap.data ?? me),
  );

  Widget _body(BuildContext context, CaveUser me) {
    final blocked = me.blockedIds.contains(friend.id);
    final muted = me.mutedIds.contains(friend.id);
    return Scaffold(
      appBar: AppBar(title: Text(friend.name)),
      body: ListView(
        children: [
          ProfileHeader(
            user: friend,
            line: friend.isOnline ? 'متصل الآن' : 'غير متصل',
            children: [
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 18,
                children: [
                  Round3D(
                    tooltip: 'إرسال رسالة',
                    caption: 'رسالة',
                    ico: Ico.chat,
                    size: 58,
                    onPressed: () => openChat(context, backend, me, friend),
                  ),
                  CallActionBar(backend: backend, other: friend),
                ],
              ),
            ],
          ),
          Band(
            child: Column(
              children: [
                if (!backend.isLocal) ...[
                  Switch3D(
                    ico: Ico.star,
                    title: 'صديق مقرّب',
                    subtitle: 'يرى منشوراتك القادمة لـ«المقربون»',
                    value: me.closeIds.contains(friend.id),
                    onChanged: (_) => _toggle(
                      context,
                      'closeIds',
                      me.closeIds,
                      'أُضيف إلى المقربين',
                      'أُزيل من المقربين',
                    ),
                  ),
                  Switch3D(
                    ico: Ico.hidden,
                    title: 'إخفاء قصصي القادمة عنه',
                    value: me.storyHiddenIds.contains(friend.id),
                    onChanged: (_) => _toggle(
                      context,
                      'storyHiddenIds',
                      me.storyHiddenIds,
                      'لن يرى قصصك القادمة',
                      'سيرى قصصك القادمة',
                    ),
                  ),
                  Switch3D(
                    ico: Ico.stories,
                    title: 'كتم قصصه',
                    value: me.storyMutedIds.contains(friend.id),
                    onChanged: (_) => _toggle(
                      context,
                      'storyMutedIds',
                      me.storyMutedIds,
                      'كُتمت قصصه',
                      'أُلغي كتم قصصه',
                    ),
                  ),
                ],
                Switch3D(
                  ico: Ico.mute,
                  title: 'كتم إشعاراته',
                  value: muted,
                  onChanged: (_) => attempt(
                    context,
                    () => backend.toggleMuteUser(friend.id),
                    done: muted ? 'أُلغي الكتم' : 'كُتمت إشعاراته',
                  ),
                ),
                Row3D(
                  ico: Ico.ban,
                  title: blocked ? 'إلغاء الحظر' : 'حظر',
                  danger: !blocked,
                  onTap: () => _block(context, blocked),
                ),
                if (!backend.isLocal)
                  Row3D(
                    ico: Ico.flag,
                    title: 'إبلاغ المدير عن هذا العضو',
                    danger: true,
                    onTap: () => showReportSheet(
                      context,
                      backend,
                      kind: 'user',
                      targetId: friend.id,
                      targetPath: 'users/${friend.id}',
                      authorId: friend.id,
                      authorName: friend.name,
                    ),
                  ),
              ],
            ),
          ),
          if (!blocked)
            RecentPostsOf(
              backend: backend,
              me: me,
              userId: friend.id,
              title: 'أحدث منشوراته',
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// كل المعتمدين في الدائرة: محادثة أو مكالمة بضغطة.
class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;
  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.c.surface,
    appBar: AppBar(title: const Text('الأصدقاء')),
    body: StreamBuilder<List<CaveUser>>(
      stream: widget.backend.users(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const CaveErrorState(message: 'تعذّر تحميل الأصدقاء');
        }
        if (!snap.hasData) return const CaveLoading(rows: 7);
        final all = [
          for (final u in snap.data!)
            if (u.id != widget.me.id) u,
        ];
        if (all.isEmpty) {
          return const EmptyState(
            ico: Ico.group,
            title: 'لا أصدقاء معتمدون بعد',
            subtitle:
                'ادعُ صديقك برمز دعوة من حسابي ← إدارة الدائرة. فور قبوله تظهر '
                'بجانب اسمه أزرار الرسالة والمكالمة الصوتية والفيديو.',
          );
        }
        // المتصلون أولًا.
        final friends = [
          for (final on in [true, false])
            for (final u in all)
              if (u.isOnline == on && u.name.contains(_query.trim())) u,
        ];
        return ListView.builder(
          itemCount: friends.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'ابحث بين ${all.length}',
                    prefixIcon: const Icon(LucideIcons.search),
                  ),
                ),
              );
            }
            final u = friends[i - 1];
            return Appear(
              key: ValueKey(u.id),
              order: i,
              child: FriendRow(
                backend: widget.backend,
                me: widget.me,
                friend: u,
                calls: true,
              ),
            );
          },
        );
      },
    ),
  );
}

class FriendRow extends StatelessWidget {
  const FriendRow({
    super.key,
    required this.backend,
    required this.me,
    required this.friend,
    this.calls = false,
  });
  final CaveBackend backend;
  final CaveUser me, friend;
  final bool calls;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    leading: CaveAvatar(
      name: friend.name,
      avatarB64: friend.avatarB64,
      radius: 26,
      online: friend.isOnline,
    ),
    title: Text(friend.name, maxLines: 1, overflow: TextOverflow.ellipsis),
    subtitle: Text(
      friend.bio.isNotEmpty
          ? friend.bio
          : friend.isOnline
          ? 'متصل الآن'
          : 'غير متصل',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    trailing: backend.isLocal
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Round3D(
                tooltip: 'إرسال رسالة',
                ico: Ico.chat,
                size: 40,
                onPressed: () => openChat(context, backend, me, friend),
              ),
              if (calls)
                CallActionBar(backend: backend, other: friend, compact: true),
            ],
          ),
    onTap: () => go<void>(
      context,
      FriendProfileScreen(backend: backend, me: me, friend: friend),
    ),
  );
}
