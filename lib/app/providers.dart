import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/backend.dart';
import '../domain/models.dart';
import '../domain/session.dart';
import 'prefs.dart';

/// تُستبدل بـFirebaseBackend في main، وبمستودع في الذاكرة في الاختبارات.
final backendProvider = Provider<CaveBackend>(
  (_) => throw StateError('backendProvider'),
);

final sessionProvider = StreamProvider<Session>(
  (ref) => ref.watch(backendProvider).session(),
);

/// صاحب الجهاز بعد اعتماده. الشاشات الداخلية لا تُبنى قبل ذلك.
final meProvider = Provider<CaveUser?>(
  (ref) => ref.watch(sessionProvider).value?.user,
);
final myIdProvider = Provider<String?>(
  (ref) => ref.watch(meProvider.select((u) => u?.id)),
);

/// بث يُفتح من جديد عند تبديل الحساب، فلا يبقى مستمع لحساب خرج.
AsyncStream<T> _live<T>(Stream<T> Function(CaveBackend b, Ref ref) open) =>
    StreamProvider.autoDispose<T>((ref) {
      if (ref.watch(myIdProvider) == null) return const Stream.empty();
      return open(ref.watch(backendProvider), ref);
    });

typedef AsyncStream<T> = StreamProvider<T>;

// ---- الأعضاء
final membersProvider = _live<List<CaveUser>>((b, _) => b.users());
final memberMapProvider = Provider.autoDispose<Map<String, CaveUser>>((ref) {
  final me = ref.watch(meProvider);
  return {
    for (final u in ref.watch(membersProvider).value ?? const <CaveUser>[])
      u.id: u,
    ?me?.id: ?me,
  };
});
final memberProvider = Provider.autoDispose.family<CaveUser?, String>(
  (ref, id) => ref.watch(memberMapProvider.select((m) => m[id])),
);

// ---- المنشورات
class FeedLimit extends Notifier<int> {
  static const page = 20;
  @override
  int build() {
    ref.watch(myIdProvider);
    return page;
  }

  void more() => state += page;
}

final feedLimitProvider = NotifierProvider<FeedLimit, int>(FeedLimit.new);
final postsProvider = _live<List<Post>>(
  (b, ref) => b.posts(limit: ref.watch(feedLimitProvider)),
);
final pinnedPostProvider = _live<Post?>((b, _) => b.pinnedPost());
final savedPostsProvider = _live<List<Post>>((b, _) => b.savedPosts());

typedef PostKey = ({String id, bool restricted});
final postProvider = StreamProvider.autoDispose.family<Post?, PostKey>(
  (ref, k) => ref.watch(backendProvider).post(k.id, restricted: k.restricted),
);
final commentsProvider = StreamProvider.autoDispose
    .family<List<CaveComment>, PostKey>(
      (ref, k) =>
          ref.watch(backendProvider).comments(k.id, restricted: k.restricted),
    );

// ---- القصص
final storiesProvider = _live<List<Story>>((b, _) => b.stories());
final storyArchiveProvider = _live<List<Story>>((b, _) => b.storyArchive());
final storyViewsProvider = StreamProvider.autoDispose
    .family<List<StoryView>, Story>(
      (ref, s) => ref.watch(backendProvider).storyViews(s),
    );

/// القصص التي فتحتها على هذا الهاتف: تنطفئ كوّتها هنا وحده.
class SeenStories extends Notifier<Set<String>> {
  String get _key => 'seen_stories_${ref.read(myIdProvider)}';

  @override
  Set<String> build() {
    ref.watch(myIdProvider);
    return {...?ref.watch(prefsProvider).getStringList(_key)};
  }

  void add(String id) {
    if (state.contains(id)) return;
    // المعرّفات القديمة تُسقط؛ القصة تعيش يومًا واحدًا.
    final next = [...state, id];
    if (next.length > 300) next.removeRange(0, next.length - 300);
    ref.read(prefsProvider).setStringList(_key, next);
    state = next.toSet();
  }
}

final seenStoriesProvider = NotifierProvider<SeenStories, Set<String>>(
  SeenStories.new,
);

/// قصص صديق واحد، من الأقدم إلى الأحدث.
class StoryGroup {
  const StoryGroup(this.stories, {required this.seen});
  final List<Story> stories;
  final bool seen;
  String get authorId => stories.first.authorId;
  String get authorName => stories.first.authorName;
}

/// المضاء أولًا ثم الأحدث، بلا من كتمت قصصهم أو حظرتهم. قصصي في [mine].
final storyGroupsProvider = Provider.autoDispose<List<StoryGroup>>((ref) {
  final me = ref.watch(meProvider);
  final seen = ref.watch(seenStoriesProvider);
  if (me == null) return const [];
  final by = <String, List<Story>>{};
  for (final s in ref.watch(storiesProvider).value ?? const <Story>[]) {
    if (me.storyMutedIds.contains(s.authorId)) continue;
    if (me.blockedIds.contains(s.authorId)) continue;
    (by[s.authorId] ??= []).add(s);
  }
  final groups = [
    for (final g in by.values)
      StoryGroup(
        g..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
        seen: g.first.authorId == me.id || g.every((s) => seen.contains(s.id)),
      ),
  ];
  return groups..sort((a, b) {
    if ((a.authorId == me.id) != (b.authorId == me.id)) {
      return a.authorId == me.id ? -1 : 1;
    }
    if (a.seen != b.seen) return a.seen ? 1 : -1;
    return b.stories.last.createdAt.compareTo(a.stories.last.createdAt);
  });
});

// ---- المحادثات
final conversationsProvider = _live<List<Conversation>>(
  (b, _) => b.conversations(),
);
final conversationProvider = Provider.autoDispose
    .family<AsyncValue<Conversation?>, String>(
      (ref, id) => ref
          .watch(conversationsProvider)
          .whenData((all) => all.where((c) => c.id == id).firstOrNull),
    );
final unreadChatsProvider = Provider.autoDispose<int>((ref) {
  final id = ref.watch(myIdProvider);
  return (ref.watch(conversationsProvider).value ?? const <Conversation>[])
      .where((c) => (c.unread[id] ?? 0) > 0)
      .length;
});

class MessageLimit extends Notifier<int> {
  MessageLimit(this.conversationId);
  final String conversationId;
  static const page = 40;
  @override
  int build() => page;
  void more() => state += page;
}

final messageLimitProvider = NotifierProvider.autoDispose
    .family<MessageLimit, int, String>(MessageLimit.new);
final messagesProvider = StreamProvider.autoDispose
    .family<List<Message>, String>(
      (ref, id) => ref
          .watch(backendProvider)
          .messages(id, limit: ref.watch(messageLimitProvider(id))),
    );

/// البحث في المحادثة يقرأ عمقًا أكبر، ويُغلق مع شاشته.
const messageSearchDepth = 300;
final deepMessagesProvider = StreamProvider.autoDispose
    .family<List<Message>, String>(
      (ref, id) =>
          ref.watch(backendProvider).messages(id, limit: messageSearchDepth),
    );
final messageProvider = StreamProvider.autoDispose
    .family<Message?, ({String conversation, String id})>(
      (ref, k) => ref.watch(backendProvider).message(k.conversation, k.id),
    );
final groupLogProvider = StreamProvider.autoDispose
    .family<List<GroupLogEntry>, String>(
      (ref, id) => ref.watch(backendProvider).groupLog(id),
    );
final groupInviteProvider = FutureProvider.autoDispose.family<String?, String>(
  (ref, id) => ref.watch(backendProvider).groupInvite(id),
);

// ---- الإشعارات والمكالمات
final notificationsProvider = _live<List<CaveNotification>>(
  (b, _) => b.notifications(),
);

String notificationGroup(String kind) => switch (kind) {
  'message' || 'group' => 'message',
  'story' => 'story',
  'call' => 'call',
  _ => 'social',
};

/// ما اختار صاحب الهاتف رؤيته، بلا إشعارات من كتمهم.
final shownNotificationsProvider =
    Provider.autoDispose<AsyncValue<List<CaveNotification>>>((ref) {
      final hidden = ref.watch(settingsProvider.select((s) => s.hiddenKinds));
      final me = ref.watch(meProvider);
      return ref
          .watch(notificationsProvider)
          .whenData(
            (all) => [
              for (final n in all)
                if (!hidden.contains(notificationGroup(n.kind)) &&
                    !(me?.mutedIds.contains(n.fromId) ?? false) &&
                    !(me?.blockedIds.contains(n.fromId) ?? false))
                  n,
            ],
          );
    });
final callHistoryProvider = _live<List<CallDoc>>((b, _) => b.callHistory());

// ---- الإدارة: كل بث مستقل، ففشل واحد لا يُسقط غيره
final pendingProvider = _live<List<CaveUser>>((b, _) => b.pendingUsers());
final allMembersProvider = _live<List<CaveUser>>((b, _) => b.allMembers());
final reportsProvider = _live<List<Report>>((b, _) => b.openReports());
final invitesProvider = _live<List<Invite>>((b, _) => b.invites());
final auditProvider = _live<List<AuditEntry>>((b, _) => b.auditLog());
final contactEmailProvider = FutureProvider.autoDispose.family<String, String>(
  (ref, id) => ref.watch(backendProvider).contactEmail(id),
);
