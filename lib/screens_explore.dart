import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'models.dart';
import 'screens_home.dart';
import 'screens_people.dart';
import 'screens_posts.dart';
import 'ui.dart';

/// بحث في الأشخاص والمنشورات، وشبكة صور الدائرة.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  CaveBackend get backend => widget.backend;
  CaveUser get me => widget.me;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim();
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: const Text('استكشف'),
        actions: [CaveHeaderActions(backend: backend, me: me)],
      ),
      body: StreamBuilder<List<CaveUser>>(
        stream: backend.users(),
        builder: (context, users) => StreamBuilder<List<Post>>(
          stream: backend.posts(),
          builder: (context, posts) => ListView(
            children: [
              Material(
                color: context.c.surface,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: const InputDecoration(
                      hintText: 'ابحث عن صديق أو منشور…',
                      prefixIcon: Icon(LucideIcons.search),
                    ),
                  ),
                ),
              ),
              ..._people(users, q),
              ..._posts(posts, q),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _people(AsyncSnapshot<List<CaveUser>> snap, String q) {
    if (snap.hasError) return [CaveErrorState(message: '${snap.error}')];
    if (!snap.hasData) {
      return const [
        Band(child: CaveLoading(label: 'جارٍ تحميل الأصدقاء…', rows: 2)),
      ];
    }
    final people = [
      for (final u in snap.data!)
        if (u.id != me.id &&
            u.isApproved &&
            (q.isEmpty || u.name.contains(q) || u.bio.contains(q)))
          u,
    ];
    if (people.isEmpty) {
      return q.isNotEmpty
          ? const []
          : const [
              Band(
                child: EmptyState(
                  ico: Ico.users,
                  title: 'لا أصدقاء بعد',
                  subtitle: 'ادعُ أصدقاءك برمز دعوة من حسابك',
                ),
              ),
            ];
    }
    return [
      Band(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(q.isEmpty ? 'أشخاص الدائرة' : 'أشخاص'),
            if (q.isNotEmpty)
              for (final u in people)
                FriendRow(backend: backend, me: me, friend: u)
            else
              SizedBox(
                height: 126 + MediaQuery.textScalerOf(context).scale(48),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                  itemCount: people.length,
                  itemBuilder: (context, i) => Appear(
                    key: ValueKey(people[i].id),
                    order: i,
                    child: _PersonTile(
                      user: people[i],
                      onTap: () => go<void>(
                        context,
                        FriendProfileScreen(
                          backend: backend,
                          me: me,
                          friend: people[i],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _posts(AsyncSnapshot<List<Post>> snap, String q) {
    if (snap.hasError) return [CaveErrorState(message: '${snap.error}')];
    if (!snap.hasData) {
      return const [Band(child: CaveLoading(label: 'جارٍ تحميل المنشورات…'))];
    }
    final all = [
      for (final p in snap.data!)
        if (!me.blockedIds.contains(p.authorId) &&
            (q.isEmpty || p.text.contains(q) || p.authorName.contains(q)))
          p,
    ];
    if (all.isEmpty) {
      return [
        EmptyState(
          ico: q.isEmpty ? Ico.explore : Ico.search,
          title: q.isEmpty ? 'لا منشورات للاستكشاف بعد' : 'لا منشورات عن «$q»',
        ),
      ];
    }
    final photos = [
      for (final p in all)
        if (p.imageB64 != null) p,
    ];
    return [
      if (q.isEmpty && photos.isNotEmpty)
        Band(
          child: Column(
            children: [
              const SectionTitle('أحدث الصور'),
              PhotoGrid(backend: backend, me: me, posts: photos),
            ],
          ),
        ),
      Band(gap: 2, child: SectionTitle(q.isEmpty ? 'أحدث الكلام' : 'منشورات')),
      for (final p in all)
        if (q.isNotEmpty || p.imageB64 == null)
          PostCard(key: ValueKey(p.id), backend: backend, me: me, post: p),
    ];
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({required this.user, required this.onTap});
  final CaveUser user;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 5),
    child: SizedBox(
      width: 132,
      child: Press3D(
        tone: Tone.plain,
        radius: 22,
        depth: 4,
        onPressed: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
          child: Column(
            children: [
              CaveAvatar(
                name: user.name,
                avatarB64: user.avatarB64,
                radius: 36,
                online: user.isOnline,
              ),
              const SizedBox(height: 9),
              Center(
                child: Text(
                  user.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15.5),
                ),
              ),
              Center(
                child: Text(
                  user.bio.isNotEmpty
                      ? user.bio
                      : user.isOnline
                      ? 'متصل الآن'
                      : 'غير متصل',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: context.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
