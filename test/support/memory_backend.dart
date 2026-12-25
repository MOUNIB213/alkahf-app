import 'dart:async';

import 'package:alkahf/core/errors.dart';
import 'package:alkahf/data/backend.dart';
import 'package:alkahf/domain/models.dart';
import 'package:alkahf/domain/session.dart';

CaveUser member(
  String id,
  String name, {
  String role = 'member',
  String status = 'approved',
  String bio = '',
  int seenMinutesAgo = 600,
  List<String> closeIds = const [],
  List<String> storyMutedIds = const [],
  List<String> blockedIds = const [],
  List<String> pinnedConvIds = const [],
}) => CaveUser(
  id: id,
  name: name,
  email: '$id@test.dz',
  bio: bio,
  role: role,
  status: status,
  lastSeen: nowMs() - seenMinutesAgo * 60000,
  createdAt: nowMs() - 3600000,
  closeIds: closeIds,
  storyMutedIds: storyMutedIds,
  blockedIds: blockedIds,
  pinnedConvIds: pinnedConvIds,
);

/// خادم في الذاكرة خلف الواجهة نفسها التي يستعملها التطبيق. يطبّق الأثر
/// الفعلي لكل فعل، ويسجّل ما طُلب في [log]، و[fail] يجعل بثًا أو فعلًا يفشل.
class MemoryBackend implements CaveBackend {
  MemoryBackend({CaveUser? me, List<CaveUser> others = const []})
    : _me = me,
      members = [?me, ...others];

  final _changed = StreamController<void>.broadcast();
  final log = <String>[];

  /// أسماء ما يفشل الآن: 'posts'، 'openReports'، 'sendMessage'...
  final fail = <String, Object>{};

  /// بطء الشبكة: من دونه لا وقت لنقرة ثانية قبل الرد.
  Duration? slow;

  CaveUser? _me;
  List<CaveUser> members;
  SessionNote? note;
  bool emailVerified = true;
  final feed = <Post>[];
  final images = <String, String>{};
  String? pinnedId;
  final commentsOf = <String, List<CaveComment>>{};
  final storyList = <Story>[];
  final viewsOf = <String, List<StoryView>>{};
  final chats = <Conversation>[];
  final messagesOf = <String, List<Message>>{};
  final inbox = <CaveNotification>[];
  final callList = <CallDoc>[];
  final reports = <Report>[];
  final inviteList = <Invite>[];
  final audit = <AuditEntry>[];
  final logOf = <String, List<GroupLogEntry>>{};
  final groupCodes = <String, String>{};
  int _ids = 0;

  void changed() => _changed.add(null);

  Stream<T> _watch<T>(String name, T Function() read) => Stream.multi((c) {
    void emit() {
      final error = fail[name];
      error == null ? c.add(read()) : c.addError(error);
    }

    emit();
    final sub = _changed.stream.listen((_) => emit());
    c.onCancel = sub.cancel;
  });

  Future<void> _do(String name, String entry, void Function() run) async {
    final error = fail[name];
    if (error != null) throw error;
    log.add(entry);
    if (slow case final d?) await Future<void>.delayed(d);
    run();
    changed();
  }

  CaveUser get _user => _me ?? (throw CaveError.signedOut);
  String get _id => _user.id;

  set me(CaveUser? user) {
    _me = user;
    if (user != null) {
      members = [user, ...members.where((u) => u.id != user.id)];
    }
    changed();
  }

  @override
  CaveUser? get currentUser => _me;
  @override
  Stream<Session> session() => _watch(
    'session',
    () => _me == null
        ? const Session.signedOut()
        : Session.ready(
            _me!,
            email: _me!.email,
            emailVerified: emailVerified,
            note: note,
          ),
  );
  @override
  void retrySession() => changed();
  @override
  bool get hasPassword => true;

  @override
  Future<void> signIn(String email, String password) =>
      _do('signIn', 'signIn:$email', () {
        me = members.firstWhere(
          (u) => u.email == email,
          orElse: () => throw CaveError.badCredentials,
        );
      });
  @override
  Future<void> signUp(
    String name,
    String email,
    String password, {
    String inviteCode = '',
  }) => _do('signUp', 'signUp:$name:$inviteCode', () {
    me = CaveUser(
      id: 'new',
      name: name,
      email: email,
      status: inviteList.any((i) => i.code == inviteCode && i.isUsable)
          ? 'approved'
          : 'pending',
    );
  });
  @override
  Future<void> signInGoogle({String inviteCode = ''}) =>
      _do('signInGoogle', 'google', () {});
  @override
  Future<void> signOut() => _do('signOut', 'signOut', () => _me = null);
  @override
  Future<void> signOutAllDevices() =>
      _do('signOut', 'signOutAll', () => _me = null);
  @override
  Future<void> resetPassword(String email) =>
      _do('resetPassword', 'reset:$email', () {});
  @override
  Future<void> resendEmailVerification() => _do('resend', 'resend', () {});
  @override
  Future<void> refreshAccount() => _do('refresh', 'refresh', () {});
  @override
  Future<void> redeemInvite(String code) => _do('redeem', 'redeem:$code', () {
    if (!inviteList.any((i) => i.code == code && i.isUsable)) {
      throw CaveError.inviteInvalid;
    }
    me = _user.copyWith(status: 'approved');
  });
  @override
  Future<void> changePassword(String current, String next) =>
      _do('password', 'password', () {});
  @override
  Future<void> touchPresence() async {}
  @override
  Future<void> setHidePresence(bool hide) =>
      _do('hide', 'hide:$hide', () => me = _user.copyWith(hidePresence: hide));
  List<String> _toggled(List<String> list, String id) =>
      list.contains(id) ? [...list.where((x) => x != id)] : [...list, id];
  @override
  Future<void> toggleBlock(String userId) => _do(
    'block',
    'block:$userId',
    () => me = _user.copyWith(blockedIds: _toggled(_user.blockedIds, userId)),
  );
  @override
  Future<void> toggleMuteUser(String userId) => _do(
    'mute',
    'mute:$userId',
    () => me = _user.copyWith(mutedIds: _toggled(_user.mutedIds, userId)),
  );
  @override
  Future<void> saveFcmToken(String token) async {}

  @override
  Stream<List<CaveUser>> users() => _watch(
    'users',
    () => [
      for (final u in members)
        if (u.isApproved) u,
    ],
  );
  @override
  Stream<List<CaveUser>> pendingUsers() => _watch(
    'pendingUsers',
    () => [
      for (final u in members)
        if (u.status == 'pending') u,
    ],
  );
  @override
  Stream<List<CaveUser>> allMembers() =>
      _watch('allMembers', () => [...members]);
  void _changeUser(String id, CaveUser Function(CaveUser u) change) {
    members = [for (final u in members) u.id == id ? change(u) : u];
    if (_me?.id == id) _me = change(_me!);
  }

  @override
  Future<void> setUserStatus(String userId, String status) => _do(
    'setUserStatus',
    '$userId->$status',
    () => _changeUser(userId, (u) => u.copyWith(status: status)),
  );
  @override
  Future<void> setUserRole(String userId, {required bool admin}) => _do(
    'setUserRole',
    '$userId=${admin ? 'admin' : 'member'}',
    () => _changeUser(
      userId,
      (u) => u.copyWith(role: admin ? 'admin' : 'member'),
    ),
  );
  @override
  Stream<List<AuditEntry>> auditLog() => _watch('auditLog', () => [...audit]);
  @override
  Future<String> contactEmail(String userId) async =>
      members.firstWhere((u) => u.id == userId).email;
  @override
  Future<int> purgeLegacyPrivateFields() async {
    log.add('purge');
    return 0;
  }

  @override
  Future<String> createInvite({int maxUses = 1, Duration? validFor}) async {
    await _do(
      'createInvite',
      'invite:$maxUses:${validFor?.inDays}',
      () => inviteList.insert(0, Invite(code: 'KAHF7Q2M', maxUses: maxUses)),
    );
    return 'KAHF7Q2M';
  }

  @override
  Future<void> revokeInvite(String code) =>
      _do('revokeInvite', 'revokeInvite:$code', () {
        inviteList.removeWhere((i) => i.code == code);
      });
  @override
  Stream<List<Invite>> invites() => _watch('invites', () => [...inviteList]);
  @override
  Future<void> updateProfile({String? name, String? bio, String? avatarB64}) =>
      _do(
        'updateProfile',
        'profile:$name:$bio',
        () => me = _user.copyWith(name: name, bio: bio, avatarB64: avatarB64),
      );

  @override
  Stream<List<Post>> posts({int limit = 20}) => _watch('posts', () {
    final all = [...feed]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return all.take(limit).toList();
  });
  @override
  Stream<List<Post>> savedPosts() => _watch(
    'savedPosts',
    () => [
      for (final p in feed)
        if (p.savedBy.contains(_me?.id)) p,
    ],
  );
  @override
  Stream<Post?> post(String id, {bool restricted = false}) =>
      _watch('post', () => feed.where((p) => p.id == id).firstOrNull);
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
    await _do(
      'createPost',
      'post:$text:${audience.key}:$visibleTo:$mentions',
      () {
        if (feed.any((p) => p.id == postId)) return;
        feed.add(
          Post(
            id: postId ?? newContentId(),
            authorId: _id,
            authorName: _user.name,
            text: text,
            imageB64: imageB64,
            audience: audience,
            visibleTo: visibleTo,
            mentions: mentions,
            createdAt: nowMs(),
          ),
        );
      },
    );
    return true;
  }

  @override
  String newContentId() => 'id${_ids++}';
  void _changePost(String id, Map<String, dynamic> changes) {
    final i = feed.indexWhere((p) => p.id == id);
    feed[i] = feed[i].copyWith(changes);
  }

  @override
  Future<void> editPost(
    Post post,
    String text, {
    List<String> mentions = const [],
  }) => _do(
    'editPost',
    'edit:${post.id}:$text',
    () => _changePost(post.id, {'text': text, 'editedAt': nowMs()}),
  );
  @override
  Future<String?> postImage(Post post, int index) async =>
      index == 0 ? post.imageB64 : images['${post.id}/$index'];
  @override
  Future<void> reactPost(Post post, String? emoji) =>
      _do('reactPost', 'react:$emoji', () {
        _changePost(post.id, {
          'likes': [
            for (final id in post.likes)
              if (id != _id) id,
            if (emoji != null) _id,
          ],
          'reactions': {...post.reactions, _id: ?emoji},
        });
      });
  @override
  Future<void> toggleLike(Post post) =>
      reactPost(post, post.likes.contains(_id) ? null : '❤️');
  @override
  Stream<Post?> pinnedPost() => _watch(
    'pinnedPost',
    () => feed.where((p) => p.id == pinnedId).firstOrNull,
  );
  @override
  Future<void> pinPost(String? postId) =>
      _do('pinPost', 'pin:$postId', () => pinnedId = postId);
  @override
  Future<void> sharePost(Post post, String conversationId) =>
      _do('sharePost', 'share:${post.id}:$conversationId', () {});
  @override
  Future<void> toggleSavePost(Post post) => _do(
    'savePost',
    'save:${post.id}',
    () => _changePost(post.id, {'savedBy': _toggled(post.savedBy, _id)}),
  );
  @override
  Future<void> deletePost(Post post) => _do(
    'deletePost',
    'delete:${post.id}',
    () => feed.removeWhere((p) => p.id == post.id),
  );
  @override
  Stream<List<CaveComment>> comments(
    String postId, {
    bool restricted = false,
  }) => _watch('comments', () => [...?commentsOf[postId]]);
  @override
  Future<void> addComment(
    Post post,
    String text, {
    String? parentId,
    String? replyToUserId,
  }) => _do('addComment', 'comment:$text:$parentId:$replyToUserId', () {
    (commentsOf[post.id] ??= []).add(
      CaveComment(
        id: newContentId(),
        authorId: _id,
        authorName: _user.name,
        text: text,
        parentId: parentId,
        createdAt: nowMs(),
      ),
    );
    _changePost(post.id, {'commentCount': commentsOf[post.id]!.length});
  });
  @override
  Future<void> deleteComment(Post post, CaveComment comment) => _do(
    'deleteComment',
    'deleteComment:${comment.id}',
    () => commentsOf[post.id]?.removeWhere((c) => c.id == comment.id),
  );

  @override
  Stream<List<Story>> stories() => _watch(
    'stories',
    () => [
      for (final s in storyList)
        if (s.isLive) s,
    ],
  );
  @override
  Stream<List<Story>> storyArchive() => _watch(
    'storyArchive',
    () => [
      for (final s in storyList)
        if (!s.isLive && s.authorId == _me?.id) s,
    ],
  );
  @override
  Future<void> addStory({
    String? imageB64,
    String caption = '',
    int background = 0,
  }) => _do('addStory', 'story:$caption:$background', () {
    storyList.add(
      Story(
        id: newContentId(),
        authorId: _id,
        authorName: _user.name,
        caption: caption,
        background: background,
        imageB64: imageB64,
        createdAt: nowMs(),
      ),
    );
  });
  @override
  Future<void> viewStory(Story story) async => log.add('view:${story.id}');
  @override
  Future<void> reactStory(Story story, String emoji) =>
      _do('reactStory', 'storyReact:${story.id}:$emoji', () {});
  @override
  Future<void> replyStory(Story story, String text) =>
      _do('replyStory', 'storyReply:${story.id}:$text', () {});
  @override
  Stream<List<StoryView>> storyViews(Story story) =>
      _watch('storyViews', () => [...?viewsOf[story.id]]);
  @override
  Future<void> deleteStory(Story story) => _do(
    'deleteStory',
    'deleteStory:${story.id}',
    () => storyList.removeWhere((s) => s.id == story.id),
  );
  @override
  Future<void> deleteArchivedStory(String id) => _do(
    'deleteStory',
    'deleteArchived:$id',
    () => storyList.removeWhere((s) => s.id == id),
  );
  @override
  Future<void> setPrivateList(String list, List<String> ids) => _do(
    'setPrivateList',
    '$list=$ids',
    () => me = CaveUser.fromMap(_id, {
      ..._user.toMap(),
      'closeIds': _user.closeIds,
      'storyHiddenIds': _user.storyHiddenIds,
      'storyMutedIds': _user.storyMutedIds,
      'pinnedConvIds': _user.pinnedConvIds,
      list: ids,
    }),
  );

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
  }) => _do('report', 'report:$kind:$targetPath:$reason', () {});
  @override
  Stream<List<Report>> openReports() =>
      _watch('openReports', () => [...reports]);
  @override
  Future<void> closeReport(Report report, {required bool removeContent}) => _do(
    'closeReport',
    'closeReport:${report.id}:$removeContent',
    () => reports.remove(report),
  );
  @override
  Future<void> revokeSessions(CaveUser user) =>
      _do('revokeSessions', 'revoke:${user.id}', () {});

  @override
  Stream<List<Conversation>> conversations() =>
      _watch('conversations', () => [...chats]);
  @override
  Future<String> openConversation(String otherId) async {
    final old = chats.where((c) => !c.isGroup && c.members.contains(otherId));
    if (old.isNotEmpty) return old.first.id;
    await _do(
      'openConversation',
      'open:$otherId',
      () => chats.add(
        Conversation(id: 'c-$otherId', members: [_id, otherId], lastAt: 1),
      ),
    );
    return 'c-$otherId';
  }

  @override
  Stream<List<Message>> messages(String conversationId, {int limit = 40}) {
    log.add('messages:$limit');
    return _watch('messages', () {
      final all = messagesOf[conversationId] ?? const <Message>[];
      return all.skip(all.length > limit ? all.length - limit : 0).toList();
    });
  }

  @override
  Stream<Message?> message(String conversationId, String messageId) => _watch(
    'message',
    () =>
        messagesOf[conversationId]?.where((m) => m.id == messageId).firstOrNull,
  );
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
  }) => _do('sendMessage', 'send:$text:${replyTo?.id}', () {
    (messagesOf[conversationId] ??= []).add(
      Message(
        id: newContentId(),
        senderId: _id,
        senderName: _user.name,
        text: text,
        kind: kind,
        imageB64: imageB64,
        replyToId: replyTo?.id,
        replyText: replyTo?.text ?? '',
        readBy: [_id],
        createdAt: nowMs(),
      ),
    );
  });
  @override
  Future<void> retryMessage(String conversationId, Message message) async =>
      log.add('retry:${message.id}');
  @override
  void discardFailedMessage(String conversationId, String messageId) =>
      log.add('discard:$messageId');
  @override
  Future<void> reactMessage(String c, Message m, String emoji) =>
      _do('reactMessage', 'reactMessage:${m.id}:$emoji', () {});
  @override
  Future<void> editMessage(String c, Message m, String text) =>
      _do('editMessage', 'editMessage:${m.id}:$text', () {});
  @override
  Future<void> deleteMessage(String c, Message m) =>
      _do('deleteMessage', 'deleteMessage:${m.id}', () {});
  @override
  Future<void> markConversationRead(
    String conversationId, {
    List<Message> visible = const [],
  }) async => log.add('read');
  @override
  Future<void> setTyping(String conversationId, bool typing) async =>
      log.add('typing');
  @override
  Future<void> toggleMuteConversation(Conversation conversation) =>
      _do('muteChat', 'muteChat:${conversation.id}', () {});
  @override
  Future<void> togglePinMessage(Conversation c, Message m) =>
      _do('pinMessage', 'pinMessage:${m.id}', () {});

  @override
  Future<String> createGroup(String title, List<String> memberIds) async {
    await _do(
      'createGroup',
      'group:$title:$memberIds',
      () => chats.add(
        Conversation(
          id: 'g1',
          members: [_id, ...memberIds],
          title: title,
          isGroup: true,
          adminIds: [_id],
          lastAt: nowMs(),
        ),
      ),
    );
    return 'g1';
  }

  @override
  Future<void> updateGroup(
    Conversation group, {
    String? title,
    String? avatarB64,
  }) => _do('updateGroup', 'rename:$title', () {});
  @override
  Future<void> addGroupMember(Conversation group, CaveUser user) =>
      _do('addGroupMember', 'addMember:${user.id}', () {});
  @override
  Future<void> removeGroupMember(Conversation group, CaveUser user) =>
      _do('removeGroupMember', 'removeMember:${user.id}', () {});
  @override
  Future<void> setGroupAdmin(Conversation group, CaveUser user, bool admin) =>
      _do('setGroupAdmin', 'groupAdmin:${user.id}:$admin', () {});
  @override
  Future<void> leaveGroup(Conversation group) =>
      _do('leaveGroup', 'leave', () => chats.remove(group));
  @override
  Stream<List<GroupLogEntry>> groupLog(String conversationId) =>
      _watch('groupLog', () => [...?logOf[conversationId]]);
  @override
  Future<String> createGroupInvite(Conversation group) async {
    await _do(
      'groupInvite',
      'groupCode',
      () => groupCodes[group.id] = 'G7K2QX',
    );
    return 'G7K2QX';
  }

  @override
  Future<String?> groupInvite(String conversationId) async =>
      groupCodes[conversationId];
  @override
  Future<void> revokeGroupInvite(String conversationId) => _do(
    'groupInvite',
    'revokeGroupCode',
    () => groupCodes.remove(conversationId),
  );
  @override
  Future<String> joinGroup(String code) async => throw CaveError.groupCode;

  @override
  Stream<List<CaveNotification>> notifications() =>
      _watch('notifications', () => [...inbox]);
  @override
  Future<void> markNotificationsRead() => _do(
    'markNotificationsRead',
    'notificationsRead',
    () {
      for (final (i, n) in inbox.indexed.toList()) {
        inbox[i] = CaveNotification.fromMap(n.id, {...n.toMap(), 'read': true});
      }
    },
  );

  @override
  Future<String> startCall({
    required String calleeId,
    required bool video,
    required String offerSdp,
  }) async => 'call';
  @override
  Stream<CallDoc?> callStream(String callId) => _watch(
    'callStream',
    () => callList.where((c) => c.id == callId).firstOrNull,
  );
  @override
  Stream<List<CallDoc>> incomingCalls() => _watch(
    'incomingCalls',
    () => [
      for (final c in callList)
        if (c.calleeId == _me?.id && c.status == 'ringing') c,
    ],
  );
  @override
  Stream<List<CallDoc>> callHistory() =>
      _watch('callHistory', () => [...callList]);
  @override
  Future<void> updateCall(String callId, Map<String, dynamic> fields) =>
      _do('updateCall', 'call:$callId:${fields['status']}', () {
        final i = callList.indexWhere((c) => c.id == callId);
        if (i < 0) return;
        final c = callList[i];
        callList[i] = CallDoc(
          id: c.id,
          callerId: c.callerId,
          callerName: c.callerName,
          calleeId: c.calleeId,
          video: c.video,
          status: '${fields['status']}',
          createdAt: c.createdAt,
        );
      });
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
  ) => const Stream.empty();
}
