import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'backend.dart';
import 'config.dart';
import 'models.dart';

/// Firebase Spark (مجاني): Auth + Firestore فقط.
/// الصور تُضغط وتُحفظ base64 داخل الوثائق لأن Storage صار يتطلب Blaze
/// للمشاريع الجديدة؛ لدائرة أصدقاء صغيرة هذا مجاني تمامًا.
/// الحماية الحقيقية في firestore.rules (مرفقة) لا في الواجهة.
class FirebaseBackend implements CaveBackend {
  FirebaseBackend()
    : _auth = FirebaseAuth.instance,
      _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  CaveUser? _me;

  @override
  bool get isLocal => false;
  @override
  String get modeLabel => 'متصل — دائرتك الخاصة';
  @override
  CaveUser? get currentUser => _me;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _posts =>
      _db.collection('posts');

  @override
  Stream<CaveUser?> authState() {
    return _auth.authStateChanges().asyncExpand((user) {
      if (user == null) {
        _me = null;
        return Stream.value(null);
      }
      return _users.doc(user.uid).snapshots().map((doc) {
        if (!doc.exists) return null;
        _me = CaveUser.fromMap(doc.id, doc.data()!);
        return _me;
      });
    });
  }

  CaveUser get _requireMe {
    final me = _me;
    if (me == null) throw 'سجّل الدخول أولًا';
    return me;
  }

  /// إنشاء وثيقة المستخدم عند أول دخول: المدير معتمد فورًا،
  /// صاحب رمز دعوة صالح معتمد فورًا، والباقي بانتظار موافقة منيب.
  Future<void> _ensureUserDoc(
    User user,
    String name, {
    String inviteCode = '',
  }) async {
    final ref = _users.doc(user.uid);
    if ((await ref.get()).exists) return;
    var status = 'pending';
    var role = 'member';
    if (user.email == CaveConfig.adminEmail) {
      status = 'approved';
      role = 'admin';
    } else if (inviteCode.trim().isNotEmpty) {
      final invite = await _db
          .collection('invites')
          .doc(inviteCode.trim())
          .get();
      if (invite.exists && invite.data()?['usedBy'] == null) {
        status = 'approved';
        await invite.reference.update({'usedBy': user.uid});
      }
    }
    await ref.set(
      CaveUser(
        id: user.uid,
        name: name.trim().isEmpty ? 'صديق الكهف' : name.trim(),
        email: user.email ?? '',
        role: role,
        status: status,
        lastSeen: nowMs(),
        createdAt: nowMs(),
      ).toMap(),
    );
  }

  @override
  Future<void> signUp(
    String name,
    String email,
    String password, {
    String inviteCode = '',
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await _ensureUserDoc(cred.user!, name, inviteCode: inviteCode);
    if (!cred.user!.emailVerified) await cred.user!.sendEmailVerification();
  }

  @override
  Future<void> signIn(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await _ensureUserDoc(cred.user!, cred.user!.displayName ?? '');
    await touchPresence();
  }

  @override
  Future<void> signInGoogle({String inviteCode = ''}) async {
    final account = await GoogleSignIn().signIn();
    if (account == null) throw 'أُلغي دخول Google';
    final auth = await account.authentication;
    final cred = await _auth.signInWithCredential(
      GoogleAuthProvider.credential(
        accessToken: auth.accessToken,
        idToken: auth.idToken,
      ),
    );
    await _ensureUserDoc(
      cred.user!,
      account.displayName ?? '',
      inviteCode: inviteCode,
    );
    await touchPresence();
  }

  @override
  Future<void> signOut() async {
    await GoogleSignIn().signOut();
    await _auth.signOut();
    _me = null;
  }

  @override
  Future<void> touchPresence() async {
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      await _users.doc(uid).update({'lastSeen': nowMs()});
    }
  }

  @override
  Stream<List<CaveUser>> users() => _users
      .where('status', isEqualTo: 'approved')
      .snapshots()
      .map(
        (s) =>
            [for (final d in s.docs) CaveUser.fromMap(d.id, d.data())]
              ..sort((a, b) => a.name.compareTo(b.name)),
      );

  @override
  Stream<List<CaveUser>> pendingUsers() => _users
      .where('status', isEqualTo: 'pending')
      .snapshots()
      .map((s) => [for (final d in s.docs) CaveUser.fromMap(d.id, d.data())]);

  @override
  Future<void> setUserStatus(String userId, String status) =>
      _users.doc(userId).update({'status': status});

  @override
  Future<String> createInvite() async {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = Random.secure();
    final code = [for (var i = 0; i < 8; i++) chars[rnd.nextInt(chars.length)]]
        .join();
    await _db.collection('invites').doc(code).set({
      'createdBy': _requireMe.id,
      'usedBy': null,
      'createdAt': nowMs(),
    });
    return code;
  }

  @override
  Stream<List<Invite>> invites() => _db
      .collection('invites')
      .orderBy('createdAt', descending: true)
      .limit(30)
      .snapshots()
      .map(
        (s) => [
          for (final d in s.docs)
            Invite(
              code: d.id,
              usedBy: d.data()['usedBy'] as String?,
              createdAt: (d.data()['createdAt'] as num?)?.toInt() ?? 0,
            ),
        ],
      );

  @override
  Future<void> updateProfile({
    String? name,
    String? bio,
    String? avatarB64,
  }) async {
    guardImageSize(avatarB64);
    await _users.doc(_requireMe.id).update({
      if (name != null) 'name': name.trim(),
      if (bio != null) 'bio': bio.trim(),
      if (avatarB64 != null) 'avatarB64': avatarB64,
    });
  }

  @override
  Stream<List<Post>> posts() => _posts
      .orderBy('createdAt', descending: true)
      .limit(60)
      .snapshots()
      .map((s) => [for (final d in s.docs) Post.fromMap(d.id, d.data())]);

  @override
  Future<void> createPost(
    String text, {
    String? imageB64,
    String? videoB64,
  }) async {
    guardImageSize(imageB64);
    guardImageSize(videoB64);
    final me = _requireMe;
    await _posts.add(
      Post(
        id: '',
        authorId: me.id,
        authorName: me.name,
        authorAvatarB64: me.avatarB64,
        text: text.trim(),
        imageB64: imageB64,
        videoB64: videoB64,
        mentions: RegExp(r'@(\S+)')
            .allMatches(text)
            .map((m) => m.group(1)!)
            .toList(),
        createdAt: nowMs(),
      ).toMap(),
    );
  }

  @override
  Future<void> deletePost(String postId) => _posts.doc(postId).delete();

  Future<void> _notify(String toId, String kind, String text) async {
    final me = _requireMe;
    if (toId == me.id) return;
    await _db
        .collection('notifications')
        .add(
          CaveNotification(
            id: '',
            toId: toId,
            fromName: me.name,
            kind: kind,
            text: text,
            createdAt: nowMs(),
          ).toMap(),
        );
  }

  @override
  Future<void> toggleLike(Post post) async {
    final me = _requireMe;
    final liked = post.likes.contains(me.id);
    await _posts.doc(post.id).update({
      'likes': liked
          ? FieldValue.arrayRemove([me.id])
          : FieldValue.arrayUnion([me.id]),
    });
    if (!liked) await _notify(post.authorId, 'like', 'أعجب بمنشورك');
  }

  @override
  Stream<List<CaveComment>> comments(String postId) => _posts
      .doc(postId)
      .collection('comments')
      .orderBy('createdAt')
      .snapshots()
      .map(
        (s) => [for (final d in s.docs) CaveComment.fromMap(d.id, d.data())],
      );

  @override
  Future<void> addComment(Post post, String text, {String? parentId}) async {
    final me = _requireMe;
    await _posts
        .doc(post.id)
        .collection('comments')
        .add(
          CaveComment(
            id: '',
            authorId: me.id,
            authorName: me.name,
            authorAvatarB64: me.avatarB64,
            text: text.trim(),
            parentId: parentId,
            createdAt: nowMs(),
          ).toMap(),
        );
    await _posts.doc(post.id).update({'commentCount': FieldValue.increment(1)});
    await _notify(post.authorId, 'comment', 'علّق على منشورك');
  }

  @override
  Stream<List<Story>> stories() => _db
      .collection('stories')
      .where('createdAt', isGreaterThan: nowMs() - 24 * 3600 * 1000)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => [for (final d in s.docs) Story.fromMap(d.id, d.data())]);

  @override
  Future<void> addStory({String? imageB64, String caption = ''}) async {
    guardImageSize(imageB64);
    final me = _requireMe;
    await _db
        .collection('stories')
        .add(
          Story(
            id: '',
            authorId: me.id,
            authorName: me.name,
            authorAvatarB64: me.avatarB64,
            imageB64: imageB64,
            caption: caption.trim(),
            createdAt: nowMs(),
          ).toMap(),
        );
  }

  @override
  Stream<List<Conversation>> conversations() => _db
      .collection('conversations')
      .where('members', arrayContains: _requireMe.id)
      .snapshots()
      .map(
        (s) =>
            [for (final d in s.docs) Conversation.fromMap(d.id, d.data())]
              ..sort((a, b) => b.lastAt.compareTo(a.lastAt)),
      );

  @override
  Future<String> openConversation(String otherId) async {
    final me = _requireMe;
    final ids = [me.id, otherId]..sort();
    final id = ids.join('_');
    final ref = _db.collection('conversations').doc(id);
    if (!(await ref.get()).exists) {
      await ref.set(
        Conversation(
          id: id,
          members: ids,
          lastAt: nowMs(),
          unread: {me.id: 0, otherId: 0},
        ).toMap(),
      );
    }
    return id;
  }

  @override
  Stream<List<Message>> messages(String conversationId) => _db
      .collection('conversations')
      .doc(conversationId)
      .collection('messages')
      .orderBy('createdAt')
      .limit(200)
      .snapshots()
      .map((s) => [for (final d in s.docs) Message.fromMap(d.id, d.data())]);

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
  }) async {
    guardImageSize(imageB64);
    guardImageSize(mediaB64);
    final me = _requireMe;
    final ref = _db.collection('conversations').doc(conversationId);
    final conv = Conversation.fromMap(
      conversationId,
      (await ref.get()).data() ?? {},
    );
    if (!conv.members.contains(me.id)) throw 'لست عضوًا في هذه المحادثة';
    await ref
        .collection('messages')
        .add(
          Message(
            id: '',
            senderId: me.id,
            senderName: me.name,
            text: text.trim(),
            imageB64: imageB64,
            kind: kind,
            mediaB64: mediaB64,
            fileName: fileName,
            durationMs: durationMs,
            lat: lat,
            lng: lng,
            replyToId: replyTo?.id,
            replyText: replyTo?.displayText ?? '',
            readBy: [me.id],
            createdAt: nowMs(),
          ).toMap(),
        );
    final label = switch (kind) {
      'image' => 'صورة',
      'voice' => 'رسالة صوتية',
      'video' => 'فيديو',
      'file' => fileName.isEmpty ? 'ملف' : fileName,
      'location' => 'موقع',
      _ => text.trim(),
    };
    await ref.update({
      'lastText': label,
      'lastAt': nowMs(),
      for (final m in conv.members.where((m) => m != me.id))
        'unread.$m': FieldValue.increment(1),
      'typing.${me.id}': 0,
    });
    for (final m in conv.members.where(
      (m) => m != me.id && !me.mutedIds.contains(m),
    )) {
      await _notify(
        m,
        'message',
        conv.isGroup ? 'رسالة في ${conv.title}' : 'أرسل لك رسالة',
      );
    }
  }

  @override
  Future<void> markConversationRead(String conversationId) async {
    final me = _requireMe;
    final ref = _db.collection('conversations').doc(conversationId);
    await ref.update({'unread.${me.id}': 0});
    final snap = await ref
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .get();
    final batch = _db.batch();
    for (final d in snap.docs) {
      if (!(d.data()['readBy'] as List? ?? []).contains(me.id)) {
        batch.update(d.reference, {
          'readBy': FieldValue.arrayUnion([me.id]),
        });
      }
    }
    await batch.commit();
  }

  @override
  Stream<List<CaveNotification>> notifications() => _db
      .collection('notifications')
      .where('toId', isEqualTo: _requireMe.id)
      .snapshots()
      .map(
        (s) =>
            [for (final d in s.docs) CaveNotification.fromMap(d.id, d.data())]
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      );

  @override
  Future<void> markNotificationsRead() async {
    final snap = await _db
        .collection('notifications')
        .where('toId', isEqualTo: _requireMe.id)
        .where('read', isEqualTo: false)
        .get();
    final batch = _db.batch();
    for (final d in snap.docs) {
      batch.update(d.reference, {'read': true});
    }
    await batch.commit();
  }

  @override
  Future<String> startCall({
    required String calleeId,
    required bool video,
    required String offerSdp,
  }) async {
    final me = _requireMe;
    final ref = await _db.collection('calls').add({
      'callerId': me.id,
      'callerName': me.name,
      'calleeId': calleeId,
      'video': video,
      'status': 'ringing',
      'offerSdp': offerSdp,
      'answerSdp': null,
      'participants': [me.id, calleeId],
      'endedAt': 0,
      'createdAt': nowMs(),
    });
    await _notify(calleeId, 'call', video ? 'مكالمة فيديو' : 'مكالمة صوتية');
    return ref.id;
  }

  @override
  Stream<CallDoc?> callStream(String callId) => _db
      .collection('calls')
      .doc(callId)
      .snapshots()
      .map((d) => d.exists ? CallDoc.fromMap(d.id, d.data()!) : null);

  @override
  Stream<List<CallDoc>> incomingCalls() => _db
      .collection('calls')
      .where('calleeId', isEqualTo: _requireMe.id)
      .where('status', isEqualTo: 'ringing')
      .snapshots()
      .map(
        (s) =>
            [for (final d in s.docs) CallDoc.fromMap(d.id, d.data())]
                .where((c) => nowMs() - c.createdAt < 60000)
                .toList(),
      );

  @override
  Future<void> updateCall(String callId, Map<String, dynamic> fields) =>
      _db.collection('calls').doc(callId).update(fields);

  @override
  Future<void> addIceCandidate(
    String callId,
    String side,
    Map<String, dynamic> candidate,
  ) => _db.collection('calls').doc(callId).collection(side).add(candidate);

  @override
  Stream<List<Map<String, dynamic>>> iceCandidates(
    String callId,
    String side,
  ) => _db
      .collection('calls')
      .doc(callId)
      .collection(side)
      .snapshots()
      .map((s) => [for (final d in s.docs) d.data()]);

  // ---- v3: حسابات/خصوصية/تفاعلات/مجموعات/سجل ----
  @override
  Future<void> signOutAllDevices() async {
    // Firebase لا يبطل كل الجلسات من العميل؛ نرفع sessionEpoch ونخرج هنا،
    // والأجهزة الأخرى تتحقق منه عند الفتح عبر authState (انظر README).
    await _users.doc(_requireMe.id).update({
      'sessionEpoch': FieldValue.increment(1),
      'fcmToken': null,
    });
    await signOut();
  }

  @override
  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());
  @override
  Future<void> resendEmailVerification() async {
    final u = _auth.currentUser;
    if (u != null && !u.emailVerified) await u.sendEmailVerification();
  }

  @override
  Future<void> setHidePresence(bool hide) =>
      _users.doc(_requireMe.id).update({'hidePresence': hide});
  Future<void> _toggleList(String field, String id, List<String> cur) =>
      _users.doc(_requireMe.id).update({
        field: cur.contains(id)
            ? FieldValue.arrayRemove([id])
            : FieldValue.arrayUnion([id]),
      });
  @override
  Future<void> toggleBlock(String userId) =>
      _toggleList('blockedIds', userId, _requireMe.blockedIds);
  @override
  Future<void> toggleMuteUser(String userId) =>
      _toggleList('mutedIds', userId, _requireMe.mutedIds);
  @override
  Future<void> saveFcmToken(String token) =>
      _users.doc(_requireMe.id).update({'fcmToken': token});
  @override
  Future<void> toggleSavePost(Post post) => _posts.doc(post.id).update({
    'savedBy': post.savedBy.contains(_requireMe.id)
        ? FieldValue.arrayRemove([_requireMe.id])
        : FieldValue.arrayUnion([_requireMe.id]),
  });
  @override
  Future<void> viewStory(Story story) async {
    if (story.authorId == _requireMe.id) return;
    await _db.collection('stories').doc(story.id).update({
      'viewers': FieldValue.arrayUnion([_requireMe.id]),
    });
  }

  @override
  Future<String> createGroup(String title, List<String> memberIds) async {
    final me = _requireMe;
    final members = <String>{me.id, ...memberIds}.toList();
    final ref = await _db
        .collection('conversations')
        .add(
          Conversation(
            id: '',
            members: members,
            title: title.trim(),
            isGroup: true,
            adminIds: [me.id],
            lastAt: nowMs(),
            unread: {for (final m in members) m: 0},
          ).toMap(),
        );
    return ref.id;
  }

  @override
  Future<void> setTyping(String conversationId, bool typing) => _db
      .collection('conversations')
      .doc(conversationId)
      .update({'typing.${_requireMe.id}': typing ? nowMs() : 0});
  CollectionReference<Map<String, dynamic>> _msgs(String c) =>
      _db.collection('conversations').doc(c).collection('messages');
  @override
  Future<void> reactMessage(String c, Message m, String emoji) =>
      _msgs(c).doc(m.id).update({'reactions.${_requireMe.id}': emoji});
  @override
  Future<void> editMessage(String c, Message m, String text) async {
    if (m.senderId != _requireMe.id) throw 'تعدّل رسائلك فقط';
    await _msgs(c).doc(m.id).update({'text': text.trim(), 'editedAt': nowMs()});
  }

  @override
  Future<void> deleteMessage(String c, Message m) async {
    if (m.senderId != _requireMe.id && !_requireMe.isAdmin)
      throw 'تحذف رسائلك فقط';
    await _msgs(c).doc(m.id).update({
      'deleted': true,
      'text': '',
      'imageB64': null,
      'mediaB64': null,
    });
  }

  @override
  Stream<List<CallDoc>> callHistory() => _db
      .collection('calls')
      .where('participants', arrayContains: _requireMe.id)
      .snapshots()
      .map(
        (s) =>
            [for (final d in s.docs) CallDoc.fromMap(d.id, d.data())]
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      );
}
