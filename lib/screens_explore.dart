import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'models.dart';
import 'screens_chat.dart';
import 'screens_extra.dart';
import 'screens_home.dart';
import 'theme.dart';
import 'ui.dart';

/// أزرار الترويسة الموحّدة: المكالمات والإشعارات في متناول اليد دائمًا.
class CaveHeaderActions extends StatelessWidget {
  const CaveHeaderActions({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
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
              tooltip: 'الإشعارات',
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
    );
  }
}

/// الاستكشاف والبحث: أشخاص الدائرة ومنشوراتها في مكان واحد.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim();
    return Scaffold(
      appBar: AppBar(
        title: const Text('استكشف'),
        actions: [CaveHeaderActions(backend: widget.backend, me: widget.me)],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 110),
        children: [
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              hintText: 'ابحث عن صديق أو منشور…',
              prefixIcon: Icon(LucideIcons.search),
            ),
          ).animate().fadeIn(duration: 350.ms).slideY(begin: -0.15, end: 0),
          const SizedBox(height: 20),
          const CaveSectionHeader(title: 'أشخاص الدائرة'),
          const SizedBox(height: 10),
          StreamBuilder<List<CaveUser>>(
            stream: widget.backend.users(),
            builder: (context, snap) {
              if (snap.hasError) {
                return CaveErrorState(message: '${snap.error}');
              }
              if (snap.connectionState == ConnectionState.waiting &&
                  !snap.hasData) {
                return const CaveLoading(label: 'جارٍ تحميل الأصدقاء…');
              }
              final users = (snap.data ?? [])
                  .where(
                    (u) =>
                        u.id != widget.me.id &&
                        u.isApproved &&
                        (q.isEmpty || u.name.contains(q) || u.bio.contains(q)),
                  )
                  .toList();
              if (users.isEmpty) {
                return EmptyState(
                  icon: LucideIcons.users,
                  title: q.isEmpty ? 'لا أصدقاء بعد' : 'لا نتائج عن «$q»',
                  subtitle: 'ادعُ أصدقاءك برمز دعوة من حسابك',
                );
              }
              return Column(
                children: [
                  for (final u in users) ...[
                    Card(
                      child: ListTile(
                        leading: CaveAvatar(
                          name: u.name,
                          avatarB64: u.avatarB64,
                          online: u.isOnline,
                        ),
                        title: Text(
                          u.name,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          u.isOnline
                              ? 'متصل الآن'
                              : (u.bio.isEmpty ? 'عضو في الكهف' : u.bio),
                        ),
                        trailing: const Icon(LucideIcons.chevronLeft),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FriendProfileScreen(
                              backend: widget.backend,
                              me: widget.me,
                              friend: u,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          const CaveSectionHeader(title: 'من المنشورات'),
          const SizedBox(height: 10),
          StreamBuilder<List<Post>>(
            stream: widget.backend.posts(),
            builder: (context, snap) {
              if (snap.hasError) {
                return CaveErrorState(message: '${snap.error}');
              }
              final posts = (snap.data ?? [])
                  .where(
                    (p) =>
                        !widget.me.blockedIds.contains(p.authorId) &&
                        (q.isEmpty ||
                            p.text.contains(q) ||
                            p.authorName.contains(q)),
                  )
                  .toList();
              if (snap.connectionState == ConnectionState.waiting &&
                  posts.isEmpty) {
                return const CaveLoading(label: 'جارٍ تحميل المنشورات…');
              }
              if (posts.isEmpty) {
                return const EmptyState(
                  icon: LucideIcons.compass,
                  title: 'لا منشورات للاستكشاف بعد',
                  subtitle: 'أول منشور يظهر هنا فور نشره',
                );
              }
              return Column(
                children: [
                  for (final post in posts) ...[
                    PostCard(
                      backend: widget.backend,
                      me: widget.me,
                      post: post,
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// القصص: شبكة بطاقات 24 ساعة مع المشاهدين، وإضافة قصتك.
class StoriesScreen extends StatelessWidget {
  const StoriesScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;

  Future<void> _addStory(BuildContext context) async {
    try {
      final b64 = await pickImageB64();
      if (b64 == null || !context.mounted) return;
      await backend.addStory(imageB64: b64);
      if (context.mounted) showCaveOk(context, 'نُشرت قصتك، تختفي بعد 24 ساعة');
    } catch (e) {
      if (context.mounted) showCaveError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('القصص'),
        actions: [CaveHeaderActions(backend: backend, me: me)],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: CaveColors.navy,
        foregroundColor: Colors.white,
        onPressed: () => _addStory(context),
        icon: const Icon(LucideIcons.plus),
        label: const Text('قصتي'),
      ),
      body: StreamBuilder<List<Story>>(
        stream: backend.stories(),
        builder: (context, snap) {
          if (snap.hasError) return CaveErrorState(message: '${snap.error}');
          final stories = snap.data ?? [];
          if (snap.connectionState == ConnectionState.waiting &&
              stories.isEmpty) {
            return const CaveLoading(label: 'جارٍ تحميل القصص…');
          }
          if (stories.isEmpty) {
            return const EmptyState(
              icon: LucideIcons.circlePlay,
              title: 'لا قصص اليوم',
              subtitle: 'انشر قصتك الأولى، تبقى 24 ساعة ثم تختفي',
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 110),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.72,
            ),
            itemCount: stories.length,
            itemBuilder: (context, i) {
              final story = stories[i];
              final bytes = b64Bytes(story.imageB64);
              return InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        StoryViewer(story: story, backend: backend, me: me),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (bytes != null)
                        Image.memory(bytes, fit: BoxFit.cover)
                      else
                        const ColoredBox(color: CaveColors.navy),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0xB30A1F44)],
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        start: 12,
                        end: 12,
                        bottom: 12,
                        child: Row(
                          children: [
                            CaveAvatar(
                              name: story.authorName,
                              avatarB64: story.authorAvatarB64,
                              radius: 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${story.authorName}\n${timeAgo(story.createdAt)}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            if (story.authorId == me.id)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    LucideIcons.eye,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${story.viewers.length}',
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ).animate(delay: (i * 60).ms).fadeIn(duration: 350.ms);
            },
          );
        },
      ),
    );
  }
}
