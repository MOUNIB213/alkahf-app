/// نماذج «الكهف». التواريخ تُحفظ ميلي ثانية منذ الحقبة في كل مكان
/// حتى يعمل الوضع المحلي وFirestore بنفس الشكل.

int _i(Object? v) => v is int ? v : (v is num ? v.toInt() : 0);
String _s(Object? v) => v?.toString() ?? '';
List<String> _ls(Object? v) =>
    v is List ? v.map((e) => e.toString()).toList() : <String>[];

class CaveUser {
  const CaveUser({
    required this.id,
    required this.name,
    required this.email,
    this.bio = '',
    this.avatarB64,
    this.role = 'member', // admin | member
    this.status = 'pending', // pending | approved | rejected
    this.lastSeen = 0,
    this.createdAt = 0,
  });
  final String id, name, email, bio, role, status;
  final String? avatarB64;
  final int lastSeen, createdAt;
  bool get isAdmin => role == 'admin';
  bool get isApproved => status == 'approved';
  bool get isOnline =>
      DateTime.now().millisecondsSinceEpoch - lastSeen < 2 * 60 * 1000;

  Map<String, dynamic> toMap() => {
    'name': name,
    'email': email,
    'bio': bio,
    'avatarB64': avatarB64,
    'role': role,
    'status': status,
    'lastSeen': lastSeen,
    'createdAt': createdAt,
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
  );
  CaveUser copyWith({
    String? name,
    String? bio,
    String? avatarB64,
    String? status,
    String? role,
    int? lastSeen,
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
  );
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
    this.commentCount = 0,
    this.createdAt = 0,
  });
  final String id, authorId, authorName, text;
  final String? authorAvatarB64, imageB64;
  final List<String> likes;
  final int commentCount, createdAt;
  Map<String, dynamic> toMap() => {
    'authorId': authorId,
    'authorName': authorName,
    'authorAvatarB64': authorAvatarB64,
    'text': text,
    'imageB64': imageB64,
    'likes': likes,
    'commentCount': commentCount,
    'createdAt': createdAt,
  };
  factory Post.fromMap(String id, Map<String, dynamic> m) => Post(
    id: id,
    authorId: _s(m['authorId']),
    authorName: _s(m['authorName']),
    authorAvatarB64: m['authorAvatarB64'] as String?,
    text: _s(m['text']),
    imageB64: m['imageB64'] as String?,
    likes: _ls(m['likes']),
    commentCount: _i(m['commentCount']),
    createdAt: _i(m['createdAt']),
  );
}

class CaveComment {
  const CaveComment({
    required this.id,
    required this.authorId,
    required this.authorName,
    this.authorAvatarB64,
    this.text = '',
    this.createdAt = 0,
  });
  final String id, authorId, authorName, text;
  final String? authorAvatarB64;
  final int createdAt;
  Map<String, dynamic> toMap() => {
    'authorId': authorId,
    'authorName': authorName,
    'authorAvatarB64': authorAvatarB64,
    'text': text,
    'createdAt': createdAt,
  };
  factory CaveComment.fromMap(String id, Map<String, dynamic> m) => CaveComment(
    id: id,
    authorId: _s(m['authorId']),
    authorName: _s(m['authorName']),
    authorAvatarB64: m['authorAvatarB64'] as String?,
    text: _s(m['text']),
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
    this.createdAt = 0,
  });
  final String id, authorId, authorName, caption;
  final String? authorAvatarB64, imageB64;
  final int createdAt;
  bool get isLive =>
      DateTime.now().millisecondsSinceEpoch - createdAt < 24 * 3600 * 1000;
  Map<String, dynamic> toMap() => {
    'authorId': authorId,
    'authorName': authorName,
    'authorAvatarB64': authorAvatarB64,
    'imageB64': imageB64,
    'caption': caption,
    'createdAt': createdAt,
  };
  factory Story.fromMap(String id, Map<String, dynamic> m) => Story(
    id: id,
    authorId: _s(m['authorId']),
    authorName: _s(m['authorName']),
    authorAvatarB64: m['authorAvatarB64'] as String?,
    imageB64: m['imageB64'] as String?,
    caption: _s(m['caption']),
    createdAt: _i(m['createdAt']),
  );
}

class Conversation {
  const Conversation({
    required this.id,
    required this.members,
    this.lastText = '',
    this.lastAt = 0,
    this.unread = const {},
  });
  final String id, lastText;
  final List<String> members;
  final int lastAt;
  final Map<String, int> unread;
  String otherId(String me) =>
      members.firstWhere((m) => m != me, orElse: () => me);
  Map<String, dynamic> toMap() => {
    'members': members,
    'lastText': lastText,
    'lastAt': lastAt,
    'unread': unread,
  };
  factory Conversation.fromMap(String id, Map<String, dynamic> m) =>
      Conversation(
        id: id,
        members: _ls(m['members']),
        lastText: _s(m['lastText']),
        lastAt: _i(m['lastAt']),
        unread: (m['unread'] is Map)
            ? (m['unread'] as Map).map((k, v) => MapEntry(k.toString(), _i(v)))
            : const {},
      );
}

class Message {
  const Message({
    required this.id,
    required this.senderId,
    this.text = '',
    this.imageB64,
    this.createdAt = 0,
  });
  final String id, senderId, text;
  final String? imageB64;
  final int createdAt;
  Map<String, dynamic> toMap() => {
    'senderId': senderId,
    'text': text,
    'imageB64': imageB64,
    'createdAt': createdAt,
  };
  factory Message.fromMap(String id, Map<String, dynamic> m) => Message(
    id: id,
    senderId: _s(m['senderId']),
    text: _s(m['text']),
    imageB64: m['imageB64'] as String?,
    createdAt: _i(m['createdAt']),
  );
}

class CaveNotification {
  const CaveNotification({
    required this.id,
    required this.toId,
    required this.fromName,
    required this.kind,
    this.text = '',
    this.read = false,
    this.createdAt = 0,
  });
  final String id, toId, fromName, kind, text;
  final bool read;
  final int createdAt;
  Map<String, dynamic> toMap() => {
    'toId': toId,
    'fromName': fromName,
    'kind': kind,
    'text': text,
    'read': read,
    'createdAt': createdAt,
  };
  factory CaveNotification.fromMap(String id, Map<String, dynamic> m) =>
      CaveNotification(
        id: id,
        toId: _s(m['toId']),
        fromName: _s(m['fromName']),
        kind: _s(m['kind']),
        text: _s(m['text']),
        read: m['read'] == true,
        createdAt: _i(m['createdAt']),
      );
}

class Invite {
  const Invite({required this.code, this.usedBy, this.createdAt = 0});
  final String code;
  final String? usedBy;
  final int createdAt;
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
    this.createdAt = 0,
  });
  final String id, callerId, callerName, calleeId, status;
  final bool video;
  final String? offerSdp, answerSdp;
  final int createdAt;
  factory CallDoc.fromMap(String id, Map<String, dynamic> m) => CallDoc(
    id: id,
    callerId: _s(m['callerId']),
    callerName: _s(m['callerName']),
    calleeId: _s(m['calleeId']),
    video: m['video'] != false,
    status: _s(m['status']).isEmpty ? 'ringing' : _s(m['status']),
    offerSdp: m['offerSdp'] as String?,
    answerSdp: m['answerSdp'] as String?,
    createdAt: _i(m['createdAt']),
  );
}
