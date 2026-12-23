import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'backend.dart';
import 'models.dart';

/// وضع التجربة المحلي: كل شيء على هذا الجهاز فقط، بلا بيانات وهمية.
/// يبدأ فارغًا؛ تنشئ حسابك وتنشر منشوراتك وقصصك الحقيقية.
/// الرسائل والمكالمات بين الأصدقاء تحتاج Firebase (راجع SETUP.md).
class LocalBackend implements CaveBackend {
  LocalBackend(this._prefs) {
    _load();
  }
  final SharedPreferences _prefs;
  static const _key = 'alkahf_local_v1';
  final _uuid = const Uuid();
  final _changes = StreamController<int>.broadcast();
  int _version = 0;

  CaveUser? _me;
  String _password = '';
  final List<Post> _posts = [];
  final Map<String, List<CaveComment>> _comments = {};
  final List<Story> _stories = [];
  final List<CaveNotification> _notifications = [];

  @override
  bool get isLocal => true;
  @override
  String get modeLabel => 'وضع التجربة المحلي — على هذا الجهاز فقط';
  @override
  CaveUser? get currentUser => _signedOut ? null : _me;

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      if (m['me'] != null) {
        _me = CaveUser.fromMap('local-me', m['me'] as Map<String, dynamic>);
      }
      _password = m['password']?.toString() ?? '';
      for (final p in (m['posts'] as List? ?? [])) {
        final pm = p as Map<String, dynamic>;
        _posts.add(Post.fromMap(pm['id'].toString(), pm));
      }
      for (final s in (m['stories'] as List? ?? [])) {
        final sm = s as Map<String, dynamic>;
        _stories.add(Story.fromMap(sm['id'].toString(), sm));
      }
      final cm = m['comments'] as Map<String, dynamic>? ?? {};
      cm.forEach((postId, list) {
        _comments[postId] = [
          for (final c in (list as List))
            CaveComment.fromMap(
              (c as Map<String, dynamic>)['id'].toString(),
              c,
            ),
        ];
      });
    } catch (_) {
      // بيانات تالفة: نبدأ فارغين بدل أن ينهار التطبيق.
    }
  }

  Future<void> _save() async {
    await _prefs.setString(
      _key,
      jsonEncode({
        'me': _me?.toMap(),
        'password': _password,
        'posts': [
          for (final p in _posts) {'id': p.id, ...p.toMap()},
        ],
        'stories': [
          for (final s in _stories) {'id': s.id, ...s.toMap()},
        ],
        'comments': {
          for (final e in _comments.entries)
            e.key: [
              for (final c in e.value) {'id': c.id, ...c.toMap()},
            ],
        },
      }),
    );
    _changes.add(++_version);
  }

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    await for (final _ in _changes.stream) {
      yield read();
    }
  }

  CaveUser get _requireMe {
    final me = _me;
    if (me == null) throw 'سجّل الدخول أولًا';
    return me;
  }

  @override
  Stream<CaveUser?> authState() => _watch(() => _signedOut ? null : _me);

  @override
  Future<void> signUp(
    String name,
    String email,
    String password, {
    String inviteCode = '',
  }) async {
    _me = CaveUser(
      id: 'local-me',
      name: name.trim(),
      email: email.trim(),
      role: 'admin',
      status: 'approved',
      lastSeen: nowMs(),
      createdAt: nowMs(),
    );
    _password = password;
    _signedOut = false;
    await _save();
  }

  @override
  Future<void> signIn(String email, String password) async {
    if (_me == null) throw 'لا حساب محلي بعد، أنشئ حسابًا أولًا';
    if (_me!.email != email.trim() || _password != password) {
      throw 'البريد أو كلمة المرور غير صحيحة';
    }
    _me = _me!.copyWith(lastSeen: nowMs());
    _signedOut = false;
    await _save();
  }

  @override
  Future<void> signInGoogle({String inviteCode = ''}) async =>
      throw 'دخول Google يعمل بعد ربط Firebase (راجع SETUP.md)';

  @override
  Future<void> signOut() async {
    // نبقي الحساب المحلي محفوظًا لكن نخرج من الجلسة بعلم منفصل.
    await _prefs.setBool('alkahf_local_signed_out', true);
    _signedOut = true;
    _changes.add(++_version);
  }

  bool _signedOut = false;

  @override
  Future<void> touchPresence() async {
    if (_me != null) {
      _me = _me!.copyWith(lastSeen: nowMs());
      await _save();
    }
  }

  @override
  Stream<List<CaveUser>> users() =>
      _watch(() => _me == null || _signedOut ? [] : [_me!]);
  @override
  Stream<List<CaveUser>> pendingUsers() => _watch(() => const []);
  @override
  Future<void> setUserStatus(String userId, String status) async {}
  @override
  Future<String> createInvite({int maxUses = 1, Duration? validFor}) async =>
      throw 'رموز الدعوة تعمل بعد ربط Firebase';
  @override
  Stream<List<Invite>> invites() => _watch(() => const []);

  @override
  Future<void> updateProfile({
    String? name,
    String? bio,
    String? avatarB64,
  }) async {
    guardImageSize(avatarB64);
    _me = _requireMe.copyWith(name: name, bio: bio, avatarB64: avatarB64);
    await _save();
  }

  @override
  Stream<List<Post>> posts({int limit = 20}) => _watch(() {
    final list = [..._posts]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  });

  @override
  Future<bool> createPost(
    String text, {
    String? imageB64,
    String? videoB64,
    List<String> moreImages = const [],
    PostAudience audience = PostAudience.all,
    List<String> visibleTo = const [],
    List<String> mentions = const [],
    String? postId,
  }) async {
    guardImageSize(imageB64);
    guardImageSize(videoB64);
    final me = _requireMe;
    final id = postId ?? _uuid.v4();
    if (_posts.any((p) => p.id == id)) return true;
    _posts.add(
      Post(
        id: id,
        authorId: me.id,
        authorName: me.name,
        authorAvatarB64: me.avatarB64,
        text: text.trim(),
        imageB64: imageB64,
        imageCount: imageB64 == null ? 0 : 1,
        videoB64: videoB64,
        createdAt: nowMs(),
      ),
    );
    await _save();
    return true;
  }

  Future<void> _changePost(String id, Map<String, dynamic> changes) async {
    final i = _posts.indexWhere((p) => p.id == id);
    if (i < 0) return;
    _posts[i] = _posts[i].copyWith(changes);
    await _save();
  }

  @override
  Future<void> deletePost(Post post) async {
    _posts.removeWhere((p) => p.id == post.id);
    _comments.remove(post.id);
    await _save();
  }

  @override
  Future<void> toggleLike(Post post) =>
      reactPost(post, post.likes.contains(_requireMe.id) ? null : '❤️');

  @override
  Future<void> reactPost(Post post, String? emoji) {
    final id = _requireMe.id;
    return _changePost(post.id, {
      'likes': [...post.likes.where((u) => u != id), if (emoji != null) id],
      'reactions': {
        for (final e in post.reactions.entries)
          if (e.key != id) e.key: e.value,
        id: ?emoji,
      },
    });
  }

  @override
  Stream<List<CaveComment>> comments(
    String postId, {
    bool restricted = false,
  }) => _watch(() => [...?_comments[postId]]);

  @override
  Future<void> addComment(
    Post post,
    String text, {
    String? parentId,
    String? replyToUserId,
  }) async {
    final me = _requireMe;
    (_comments[post.id] ??= []).add(
      CaveComment(
        id: _uuid.v4(),
        authorId: me.id,
        authorName: me.name,
        authorAvatarB64: me.avatarB64,
        text: text.trim(),
        parentId: parentId,
        createdAt: nowMs(),
      ),
    );
    await _changePost(post.id, {'commentCount': _comments[post.id]!.length});
  }

  @override
  Stream<List<Story>> stories() => _watch(
    () => [
      for (final s in _stories)
        if (s.isLive) s,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
  );

  @override
  Future<void> addStory({
    String? imageB64,
    String caption = '',
    int background = 0,
  }) async {
    guardImageSize(imageB64);
    final me = _requireMe;
    _stories.add(
      Story(
        id: _uuid.v4(),
        authorId: me.id,
        authorName: me.name,
        authorAvatarB64: me.avatarB64,
        imageB64: imageB64,
        caption: caption.trim(),
        background: background,
        createdAt: nowMs(),
      ),
    );
    await _save();
  }

  @override
  Stream<List<Conversation>> conversations() => _watch(() => const []);
  @override
  Future<String> openConversation(String otherId) async =>
      throw 'الرسائل بين الأصدقاء تحتاج ربط Firebase';
  @override
  Stream<List<Message>> messages(String conversationId, {int limit = 40}) =>
      _watch(() => const []);
  @override
  Future<void> sendMessage(
    String conversationId,
    String text, {
    String? imageB64,
    String kind = 'text',
    String? mediaB64,
    String fileName = '',
    int durationMs = 0,
    double? lat,
    double? lng,
    Message? replyTo,
    String? sharedPostId,
  }) async => throw 'الرسائل بين الأصدقاء تحتاج ربط Firebase';
  @override
  Future<void> markConversationRead(
    String conversationId, {
    List<Message> visible = const [],
  }) async {}

  @override
  Stream<List<CaveNotification>> notifications() =>
      _watch(() => [..._notifications]);
  @override
  Future<void> markNotificationsRead() async {}

  @override
  Future<String> startCall({
    required String calleeId,
    required bool video,
    required String offerSdp,
  }) async => throw 'المكالمات تحتاج ربط Firebase للإشارة';
  @override
  Stream<CallDoc?> callStream(String callId) => _watch(() => null);
  @override
  Stream<List<CallDoc>> incomingCalls() => _watch(() => const []);
  @override
  Future<void> updateCall(String callId, Map<String, dynamic> fields) async {}
  @override
  Future<void> addIceCandidate(
    String callId,
    String side,
    Map<String, dynamic> candidate,
  ) async {}
  @override
  Stream<List<Map<String, dynamic>>> iceCandidates(
    String callId,
    String side,
  ) => _watch(() => const []);

  @override
  Future<void> signOutAllDevices() => signOut();
  @override
  Future<void> resetPassword(String email) async =>
      throw 'استعادة الحساب بالبريد تعمل بعد ربط Firebase';
  @override
  Future<void> resendEmailVerification() async {}
  @override
  Future<void> setHidePresence(bool hide) async {
    _me = _requireMe.copyWith(hidePresence: hide);
    await _save();
  }

  @override
  Future<void> toggleBlock(String userId) async {
    final cur = [..._requireMe.blockedIds];
    cur.contains(userId) ? cur.remove(userId) : cur.add(userId);
    _me = _requireMe.copyWith(blockedIds: cur);
    await _save();
  }

  @override
  Future<void> toggleMuteUser(String userId) async {
    final cur = [..._requireMe.mutedIds];
    cur.contains(userId) ? cur.remove(userId) : cur.add(userId);
    _me = _requireMe.copyWith(mutedIds: cur);
    await _save();
  }

  @override
  Future<void> saveFcmToken(String token) async {}
  @override
  Future<void> toggleSavePost(Post post) {
    final id = _requireMe.id;
    return _changePost(post.id, {
      'savedBy': post.savedBy.contains(id)
          ? post.savedBy.where((u) => u != id).toList()
          : [...post.savedBy, id],
    });
  }

  @override
  Future<void> viewStory(Story story) async {}
  @override
  Future<String> createGroup(String title, List<String> memberIds) async =>
      throw 'المجموعات تحتاج ربط Firebase';
  @override
  Future<void> setTyping(String conversationId, bool typing) async {}
  @override
  Future<void> reactMessage(String c, Message m, String emoji) async {}
  @override
  Future<void> editMessage(String c, Message m, String text) async {}
  @override
  Future<void> deleteMessage(String c, Message m) async {}
  @override
  Stream<List<CallDoc>> callHistory() => _watch(() => const []);

  @override
  Future<void> refreshAccount() async {}
  @override
  Future<void> redeemInvite(String code) async {}
  @override
  Stream<List<CaveUser>> allMembers() => users();
  @override
  Stream<List<AuditEntry>> auditLog() => _watch(() => const []);
  @override
  Future<String> contactEmail(String userId) async => '';
  @override
  Future<void> revokeInvite(String code) async {}
  @override
  Stream<List<Post>> savedPosts() =>
      _watch(() => _posts.where((p) => p.savedBy.contains(_me?.id)).toList());
  @override
  Future<void> retryMessage(String conversationId, Message message) async {}
  @override
  void discardFailedMessage(String conversationId, String messageId) {}
  @override
  Future<int> purgeLegacyPrivateFields() async => 0;

  static const _needsFirebase = 'هذه الميزة تحتاج ربط Firebase';

  @override
  String newContentId() => _uuid.v4();
  @override
  Stream<Post?> post(String id, {bool restricted = false}) =>
      _watch(() => _posts.where((p) => p.id == id).firstOrNull);
  @override
  Future<void> editPost(
    Post post,
    String text, {
    List<String> mentions = const [],
  }) => _changePost(post.id, {'text': text.trim(), 'editedAt': nowMs()});
  @override
  Future<String?> postImage(Post post, int index) async => null;
  @override
  Stream<Post?> pinnedPost() => _watch(() => null);
  @override
  Future<void> pinPost(String? postId) async => throw _needsFirebase;
  @override
  Future<void> sharePost(Post post, String conversationId) async =>
      throw _needsFirebase;
  @override
  Future<void> deleteComment(Post post, CaveComment comment) async {
    final list = _comments[post.id];
    if (list == null) return;
    list.removeWhere((c) => c.id == comment.id);
    await _changePost(post.id, {'commentCount': list.length});
  }

  @override
  Future<void> reactStory(Story story, String emoji) async =>
      throw _needsFirebase;
  @override
  Future<void> replyStory(Story story, String text) async =>
      throw _needsFirebase;
  @override
  Stream<List<StoryView>> storyViews(Story story) => _watch(() => const []);
  @override
  Future<void> deleteStory(Story story) async {
    _stories.removeWhere((s) => s.id == story.id);
    await _save();
  }

  @override
  Stream<List<Story>> storyArchive() => _watch(
    () => [
      for (final s in _stories)
        if (!s.isLive) s,
    ],
  );
  @override
  Future<void> deleteArchivedStory(String id) async {
    _stories.removeWhere((s) => s.id == id);
    await _save();
  }

  @override
  Future<void> setPrivateList(String list, List<String> ids) async =>
      throw _needsFirebase;
  @override
  Future<void> report({
    required String kind,
    required String targetId,
    required String targetPath,
    required String authorId,
    required String authorName,
    required String reason,
    String note = '',
    String excerpt = '',
  }) async => throw _needsFirebase;
  @override
  Stream<List<Report>> openReports() => _watch(() => const []);
  @override
  Future<void> closeReport(
    Report report, {
    required bool removeContent,
  }) async => throw _needsFirebase;
  @override
  Future<void> revokeSessions(CaveUser user) async => throw _needsFirebase;
  @override
  Future<Map<String, int>> adminCounts() async => const {};
  @override
  Future<void> updateGroup(
    Conversation group, {
    String? title,
    String? avatarB64,
  }) async => throw _needsFirebase;
  @override
  Future<void> addGroupMember(Conversation group, CaveUser user) async =>
      throw _needsFirebase;
  @override
  Future<void> removeGroupMember(Conversation group, CaveUser user) async =>
      throw _needsFirebase;
  @override
  Future<void> setGroupAdmin(
    Conversation group,
    CaveUser user,
    bool admin,
  ) async => throw _needsFirebase;
  @override
  Future<void> leaveGroup(Conversation group) async => throw _needsFirebase;
  @override
  Stream<List<GroupLogEntry>> groupLog(String conversationId) =>
      _watch(() => const []);
  @override
  Future<String> createGroupInvite(Conversation group) async =>
      throw _needsFirebase;
  @override
  Future<String?> groupInvite(String conversationId) async => null;
  @override
  Future<void> revokeGroupInvite(String conversationId) async =>
      throw _needsFirebase;
  @override
  Future<String> joinGroup(String code) async => throw _needsFirebase;
  @override
  Future<void> toggleMuteConversation(Conversation conversation) async =>
      throw _needsFirebase;
  @override
  Future<void> togglePinMessage(
    Conversation conversation,
    Message message,
  ) async => throw _needsFirebase;
  @override
  Stream<Message?> message(String conversationId, String messageId) =>
      _watch(() => null);
}
