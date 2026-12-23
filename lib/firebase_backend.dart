import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'backend.dart';
import 'config.dart';
import 'models.dart';
import 'shared_stream.dart';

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

  CollectionReference<Map<String, dynamic>> get _presence =>
      _db.collection('presence');
  DocumentReference<Map<String, dynamic>> _private(String uid, String doc) =>
      _users.doc(uid).collection('private').doc(doc);

  // ---- بث مشترك: استعلام واحد لكل مفتاح مهما أعيد بناء الشاشات ----
  final _shared = <String, SharedStream<dynamic>>{};
  Stream<T> _share<T>(String key, Stream<T> Function() source) =>
      (_shared.putIfAbsent(
        key,
        () => SharedStream<T>(source),
      ) as SharedStream<T>).stream;

  void _resetSession() {
    _me = null;
    _shared.removeWhere((key, _) => key != 'auth');
    _convCache.clear();
    _failed.clear();
    _migrated = false;
  }

  @override
  Stream<CaveUser?> authState() => _share(
    'auth',
    () => _switchMap(_auth.authStateChanges(), (user) {
      if (user?.uid != _me?.id) _resetSession();
      if (user == null) return Stream.value(null);
      return _watchMe(user);
    }),
  );

  /// asyncExpand ينتظر نهاية البث السابق، وبث Firestore لا ينتهي؛
  /// لذلك كان الخروج أو تبديل الحساب لا يصل إلى الواجهة.
  static Stream<R> _switchMap<S, R>(
    Stream<S> source,
    Stream<R> Function(S) project,
  ) {
    StreamSubscription<S>? outer;
    StreamSubscription<R>? inner;
    late StreamController<R> out;
    out = StreamController<R>(
      onListen: () {
        outer = source.listen((v) {
          inner?.cancel();
          inner = project(v).listen(out.add, onError: out.addError);
        }, onError: out.addError);
      },
      onCancel: () async {
        await inner?.cancel();
        await outer?.cancel();
      },
    );
    return out.stream;
  }

  Stream<CaveUser?> _watchMe(User user) =>
      combineLatest<
        DocumentSnapshot<Map<String, dynamic>>,
        Map<String, dynamic>,
        CaveUser?
      >(
        _users.doc(user.uid).snapshots(),
        _private(user.uid, 'account').snapshots().map((d) => d.data() ?? {}),
        const {},
        (doc, private) {
          final data = doc.data();
          if (data == null) return null;
          _checkSession(user, data['sessionsValidAfter']);
          _migrateLegacy(user, data);
          return _me = CaveUser.fromMap(doc.id, {
            ...data,
            ...private,
            'email': user.email ?? '',
          });
        },
      );

  /// القواعد ترفض الجلسة الملغاة على الخادم؛ هنا نعيد المستخدم لشاشة الدخول.
  Future<void> _checkSession(User user, Object? validAfter) async {
    if (validAfter is! Timestamp) return;
    final authTime = (await user.getIdTokenResult()).authTime;
    if (authTime == null) return;
    if (authTime.millisecondsSinceEpoch + 999 <
            validAfter.millisecondsSinceEpoch &&
        _auth.currentUser?.uid == user.uid) {
      await signOut();
    }
  }

  bool _migrated = false;

  /// v4.1 حفظ البريد ورمز الإشعارات وقوائم الحظر في الوثيقة العامة؛
  /// ننقلها مرة واحدة إلى private ونحذفها من العام في دفعة واحدة.
  Future<void> _migrateLegacy(User user, Map<String, dynamic> data) async {
    const legacy = [
      'email',
      'fcmToken',
      'blockedIds',
      'mutedIds',
      'lastSeen',
      'sessionEpoch',
    ];
    final found = legacy.where(data.containsKey).toList();
    if (_migrated || found.isEmpty) return;
    _migrated = true;
    try {
      final batch = _db.batch()
        ..set(_private(user.uid, 'account'), {
          if (data['blockedIds'] is List) 'blockedIds': data['blockedIds'],
          if (data['mutedIds'] is List) 'mutedIds': data['mutedIds'],
          if (data['fcmToken'] is String) 'fcmToken': data['fcmToken'],
        }, SetOptions(merge: true))
        ..set(_private(user.uid, 'contact'), {'email': user.email ?? ''})
        ..update(_users.doc(user.uid), {
          for (final f in found) f: FieldValue.delete(),
        });
      await batch.commit();
    } catch (e) {
      debugPrint('legacy migration postponed: $e');
    }
  }

  CaveUser get _requireMe {
    final me = _me;
    if (me == null) throw 'سجّل الدخول أولًا';
    return me;
  }

  static String _cleanName(String name) {
    final n = name.trim();
    if (n.isEmpty) return 'صديق الكهف';
    return n.length > 60 ? n.substring(0, 60) : n;
  }

  static bool _isOwner(User user) =>
      user.email == CaveConfig.adminEmail && user.emailVerified;

  Map<String, dynamic> _redeemUpdate(String uid) => {
    'uses': FieldValue.increment(1),
    'redeemedBy': FieldValue.arrayUnion([uid]),
    'usedBy': uid,
  };

  /// إنشاء وثيقة المستخدم عند أول دخول. الاعتماد بدعوة يستهلكها في الدفعة
  /// نفسها، والقواعد هي التي تتحقق؛ دعوة غير صالحة = طلب بانتظار الموافقة.
  Future<void> _ensureUserDoc(
    User user,
    String name, {
    String inviteCode = '',
  }) async {
    final ref = _users.doc(user.uid);
    if ((await ref.get()).exists) {
      if (inviteCode.trim().isNotEmpty) await redeemInvite(inviteCode);
      return;
    }
    final owner = _isOwner(user);
    final base = {
      'name': _cleanName(name),
      'bio': '',
      'avatarB64': null,
      'role': owner ? 'admin' : 'member',
      'status': owner ? 'approved' : 'pending',
      'createdAt': nowMs(),
      'hidePresence': false,
    };
    final contact = _private(user.uid, 'contact');
    final code = inviteCode.trim().toUpperCase();
    if (!owner && RegExp(r'^[A-Z0-9]{6,32}$').hasMatch(code)) {
      try {
        final batch = _db.batch()
          ..set(ref, {...base, 'status': 'approved', 'inviteCode': code})
          ..update(
            _db.collection('invites').doc(code),
            _redeemUpdate(user.uid),
          );
        await batch.commit();
        await contact.set({'email': user.email ?? ''});
        return;
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied' && e.code != 'not-found') rethrow;
      }
    }
    await ref.set(base);
    await contact.set({'email': user.email ?? ''});
  }

  @override
  Future<void> redeemInvite(String code) async {
    final user = _auth.currentUser;
    if (user == null) throw 'سجّل الدخول أولًا';
    final clean = code.trim().toUpperCase();
    if (!RegExp(r'^[A-Z0-9]{6,32}$').hasMatch(clean)) {
      throw 'رمز الدعوة غير صحيح';
    }
    if ((await _users.doc(user.uid).get()).data()?['status'] != 'pending') {
      return;
    }
    try {
      final batch = _db.batch()
        ..update(_users.doc(user.uid), {
          'status': 'approved',
          'inviteCode': clean,
        })
        ..update(_db.collection('invites').doc(clean), _redeemUpdate(user.uid));
      await batch.commit();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied' || e.code == 'not-found') {
        throw 'رمز الدعوة غير صالح أو منتهٍ أو مستعمل';
      }
      rethrow;
    }
  }

  @override
  Future<void> refreshAccount() async {
    await _auth.currentUser?.reload();
    final user = _auth.currentUser;
    if (user == null) return;
    await user.getIdToken(true);
    if (_isOwner(user) && !(_me?.isAdmin ?? false)) {
      await _users.doc(user.uid).update({
        'status': 'approved',
        'role': 'admin',
      });
    }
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
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      // حتى لا تصل إشعارات هذا الحساب إلى الجهاز بعد الخروج.
      try {
        await Future.wait([
          _private(uid, 'account').update({'fcmToken': FieldValue.delete()}),
          _presence.doc(uid).delete(),
        ]).timeout(const Duration(seconds: 3));
      } catch (e) {
        debugPrint('signOut cleanup skipped: $e');
      }
    }
    try {
      await GoogleSignIn().signOut();
    } catch (e) {
      debugPrint('google signOut: $e');
    }
    await _auth.signOut();
    _resetSession();
  }

  @override
  Future<void> touchPresence() async {
    final me = _me;
    if (me == null || !me.isApproved || me.hidePresence) return;
    await _presence.doc(me.id).set({'lastSeen': nowMs()});
  }

  Stream<List<CaveUser>> _withPresence(Query<Map<String, dynamic>> query) =>
      combineLatest(
        query.snapshots(),
        _presence.snapshots().map(
          (s) => {
            for (final d in s.docs)
              d.id: (d.data()['lastSeen'] as num?)?.toInt() ?? 0,
          },
        ),
        const <String, int>{},
        (users, seen) => [
          for (final d in users.docs)
            CaveUser.fromMap(d.id, {
              ...d.data(),
              if (seen[d.id] != null) 'lastSeen': seen[d.id],
            }),
        ]..sort((a, b) => a.name.compareTo(b.name)),
      );

  @override
  Stream<List<CaveUser>> users() => _share(
    'users',
    () => _withPresence(_users.where('status', isEqualTo: 'approved')),
  );

  @override
  Stream<List<CaveUser>> allMembers() =>
      _share('allMembers', () => _withPresence(_users));

  @override
  Stream<List<CaveUser>> pendingUsers() => _share(
    'pending',
    () => _users
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((s) => [for (final d in s.docs) CaveUser.fromMap(d.id, d.data())]),
  );

  /// أعضاء لم يفتحوا v5 بعد: بريدهم ورمز إشعاراتهم ما زالا في الوثيقة العامة
  /// التي يقرؤها كل عضو. المدير يحذفهما دون انتظار دخولهم.
  @override
  Future<int> purgeLegacyPrivateFields() async {
    final me = _requireMe;
    final exposed = (await _users.get()).docs.where(
      (d) =>
          d.id != me.id &&
          (d.data().containsKey('email') || d.data().containsKey('fcmToken')),
    );
    for (final d in exposed) {
      await d.reference.update({
        'email': FieldValue.delete(),
        'fcmToken': FieldValue.delete(),
      });
    }
    return exposed.length;
  }

  @override
  Future<String> contactEmail(String userId) async =>
      (await _private(userId, 'contact').get()).data()?['email']?.toString() ??
      '';

  /// القرار وسجل التدقيق في معاملة واحدة؛ القواعد ترفض أحدهما دون الآخر.
  @override
  Future<void> setUserStatus(String userId, String status) async {
    final me = _requireMe;
    final log = _db.collection('auditLog').doc();
    await _db.runTransaction((tx) async {
      final ref = _users.doc(userId);
      final data = (await tx.get(ref)).data();
      if (data == null) throw 'العضو غير موجود';
      if (data['status'] == status) return;
      tx.update(ref, {'status': status, 'lastAuditId': log.id});
      tx.set(log, {
        'actorId': me.id,
        'actorName': me.name,
        'targetId': userId,
        'targetName': data['name'],
        'action': status,
        'fromStatus': data['status'],
        'toStatus': status,
        'fromRole': data['role'],
        'toRole': data['role'],
        'at': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Stream<List<AuditEntry>> auditLog() => _share(
    'audit',
    () => _db
        .collection('auditLog')
        .orderBy('at', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (s) => [
            for (final d in s.docs)
              AuditEntry(
                id: d.id,
                actorName: d.data()['actorName']?.toString() ?? '',
                targetName: d.data()['targetName']?.toString() ?? '',
                fromStatus: d.data()['fromStatus']?.toString() ?? '',
                toStatus: d.data()['toStatus']?.toString() ?? '',
                at:
                    (d.data()['at'] as Timestamp?)?.millisecondsSinceEpoch ??
                    nowMs(),
              ),
          ],
        ),
  );

  @override
  Future<String> createInvite({int maxUses = 1, Duration? validFor}) async {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = Random.secure();
    final code = [for (var i = 0; i < 10; i++) chars[rnd.nextInt(chars.length)]]
        .join();
    await _db.collection('invites').doc(code).set({
      'createdBy': _requireMe.id,
      'createdAt': nowMs(),
      'maxUses': maxUses,
      'uses': 0,
      'redeemedBy': <String>[],
      'usedBy': null,
      'revoked': false,
      'expiresAt': validFor == null ? 0 : nowMs() + validFor.inMilliseconds,
    });
    return code;
  }

  @override
  Future<void> revokeInvite(String code) =>
      _db.collection('invites').doc(code).update({'revoked': true});

  @override
  Stream<List<Invite>> invites() => _share(
    'invites',
    () => _db
        .collection('invites')
        .orderBy('createdAt', descending: true)
        .limit(30)
        .snapshots()
        .map((s) => [for (final d in s.docs) Invite.fromMap(d.id, d.data())]),
  );

  @override
  Future<void> updateProfile({
    String? name,
    String? bio,
    String? avatarB64,
  }) async {
    guardImageSize(avatarB64);
    await _users.doc(_requireMe.id).update({
      if (name != null) 'name': _cleanName(name),
      if (bio != null) 'bio': bio.trim(),
      if (avatarB64 != null) 'avatarB64': avatarB64,
    });
  }

  @override
  Stream<List<Post>> posts({int limit = 20}) => _share(
    'posts:$limit',
    () => _posts
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((s) => [for (final d in s.docs) Post.fromMap(d.id, d.data())]),
  );

  @override
  Stream<List<Post>> savedPosts() => _share(
    'savedPosts',
    () => _posts
        .where('savedBy', arrayContains: _requireMe.id)
        .snapshots()
        .map(
          (s) =>
              [for (final d in s.docs) Post.fromMap(d.id, d.data())]
                ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        ),
  );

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

  /// أفضل جهد: فشل الإشعار (حظر أو شبكة) لا يُفشل العملية الأصلية.
  Future<void> _notify(String toId, String kind, String text) async {
    final me = _requireMe;
    if (toId == me.id) return;
    try {
      await _db
          .collection('notifications')
          .add(
            CaveNotification(
              id: '',
              toId: toId,
              fromId: me.id,
              fromName: me.name,
              kind: kind,
              text: text.length > 200 ? text.substring(0, 200) : text,
              createdAt: nowMs(),
            ).toMap(),
          );
    } on FirebaseException catch (e) {
      debugPrint('notify $kind skipped: ${e.code}');
    }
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
  Stream<List<CaveComment>> comments(String postId) => _share(
    'comments:$postId',
    () => _posts
        .doc(postId)
        .collection('comments')
        .orderBy('createdAt')
        .snapshots()
        .map(
          (s) => [for (final d in s.docs) CaveComment.fromMap(d.id, d.data())],
        ),
  );

  @override
  Future<void> addComment(Post post, String text, {String? parentId}) async {
    final me = _requireMe;
    final ref = _posts.doc(post.id);
    // التعليق وعدّاده معًا: لا تعليق بلا عدّ ولا عدّ بلا تعليق.
    final batch = _db.batch()
      ..set(
        ref.collection('comments').doc(),
        CaveComment(
          id: '',
          authorId: me.id,
          authorName: me.name,
          authorAvatarB64: me.avatarB64,
          text: text.trim(),
          parentId: parentId,
          createdAt: nowMs(),
        ).toMap(),
      )
      ..update(ref, {'commentCount': FieldValue.increment(1)});
    await batch.commit();
    unawaited(_notify(post.authorId, 'comment', 'علّق على منشورك'));
  }

  @override
  Stream<List<Story>> stories() => _share(
    'stories',
    () => _db
        .collection('stories')
        .where('createdAt', isGreaterThan: nowMs() - 24 * 3600 * 1000)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (s) =>
              [for (final d in s.docs) Story.fromMap(d.id, d.data())]
                  .where((story) => story.isLive)
                  .toList(),
        ),
  );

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

  final _convCache = <String, Conversation>{};

  @override
  Stream<List<Conversation>> conversations() => _share(
    'conversations',
    () => _db
        .collection('conversations')
        .where('members', arrayContains: _requireMe.id)
        .snapshots()
        .map((s) {
          final list = [
            for (final d in s.docs) Conversation.fromMap(d.id, d.data()),
          ]..sort((a, b) => b.lastAt.compareTo(a.lastAt));
          _convCache
            ..clear()
            ..addEntries(list.map((c) => MapEntry(c.id, c)));
          return list;
        }),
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

  /// رسائل رفضها الخادم؛ تبقى ظاهرة على الجهاز ليعيد صاحبها الإرسال.
  final _failed = <String, Map<String, Message>>{};
  final _failedChanges = StreamController<String>.broadcast();

  void _setFailed(String convId, String id, Message? message) {
    final map = _failed.putIfAbsent(convId, () => {});
    message == null ? map.remove(id) : map[id] = message;
    _failedChanges.add(convId);
  }

  /// الأحدث أولًا في الاستعلام: v4.1 كان يطلب أقدم 200 رسالة، فتختفي كل
  /// رسالة بعدها. النتيجة مرتبة من الأقدم إلى الأحدث.
  @override
  Stream<List<Message>> messages(String conversationId, {int limit = 40}) =>
      _share(
        'messages:$conversationId:$limit',
        () => combineLatest(
          _msgs(conversationId)
              .orderBy('createdAt', descending: true)
              .limit(limit)
              .snapshots(includeMetadataChanges: true),
          _failedChanges.stream.where((id) => id == conversationId),
          conversationId,
          (snap, _) => <Message>[
            for (final d in snap.docs.reversed)
              Message.fromMap(
                d.id,
                d.data(),
                pending: d.metadata.hasPendingWrites,
              ),
            ...?_failed[conversationId]?.values,
          ],
        ),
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
  }) async {
    guardImageSize(imageB64);
    guardImageSize(mediaB64);
    if (text.trim().length > 4000)
      throw 'الرسالة طويلة جدًا (4000 حرف كحد أقصى)';
    final me = _requireMe;
    await _dispatch(
      conversationId,
      Message(
        // المعرّف من الجهاز: إعادة الإرسال تكتب الوثيقة نفسها فلا تتكرر.
        id: _msgs(conversationId).doc().id,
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
      ),
    );
  }

  static String _preview(Message m) => switch (m.kind) {
    'image' => 'صورة',
    'voice' => 'رسالة صوتية',
    'video' => 'فيديو',
    'file' => m.fileName.isEmpty ? 'ملف' : m.fileName,
    'location' => 'موقع',
    _ => m.text.length > 200 ? m.text.substring(0, 200) : m.text,
  };

  /// يضع الرسالة في طابور Firestore المحفوظ على الجهاز ويعود فورًا:
  /// بلا إنترنت تبقى «جارٍ الإرسال» وتُرسل تلقائيًا عند عودته.
  Future<void> _dispatch(String convId, Message m) async {
    final me = _requireMe;
    final ref = _db.collection('conversations').doc(convId);
    final conv =
        _convCache[convId] ??
        Conversation.fromMap(convId, (await ref.get()).data() ?? {});
    if (!conv.members.contains(me.id)) throw 'لست عضوًا في هذه المحادثة';
    final others = conv.members.where((id) => id != me.id).toList();
    final batch = _db.batch()
      ..set(ref.collection('messages').doc(m.id), m.toMap())
      ..update(ref, {
        'lastText': _preview(m),
        'lastAt': m.createdAt,
        'lastSenderId': me.id,
        for (final id in others) 'unread.$id': FieldValue.increment(1),
        'typing.${me.id}': 0,
      });
    unawaited(
      batch
          .commit()
          .then((_) async {
            for (final id in others) {
              await _notify(
                id,
                'message',
                conv.isGroup ? 'رسالة في ${conv.title}' : 'أرسل لك رسالة',
              );
            }
          })
          .catchError((Object e) {
            debugPrint('message rejected: $e');
            // قد يكون المستخدم خرج أو بدّل الحساب قبل وصول الرد.
            if (_me?.id != me.id) return;
            _setFailed(
              convId,
              m.id,
              Message.fromMap(m.id, m.toMap(), failed: true),
            );
          }),
    );
  }

  @override
  Future<void> retryMessage(String conversationId, Message message) async {
    _setFailed(conversationId, message.id, null);
    await _dispatch(
      conversationId,
      Message.fromMap(message.id, {...message.toMap(), 'createdAt': nowMs()}),
    );
  }

  @override
  void discardFailedMessage(String conversationId, String messageId) =>
      _setFailed(conversationId, messageId, null);

  @override
  Future<void> markConversationRead(
    String conversationId, {
    List<Message> visible = const [],
  }) async {
    final me = _requireMe;
    final fresh = [
      for (final m in visible)
        if (m.senderId != me.id && !m.readBy.contains(me.id))
          _msgs(conversationId).doc(m.id),
    ];
    await Future.wait([
      _db.collection('conversations').doc(conversationId).update({
        'unread.${me.id}': 0,
      }),
      _updateAll(fresh, {
        'readBy': FieldValue.arrayUnion([me.id]),
      }),
    ]);
  }

  /// القواعد محدودة بعشرين قراءة تحقق لكل دفعة؛ الدفعات الصغيرة لا تبلغها.
  Future<void> _updateAll(
    List<DocumentReference<Map<String, dynamic>>> refs,
    Map<String, dynamic> fields,
  ) async {
    for (var i = 0; i < refs.length; i += 8) {
      final batch = _db.batch();
      for (final ref in refs.skip(i).take(8)) {
        batch.update(ref, fields);
      }
      await batch.commit();
    }
  }

  @override
  Stream<List<CaveNotification>> notifications() => _share(
    'notifications',
    () => _db
        .collection('notifications')
        .where('toId', isEqualTo: _requireMe.id)
        .snapshots()
        .map(
          (s) =>
              [for (final d in s.docs) CaveNotification.fromMap(d.id, d.data())]
                  .where(
                    (n) =>
                        !(_me?.mutedIds.contains(n.fromId) ?? false) &&
                        !(_me?.blockedIds.contains(n.fromId) ?? false),
                  )
                  .toList()
                ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        ),
  );

  @override
  Future<void> markNotificationsRead() async {
    final snap = await _db
        .collection('notifications')
        .where('toId', isEqualTo: _requireMe.id)
        .where('read', isEqualTo: false)
        .get();
    await _updateAll([for (final d in snap.docs) d.reference], {'read': true});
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
    unawaited(
      _notify(calleeId, 'call', video ? 'مكالمة فيديو' : 'مكالمة صوتية'),
    );
    return ref.id;
  }

  @override
  Stream<CallDoc?> callStream(String callId) => _db
      .collection('calls')
      .doc(callId)
      .snapshots()
      .map((d) => d.exists ? CallDoc.fromMap(d.id, d.data()!) : null);

  @override
  Stream<List<CallDoc>> incomingCalls() => _share(
    'incoming',
    () => _db
        .collection('calls')
        .where('calleeId', isEqualTo: _requireMe.id)
        .where('status', isEqualTo: 'ringing')
        .snapshots()
        .map(
          (s) =>
              [for (final d in s.docs) CallDoc.fromMap(d.id, d.data())]
                  .where((c) => nowMs() - c.createdAt < 60000)
                  .toList(),
        ),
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
    // القواعد ترفض كل رمز دخول أقدم من هذا الطابع، فتتوقف الأجهزة الأخرى
    // عن القراءة فورًا، ثم يعيدها _checkSession إلى شاشة الدخول.
    await _users.doc(_requireMe.id).update({
      'sessionsValidAfter': FieldValue.serverTimestamp(),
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
  Future<void> setHidePresence(bool hide) async {
    final id = _requireMe.id;
    await _users.doc(id).update({'hidePresence': hide});
    if (hide) await _presence.doc(id).delete();
  }

  Future<void> _toggleList(String field, String id, List<String> cur) =>
      _private(_requireMe.id, 'account').set({
        field: cur.contains(id)
            ? FieldValue.arrayRemove([id])
            : FieldValue.arrayUnion([id]),
      }, SetOptions(merge: true));
  @override
  Future<void> toggleBlock(String userId) =>
      _toggleList('blockedIds', userId, _requireMe.blockedIds);
  @override
  Future<void> toggleMuteUser(String userId) =>
      _toggleList('mutedIds', userId, _requireMe.mutedIds);
  @override
  Future<void> saveFcmToken(String token) => _private(
    _requireMe.id,
    'account',
  ).set({'fcmToken': token}, SetOptions(merge: true));
  @override
  Future<void> toggleSavePost(Post post) => _posts.doc(post.id).update({
    'savedBy': post.savedBy.contains(_requireMe.id)
        ? FieldValue.arrayRemove([_requireMe.id])
        : FieldValue.arrayUnion([_requireMe.id]),
  });
  @override
  Future<void> viewStory(Story story) async {
    final id = _requireMe.id;
    if (story.authorId == id || story.viewers.contains(id)) return;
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
    if (m.senderId != _requireMe.id) throw 'تحذف رسائلك فقط';
    await _msgs(c).doc(m.id).update({
      'deleted': true,
      'text': '',
      'imageB64': null,
      'mediaB64': null,
      'lat': null,
      'lng': null,
      'fileName': '',
      'replyText': '',
    });
  }

  @override
  Stream<List<CallDoc>> callHistory() => _share(
    'callHistory',
    () => _db
        .collection('calls')
        .where('participants', arrayContains: _requireMe.id)
        .snapshots()
        .map(
          (s) =>
              [for (final d in s.docs) CallDoc.fromMap(d.id, d.data())]
                ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        ),
  );
}
