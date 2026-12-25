// نماذج «الكهف». التواريخ تُحفظ ميلي ثانية منذ الحقبة في كل مكان
// حتى يعمل الوضع المحلي وFirestore بنفس الشكل.

int _i(Object? v) => v is int ? v : (v is num ? v.toInt() : 0);
String _s(Object? v) => v?.toString() ?? '';
List<String> _ls(Object? v) =>
    v is List ? v.map((e) => e.toString()).toList() : <String>[];
Map<String, String> _ms(Object? v) =>
    v is Map ? v.map((k, e) => MapEntry(k.toString(), e.toString())) : const {};
Map<String, int> _mi(Object? v) =>
    v is Map ? v.map((k, e) => MapEntry(k.toString(), _i(e))) : const {};

class CaveUser {
  const CaveUser({
    required this.id,
    required this.name,
    required this.email,
    this.bio = '',
    this.avatarB64,
    this.role = 'member', // admin | member
    this.status = 'pending', // pending|approved|rejected|suspended|banned
    this.lastSeen = 0,
    this.createdAt = 0,
    this.hidePresence = false,
    this.blockedIds = const [],
    this.mutedIds = const [],
    this.closeIds = const [],
    this.storyHiddenIds = const [],
    this.storyMutedIds = const [],
    this.pinnedConvIds = const [],
    this.fcmToken,
    this.sessionEpoch = 0,
  });
  final String id, name, email, bio, role, status;
  final String? avatarB64;
  final int lastSeen, createdAt, sessionEpoch;
  final bool hidePresence;
  final List<String> blockedIds, mutedIds;

  /// أصدقائي المقربون، ومن أخفي عنهم قصصي، ومن كتمت قصصهم. لا يراها غيري.
  final List<String> closeIds, storyHiddenIds, storyMutedIds, pinnedConvIds;
  final String? fcmToken;
  bool get isAdmin => role == 'admin';
  bool get isApproved => status == 'approved';
  bool get isOnline =>
      !hidePresence &&
      DateTime.now().millisecondsSinceEpoch - lastSeen < 5 * 60 * 1000;

  Map<String, dynamic> toMap() => {
    'name': name,
    'email': email,
    'bio': bio,
    'avatarB64': avatarB64,
    'role': role,
    'status': status,
    'lastSeen': lastSeen,
    'createdAt': createdAt,
    'hidePresence': hidePresence,
    'blockedIds': blockedIds,
    'mutedIds': mutedIds,
    'fcmToken': fcmToken,
    'sessionEpoch': sessionEpoch,
  };
  factory CaveUser.fromMap(String id, Map<String, dynamic> m) => CaveUser(
    id: id,
    name: _s(m['name']),
    email: _s(m['email']),
    bio: _s(m['bio']),
    avatarB64: m['avatarB64'] as String?,
    role: _s(m['role']).isEmpty ? 'member' : _s(m['role']),
    status: _s(m['status']).isEmpty ? 'pending' : _s(m['status']),
    lastSeen: _i(m['lastSeen']),
    createdAt: _i(m['createdAt']),
    hidePresence: m['hidePresence'] == true,
    blockedIds: _ls(m['blockedIds']),
    mutedIds: _ls(m['mutedIds']),
    closeIds: _ls(m['closeIds']),
    storyHiddenIds: _ls(m['storyHiddenIds']),
    storyMutedIds: _ls(m['storyMutedIds']),
    pinnedConvIds: _ls(m['pinnedConvIds']),
    fcmToken: m['fcmToken'] as String?,
    sessionEpoch: _i(m['sessionEpoch']),
  );
  CaveUser copyWith({
    String? name,
    String? bio,
    String? avatarB64,
    String? status,
    String? role,
    int? lastSeen,
    bool? hidePresence,
    List<String>? blockedIds,
    List<String>? mutedIds,
  }) => CaveUser(
    id: id,
    email: email,
    createdAt: createdAt,
    name: name ?? this.name,
    bio: bio ?? this.bio,
    avatarB64: avatarB64 ?? this.avatarB64,
    status: status ?? this.status,
    role: role ?? this.role,
    lastSeen: lastSeen ?? this.lastSeen,
    hidePresence: hidePresence ?? this.hidePresence,
    blockedIds: blockedIds ?? this.blockedIds,
    mutedIds: mutedIds ?? this.mutedIds,
    closeIds: closeIds,
    storyHiddenIds: storyHiddenIds,
    storyMutedIds: storyMutedIds,
    pinnedConvIds: pinnedConvIds,
    fcmToken: fcmToken,
    sessionEpoch: sessionEpoch,
  );
}

/// من يرى المنشور. ما عدا [all] يُحفظ في مجموعة منفصلة تفرض القواعد قائمتها.
enum PostAudience {
  all('all'),
  close('close'),
  custom('custom'),
  me('me');

  const PostAudience(this.key);
  final String key;
  static PostAudience of(Object? key) =>
      values.firstWhere((a) => a.key == key, orElse: () => PostAudience.all);
}

class Post {
  const Post({
    required this.id,
    required this.authorId,
    required this.authorName,
    this.authorAvatarB64,
    this.text = '',
    this.imageB64,
    this.likes = const [],
    this.savedBy = const [],
    this.mentions = const [],
    this.videoB64,
    this.commentCount = 0,
    this.createdAt = 0,
    this.editedAt = 0,
    this.reactions = const {},
    this.imageCount = 0,
    this.audience = PostAudience.all,
    this.visibleTo = const [],
  });
  final String id, authorId, authorName, text;
  final String? authorAvatarB64, imageB64, videoB64;
  final List<String> likes, savedBy, mentions;
  final int commentCount, createdAt, editedAt;

  /// رمز تفاعل كل عضو؛ إعجابات v4.1 بلا رمز وتُعرض ❤️.
  final Map<String, String> reactions;

  /// عدد صور الألبوم: الأولى [imageB64]، والبقية تُحمّل عند تصفحها.
  final int imageCount;
  final PostAudience audience;
  final List<String> visibleTo;
  bool get isRestricted => audience != PostAudience.all;
  int get albumSize => imageCount > 0 ? imageCount : (imageB64 == null ? 0 : 1);
  String? reactionOf(String userId) =>
      likes.contains(userId) ? (reactions[userId] ?? '❤️') : null;

  Post copyWith(Map<String, dynamic> changes) =>
      Post.fromMap(id, {...toMap(), 'editedAt': editedAt, ...changes});
  Map<String, dynamic> toMap() => {
    'authorId': authorId,
    'authorName': authorName,
    'authorAvatarB64': authorAvatarB64,
    'text': text,
    'imageB64': imageB64,
    'likes': likes,
    'savedBy': savedBy,
    'mentions': mentions,
    'videoB64': videoB64,
    'commentCount': commentCount,
    'createdAt': createdAt,
    'reactions': reactions,
    'imageCount': imageCount,
    'audience': audience.key,
    if (isRestricted) 'visibleTo': visibleTo,
  };
  factory Post.fromMap(String id, Map<String, dynamic> m) => Post(
    id: id,
    authorId: _s(m['authorId']),
    authorName: _s(m['authorName']),
    authorAvatarB64: m['authorAvatarB64'] as String?,
    text: _s(m['text']),
    imageB64: m['imageB64'] as String?,
    likes: _ls(m['likes']),
    savedBy: _ls(m['savedBy']),
    mentions: _ls(m['mentions']),
    videoB64: m['videoB64'] as String?,
    commentCount: _i(m['commentCount']),
    createdAt: _i(m['createdAt']),
    editedAt: _i(m['editedAt']),
    reactions: _ms(m['reactions']),
    imageCount: _i(m['imageCount']),
    audience: PostAudience.of(m['audience']),
    visibleTo: _ls(m['visibleTo']),
  );
}

class CaveComment {
  const CaveComment({
    required this.id,
    required this.authorId,
    required this.authorName,
    this.authorAvatarB64,
    this.text = '',
    this.parentId,
    this.createdAt = 0,
  });
  final String id, authorId, authorName, text;
  final String? parentId;
  final String? authorAvatarB64;
  final int createdAt;
  Map<String, dynamic> toMap() => {
    'authorId': authorId,
    'authorName': authorName,
    'authorAvatarB64': authorAvatarB64,
    'text': text,
    'parentId': parentId,
    'createdAt': createdAt,
  };
  factory CaveComment.fromMap(String id, Map<String, dynamic> m) => CaveComment(
    id: id,
    authorId: _s(m['authorId']),
    authorName: _s(m['authorName']),
    authorAvatarB64: m['authorAvatarB64'] as String?,
    text: _s(m['text']),
    parentId: m['parentId'] as String?,
    createdAt: _i(m['createdAt']),
  );
}

class Story {
  const Story({
    required this.id,
    required this.authorId,
    required this.authorName,
    this.authorAvatarB64,
    this.imageB64,
    this.caption = '',
    this.viewers = const [],
    this.visibleTo = const [],
    this.background = 0,
    this.viewCount = 0,
    this.createdAt = 0,
  });
  final String id, authorId, authorName, caption;
  final String? authorAvatarB64, imageB64;

  /// [viewers] من v4.1؛ المشاهدون الآن في [StoryView] ولا يراهم إلا صاحب القصة.
  final List<String> viewers, visibleTo;

  /// خلفية القصة النصية، و[viewCount] للأرشيف فقط.
  final int background, viewCount;
  final int createdAt;
  bool get isLive =>
      DateTime.now().millisecondsSinceEpoch - createdAt < 24 * 3600 * 1000;
  Map<String, dynamic> toMap() => {
    'authorId': authorId,
    'authorName': authorName,
    'authorAvatarB64': authorAvatarB64,
    'imageB64': imageB64,
    'caption': caption,
    'background': background,
    'viewers': viewers,
    'visibleTo': visibleTo,
    'createdAt': createdAt,
  };
  factory Story.fromMap(String id, Map<String, dynamic> m) => Story(
    id: id,
    authorId: _s(m['authorId']),
    authorName: _s(m['authorName']),
    authorAvatarB64: m['authorAvatarB64'] as String?,
    imageB64: m['imageB64'] as String?,
    caption: _s(m['caption']),
    viewers: _ls(m['viewers']),
    visibleTo: _ls(m['visibleTo']),
    background: _i(m['background']),
    viewCount: _i(m['viewCount']),
    createdAt: _i(m['createdAt']),
  );
}

class StoryView {
  const StoryView({required this.userId, this.at = 0, this.reaction = ''});
  final String userId, reaction;
  final int at;
}

class Conversation {
  const Conversation({
    required this.id,
    required this.members,
    this.lastText = '',
    this.lastAt = 0,
    this.unread = const {},
    this.title = '',
    this.avatarB64,
    this.isGroup = false,
    this.adminIds = const [],
    this.typing = const {},
    this.mutedBy = const [],
    this.pinnedIds = const [],
    this.removedIds = const [],
    this.delivered = const {},
    this.lastSenderId = '',
  });
  final String id, lastText, title, lastSenderId;
  final String? avatarB64;
  final bool isGroup;
  final List<String> members, adminIds, mutedBy, pinnedIds, removedIds;
  final int lastAt;

  /// [delivered]: وقت آخر رسالة وصلت فعلًا إلى تطبيق كل عضو.
  final Map<String, int> unread, typing, delivered;

  /// وصلت إلى كل الأعضاء الآخرين (التطبيق كان مفتوحًا لديهم أو فُتح بعدها).
  bool deliveredToAll(Message m) =>
      members.length > 1 &&
      members
          .where((id) => id != m.senderId)
          .every((id) => (delivered[id] ?? 0) >= m.createdAt);
  String otherId(String me) =>
      members.firstWhere((m) => m != me, orElse: () => me);
  Map<String, dynamic> toMap() => {
    'members': members,
    'lastText': lastText,
    'lastAt': lastAt,
    'unread': unread,
    'title': title,
    'avatarB64': avatarB64,
    'isGroup': isGroup,
    'adminIds': adminIds,
    'typing': typing,
    'mutedBy': mutedBy,
  };
  factory Conversation.fromMap(String id, Map<String, dynamic> m) =>
      Conversation(
        id: id,
        members: _ls(m['members']),
        lastText: _s(m['lastText']),
        lastAt: _i(m['lastAt']),
        unread: _mi(m['unread']),
        title: _s(m['title']),
        avatarB64: m['avatarB64'] as String?,
        isGroup: m['isGroup'] == true,
        adminIds: _ls(m['adminIds']),
        typing: _mi(m['typing']),
        mutedBy: _ls(m['mutedBy']),
        pinnedIds: _ls(m['pinnedIds']),
        removedIds: _ls(m['removedIds']),
        delivered: _mi(m['delivered']),
        lastSenderId: _s(m['lastSenderId']),
      );
}

/// سطر في سجل تغييرات المجموعة.
class GroupLogEntry {
  const GroupLogEntry({
    required this.actorName,
    required this.action,
    this.targetName = '',
    this.at = 0,
  });
  final String actorName, action, targetName;
  final int at;
}

/// بلاغ عن محتوى أو عضو. [excerpt] نص أرسله المبلّغ ولم يتحقق منه الخادم.
class Report {
  const Report({
    required this.id,
    required this.kind,
    required this.targetPath,
    required this.targetAuthorId,
    this.reporterName = '',
    this.targetAuthorName = '',
    this.reason = 'other',
    this.note = '',
    this.excerpt = '',
    this.status = 'open',
    this.at = 0,
  });
  final String id, kind, targetPath, targetAuthorId, reporterName;
  final String targetAuthorName, reason, note, excerpt, status;
  final int at;
  static const reasons = ['abuse', 'privacy', 'inappropriate', 'spam', 'other'];

  /// ما يستطيع المدير حذفه؛ الرسائل والحسابات ليست منه.
  bool get removable => const ['post', 'comment', 'story'].contains(kind);
}

enum MessageState { sending, sent, delivered, read, failed }

class Message {
  const Message({
    required this.id,
    required this.senderId,
    this.senderName = '',
    this.text = '',
    this.imageB64,
    this.kind = 'text', // text|image|voice|video|file|location
    this.mediaB64,
    this.fileName = '',
    this.durationMs = 0,
    this.lat,
    this.lng,
    this.replyToId,
    this.replyText = '',
    this.sharedPostId,
    this.reactions = const {},
    this.readBy = const [],
    this.editedAt = 0,
    this.deleted = false,
    this.createdAt = 0,
    this.pending = false,
    this.failed = false,
  });
  final String id, senderId, senderName, text, kind, fileName, replyText;
  final String? imageB64, mediaB64, replyToId, sharedPostId;
  final int durationMs, editedAt, createdAt;
  final double? lat, lng;
  final Map<String, String> reactions;
  final List<String> readBy;
  final bool deleted;

  /// حالة الجهاز فقط ولا تُحفظ في الخادم: لم يؤكد الخادم الرسالة بعد / رفضها.
  final bool pending, failed;
  MessageState get state => failed
      ? MessageState.failed
      : pending
      ? MessageState.sending
      : readBy.any((id) => id != senderId)
      ? MessageState.read
      : MessageState.sent;
  Map<String, dynamic> toMap() => {
    'senderId': senderId,
    'senderName': senderName,
    'text': text,
    'imageB64': imageB64,
    'kind': kind,
    'mediaB64': mediaB64,
    'fileName': fileName,
    'durationMs': durationMs,
    'lat': lat,
    'lng': lng,
    'replyToId': replyToId,
    'replyText': replyText,
    'sharedPostId': sharedPostId,
    'reactions': reactions,
    'readBy': readBy,
    'editedAt': editedAt,
    'deleted': deleted,
    'createdAt': createdAt,
  };
  factory Message.fromMap(
    String id,
    Map<String, dynamic> m, {
    bool pending = false,
    bool failed = false,
  }) => Message(
    id: id,
    senderId: _s(m['senderId']),
    senderName: _s(m['senderName']),
    text: _s(m['text']),
    imageB64: m['imageB64'] as String?,
    kind: _s(m['kind']).isEmpty ? 'text' : _s(m['kind']),
    mediaB64: m['mediaB64'] as String?,
    fileName: _s(m['fileName']),
    durationMs: _i(m['durationMs']),
    lat: (m['lat'] as num?)?.toDouble(),
    lng: (m['lng'] as num?)?.toDouble(),
    replyToId: m['replyToId'] as String?,
    replyText: _s(m['replyText']),
    sharedPostId: m['sharedPostId'] as String?,
    reactions: _ms(m['reactions']),
    readBy: _ls(m['readBy']),
    editedAt: _i(m['editedAt']),
    deleted: m['deleted'] == true,
    createdAt: _i(m['createdAt']),
    pending: pending,
    failed: failed,
  );
}

class CaveNotification {
  const CaveNotification({
    required this.id,
    required this.toId,
    required this.fromName,
    required this.kind,
    this.fromId = '',
    this.text = '',
    this.target = '',
    this.read = false,
    this.createdAt = 0,
  });
  final String id, toId, fromId, fromName, kind, text;

  /// مسار الوثيقة التي يفتحها؛ فارغ في الإشعارات القديمة.
  final String target;
  final bool read;
  final int createdAt;
  Map<String, dynamic> toMap() => {
    'toId': toId,
    'fromId': fromId,
    'fromName': fromName,
    'kind': kind,
    'text': text,
    'target': target,
    'read': read,
    'createdAt': createdAt,
  };
  factory CaveNotification.fromMap(String id, Map<String, dynamic> m) =>
      CaveNotification(
        id: id,
        toId: _s(m['toId']),
        fromId: _s(m['fromId']),
        fromName: _s(m['fromName']),
        kind: _s(m['kind']),
        text: _s(m['text']),
        target: _s(m['target']),
        read: m['read'] == true,
        createdAt: _i(m['createdAt']),
      );
}

class Invite {
  const Invite({
    required this.code,
    this.usedBy,
    this.createdAt = 0,
    this.maxUses = 1,
    this.uses = 0,
    this.expiresAt = 0,
    this.revoked = false,
  });
  final String code;
  final String? usedBy;

  /// [expiresAt] صفر = بلا انتهاء.
  final int createdAt, maxUses, uses, expiresAt;
  final bool revoked;
  bool get isExpired =>
      expiresAt > 0 && expiresAt <= DateTime.now().millisecondsSinceEpoch;
  bool get isUsable => !revoked && !isExpired && uses < maxUses;

  /// يقرأ أيضًا رموز v4.1 التي كانت تحمل usedBy فقط.
  factory Invite.fromMap(String code, Map<String, dynamic> m) => Invite(
    code: code,
    usedBy: m['usedBy'] as String?,
    createdAt: _i(m['createdAt']),
    maxUses: m['maxUses'] == null ? 1 : _i(m['maxUses']),
    uses: m['uses'] == null ? (m['usedBy'] == null ? 0 : 1) : _i(m['uses']),
    expiresAt: _i(m['expiresAt']),
    revoked: m['revoked'] == true,
  );
}

/// سطر في سجل قرارات الإدارة؛ لا يُعدّل ولا يُحذف (مفروض في القواعد).
class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.actorName,
    required this.targetName,
    required this.fromStatus,
    required this.toStatus,
    this.action = '',
    this.at = 0,
  });
  final String id, actorName, targetName, fromStatus, toStatus, action;
  final int at;
}

/// وثيقة إشارة مكالمة WebRTC في Firestore.
class CallDoc {
  const CallDoc({
    required this.id,
    required this.callerId,
    required this.callerName,
    required this.calleeId,
    this.video = true,
    this.status = 'ringing',
    this.offerSdp,
    this.answerSdp,
    this.participants = const [],
    this.endedAt = 0,
    this.createdAt = 0,
    this.acceptedAt = 0,
  });
  final String id, callerId, callerName, calleeId, status;
  final bool video;
  final String? offerSdp, answerSdp;
  final List<String> participants;
  final int endedAt, createdAt, acceptedAt;
  bool get isGroup => participants.length > 2;

  /// مدة المكالمة، أو null إن لم تُقبل أو لم يُسجَّل انتهاؤها.
  Duration? get duration => acceptedAt > 0 && endedAt > acceptedAt
      ? Duration(milliseconds: endedAt - acceptedAt)
      : null;
  factory CallDoc.fromMap(String id, Map<String, dynamic> m) => CallDoc(
    id: id,
    callerId: _s(m['callerId']),
    callerName: _s(m['callerName']),
    calleeId: _s(m['calleeId']),
    video: m['video'] != false,
    status: _s(m['status']).isEmpty ? 'ringing' : _s(m['status']),
    offerSdp: m['offerSdp'] as String?,
    answerSdp: m['answerSdp'] as String?,
    participants: _ls(m['participants']),
    endedAt: _i(m['endedAt']),
    acceptedAt: _i(m['acceptedAt']),
    createdAt: _i(m['createdAt']),
  );
}
