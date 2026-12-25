import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../core/errors.dart';
import '../domain/models.dart';
import '../domain/session.dart';
import 'backend.dart';
import 'config.dart';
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
    _album.clear();
    _viewed.clear();
    _archived = false;
    _migrated = false;
    _opened = false;
    _note = null;
  }

  final _reopen = StreamController<void>.broadcast();

  @override
  Stream<Session> session() => _share(
    'auth',
    () => _switchMap(_auth.authStateChanges(), (user) {
      if (user?.uid != _me?.id) _resetSession();
      if (user == null) return Stream.value(const Session.signedOut());
      return _watchAccount(user);
    }),
  );

  @override
  void retrySession() => _reopen.add(null);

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

  /// وثيقة صاحب الجهاز، حيّة. حساب بلا وثيقة (رفضت القواعد القديمة كتابتها
  /// يوم التسجيل) تُنشأ وثيقته هنا عند كل فتح للتطبيق، لا عند تسجيل الدخول
  /// وحده: هذا ما كان يُبقي الصديق معلقًا دون أن يرى المدير طلبه.
  Stream<Session> _watchAccount(User user) {
    final email = user.email ?? '';
    StreamSubscription<void>? doc, again;
    late final StreamController<Session> out;
    void emit(Session s) {
      if (!out.isClosed) out.add(s);
    }

    void fail(Object e) {
      debugPrint('account: $e');
      final denied = e is FirebaseException && e.code == 'permission-denied';
      emit(Session.failed(denied ? CaveError.rulesOutdated : e, email: email));
    }

    void open() {
      // مرة لكل فتح: إن رفض الخادم الإنشاء تعود الوثيقة «مفقودة»، ولولا هذا
      // لأعدنا المحاولة بلا نهاية. إعادة المحاولة بيد صاحب الحساب.
      var asked = false;
      unawaited(doc?.cancel());
      doc =
          combineLatest(
            // التغيّر في metadata يميّز «غير موجودة على الخادم» عن «لا اتصال».
            _users.doc(user.uid).snapshots(includeMetadataChanges: true),
            _private(
              user.uid,
              'account',
            ).snapshots().map((d) => d.data() ?? const <String, dynamic>{}),
            const <String, dynamic>{},
            (d, private) => (d, private),
          ).listen((pair) {
            final (snap, private) = pair;
            final data = snap.data();
            if (data == null) {
              _me = null;
              if (asked) return;
              emit(Session.preparing(email: email));
              if (snap.metadata.isFromCache) return;
              asked = true;
              unawaited(_ensureUserDoc(user).catchError(fail));
              return;
            }
            _afterOpen(user, data);
            final me = _me = CaveUser.fromMap(snap.id, {
              ...data,
              ...private,
              'email': email,
            });
            emit(
              Session.ready(
                me,
                email: email,
                emailVerified: _auth.currentUser?.emailVerified ?? false,
                note: _note,
              ),
            );
          }, onError: fail);
    }

    out = StreamController<Session>(
      onListen: () {
        emit(Session.preparing(email: email));
        again = _reopen.stream.listen((_) => open());
        open();
      },
      onCancel: () async {
        await again?.cancel();
        await doc?.cancel();
      },
    );
    return out.stream;
  }

  bool _opened = false;

  /// أعمال مرة واحدة في الجلسة بعد أول قراءة ناجحة لوثيقتي.
  void _afterOpen(User user, Map<String, dynamic> data) {
    unawaited(
      _checkSession(
        user,
        data['sessionsValidAfter'],
      ).catchError((Object e) => debugPrint('session check: $e')),
    );
    unawaited(_migrateLegacy(user, data));
    if (data['status'] == 'approved' && !_archived) {
      _archived = true;
      unawaited(
        _archiveExpiredStories(user.uid)
            .catchError((Object e) => debugPrint('story archive: $e')),
      );
    }
    if (_opened) return;
    _opened = true;
    unawaited(
      _ensureContact(user).catchError((Object e) => debugPrint('contact: $e')),
    );
    if (_isOwner(user) &&
        (data['status'] != 'approved' || data['role'] != 'admin')) {
      unawaited(
        refreshAccount().catchError((Object e) => debugPrint('owner: $e')),
      );
    }
  }

  /// بريد طالب الانضمام هو ما يعرّف به المدير صاحبه؛ يُستكمل إن غاب.
  Future<void> _ensureContact(User user) async {
    final ref = _private(user.uid, 'contact');
    final email = user.email ?? '';
    if (email.isEmpty || (await ref.get()).data()?['email'] == email) return;
    await ref.set({'email': email});
  }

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

  bool _migrated = false, _archived = false;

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
    if (me == null) throw CaveError.signedOut;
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

  /// ما كتبه صاحب الحساب في نموذج التسجيل، حتى تُنشأ به وثيقته.
  ({String name, String code})? _draft;
  SessionNote? _note;
  Future<void>? _ensuring;

  /// نموذج التسجيل ومراقب الجلسة يصلان هنا معًا؛ العملية واحدة لكليهما.
  Future<void> _ensureUserDoc(User user) =>
      _ensuring ??= _createUserDoc(user).whenComplete(() => _ensuring = null);

  /// الاعتماد بدعوة يستهلكها في الدفعة نفسها، والقواعد هي التي تتحقق؛
  /// دعوة غير صالحة = طلب بانتظار الموافقة.
  Future<void> _createUserDoc(User user) async {
    final ref = _users.doc(user.uid);
    final draft = _draft;
    final code = (draft?.code ?? '').trim().toUpperCase();
    if ((await ref.get(const GetOptions(source: Source.server))).exists) {
      _draft = null;
      if (code.isNotEmpty) await redeemInvite(code);
      return;
    }
    final owner = _isOwner(user);
    final base = {
      'name': _cleanName(draft?.name ?? user.displayName ?? ''),
      'bio': '',
      'avatarB64': null,
      'role': owner ? 'admin' : 'member',
      'status': owner ? 'approved' : 'pending',
      'createdAt': nowMs(),
      'hidePresence': false,
    };
    SessionNote? note = draft == null ? SessionNote.requestRecreated : null;
    if (!owner && code.isNotEmpty) {
      try {
        if (!_codeShape.hasMatch(code)) throw CaveError.inviteFormat;
        await (_db.batch()
              ..set(ref, {...base, 'status': 'approved', 'inviteCode': code})
              ..update(
                _db.collection('invites').doc(code),
                _redeemUpdate(user.uid),
              ))
            .commit();
        _draft = null;
        return;
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied' && e.code != 'not-found') rethrow;
        note = SessionNote.inviteRejected;
      } on CaveError {
        note = SessionNote.inviteRejected;
      }
    }
    _note = owner ? null : note;
    await ref.set(base);
    _draft = null;
  }

  static final _codeShape = RegExp(r'^[A-Z0-9]{6,32}$');

  @override
  Future<void> redeemInvite(String code) async {
    final user = _auth.currentUser;
    if (user == null) throw CaveError.signedOut;
    final clean = code.trim().toUpperCase();
    if (!_codeShape.hasMatch(clean)) throw CaveError.inviteFormat;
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
        throw CaveError.inviteInvalid;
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
    retrySession();
  }

  @override
  bool get hasPassword =>
      _auth.currentUser?.providerData.any((p) => p.providerId == 'password') ??
      false;

  @override
  Future<void> changePassword(String current, String next) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) throw CaveError.signedOut;
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: user.email!, password: current),
    );
    await user.updatePassword(next);
  }

  @override
  Future<void> signUp(
    String name,
    String email,
    String password, {
    String inviteCode = '',
  }) async {
    _draft = (name: name, code: inviteCode);
    final UserCredential cred;
    try {
      cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } catch (_) {
      _draft = null;
      rethrow;
    }
    final user = cred.user!;
    // من هنا الحساب موجود: أي تعثر يظهر في شاشة الجلسة ومعه إعادة محاولة،
    // والاسم محفوظ في الحساب نفسه إن أُغلق التطبيق الآن.
    for (final step in [
      () => user.updateDisplayName(_cleanName(name)),
      () => _ensureUserDoc(user),
      () => user.emailVerified
          ? Future<void>.value()
          : user.sendEmailVerification(),
    ]) {
      try {
        await step();
      } catch (e) {
        debugPrint('signUp follow-up: $e');
      }
    }
  }

  @override
  Future<void> signIn(String email, String password) async {
    _draft = null;
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  @override
  Future<void> signInGoogle({String inviteCode = ''}) async {
    final account = await GoogleSignIn().signIn();
    if (account == null) throw CaveError.googleCancelled;
    _draft = (name: account.displayName ?? '', code: inviteCode);
    final auth = await account.authentication;
    final cred = await _auth.signInWithCredential(
      GoogleAuthProvider.credential(
        accessToken: auth.accessToken,
        idToken: auth.idToken,
      ),
    );
    // الاسم من Google يكفي لإنشاء الوثيقة، وأي تعثر آخر تعرضه شاشة الجلسة.
    try {
      await _ensureUserDoc(cred.user!);
    } on CaveError {
      rethrow;
    } catch (e) {
      debugPrint('google follow-up: $e');
    }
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
  Future<void> _moderate(
    String userId,
    String action, {
    String? status,
    String? role,
    Map<String, dynamic> extra = const {},
  }) async {
    final me = _requireMe;
    final log = _db.collection('auditLog').doc();
    await _db.runTransaction((tx) async {
      final ref = _users.doc(userId);
      final data = (await tx.get(ref)).data();
      if (data == null) throw CaveError.memberMissing;
      final from = (status: data['status'], role: data['role'] ?? 'member');
      final to = (status: status ?? from.status, role: role ?? from.role);
      if (extra.isEmpty && from == to) return;
      tx.update(ref, {
        'status': to.status,
        'role': to.role,
        'lastAuditId': log.id,
        ...extra,
      });
      tx.set(log, {
        'actorId': me.id,
        'actorName': me.name,
        'targetId': userId,
        'targetName': data['name'],
        'action': action,
        'fromStatus': from.status,
        'toStatus': to.status,
        'fromRole': from.role,
        'toRole': to.role,
        'at': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> setUserStatus(String userId, String status) =>
      _moderate(userId, status, status: status);

  @override
  Future<void> setUserRole(String userId, {required bool admin}) => _moderate(
    userId,
    admin ? 'promote' : 'demote',
    role: admin ? 'admin' : 'member',
  );

  @override
  Future<void> revokeSessions(CaveUser user) => _moderate(
    user.id,
    'revoke_sessions',
    extra: {'sessionsValidAfter': FieldValue.serverTimestamp()},
  );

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
                action: d.data()['action']?.toString() ?? '',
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
      'avatarB64': ?avatarB64,
    });
  }

  CollectionReference<Map<String, dynamic>> get _privatePosts =>
      _db.collection('privatePosts');
  DocumentReference<Map<String, dynamic>> _postRef(
    String id, {
    required bool restricted,
  }) => (restricted ? _privatePosts : _posts).doc(id);
  DocumentReference<Map<String, dynamic>> _refOf(Post p) =>
      _postRef(p.id, restricted: p.isRestricted);

  static List<Post> _toPosts(QuerySnapshot<Map<String, dynamic>> s) => [
    for (final d in s.docs) Post.fromMap(d.id, d.data()),
  ];
  static int _newest(Post a, Post b) => b.createdAt.compareTo(a.createdAt);

  /// معرّف يبدأ بزمن معكوس: الترتيب الافتراضي لـFirestore يعطي الأحدث أولًا
  /// مع array-contains دون فهرس مركّب. القواعد تتحقق من صدقه.
  static String contentIdAt(int createdAt, String tail) =>
      '${(9999999999999 - createdAt).toString().padLeft(13, '0')}$tail';

  @override
  String newContentId() => _posts.doc().id;

  Query<Map<String, dynamic>> get _sharedWithMe =>
      _privatePosts.where('visibleTo', arrayContains: _requireMe.id);

  /// العامة والخاصة المسموحة لي؛ القواعد ترفض أي استعلام أوسع.
  @override
  Stream<List<Post>> posts({int limit = 20}) => _share(
    'posts:$limit',
    () => combineLatest(
      _posts
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .snapshots()
          .map(_toPosts),
      _sharedWithMe.limit(limit).snapshots().map(_toPosts),
      const <Post>[],
      (public, private) =>
          ([...public, ...private]..sort(_newest)).take(limit).toList(),
    ),
  );

  @override
  Stream<Post?> post(String id, {bool restricted = false}) => _share(
    'post:$restricted:$id',
    () => _postRef(
      id,
      restricted: restricted,
    ).snapshots().map((d) => d.exists ? Post.fromMap(d.id, d.data()!) : null),
  );

  @override
  Stream<List<Post>> savedPosts() => _share('savedPosts', () {
    final id = _requireMe.id;
    return combineLatest(
      _posts.where('savedBy', arrayContains: id).snapshots().map(_toPosts),
      _sharedWithMe
          .limit(200)
          .snapshots()
          .map(
            (s) => _toPosts(s).where((p) => p.savedBy.contains(id)).toList(),
          ),
      const <Post>[],
      (public, private) => [...public, ...private]..sort(_newest),
    );
  });

  // صورة الكاتب لا تُنسخ في المنشور والتعليق والقصة: مع صورة المنشور كانت
  // تتجاوز 1MB فيُرفض، والواجهة تأخذها حيّة من وثيقة العضو.

  /// بلا إنترنت لا يكتمل commit أبدًا: ننتظر 15 ثانية ثم نتركه في الطابور.
  /// تعيد false إن بقي في الطابور، و[then] تعمل عند وصوله فعلًا.
  Future<bool> _commitOrQueue(WriteBatch batch, void Function() then) async {
    final done = batch.commit();
    try {
      await done.timeout(const Duration(seconds: 15));
      then();
      return true;
    } on TimeoutException {
      unawaited(done.then((_) => then(), onError: (Object _) {}));
      return false;
    }
  }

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
    if (moreImages.length > 5) throw CaveError.tooManyImages;
    [imageB64, videoB64, ...moreImages].forEach(guardImageSize);
    if (text.trim().length > 4000) throw CaveError.textTooLong;
    final me = _requireMe;
    final at = nowMs();
    final restricted = audience != PostAudience.all;
    final tail = postId ?? newContentId();
    final ref = _postRef(
      restricted ? contentIdAt(at, tail) : tail,
      restricted: restricted,
    );
    final allowed = <String>{
      me.id,
      if (audience == PostAudience.close) ...me.closeIds,
      if (audience == PostAudience.custom) ...visibleTo,
    };
    final post = Post(
      id: ref.id,
      authorId: me.id,
      authorName: me.name,
      text: text.trim(),
      imageB64: imageB64,
      videoB64: videoB64,
      imageCount: imageB64 == null ? 0 : 1 + moreImages.length,
      mentions: mentions,
      audience: audience,
      visibleTo: allowed.toList(),
      createdAt: at,
    );
    final batch = _db.batch()..set(ref, post.toMap());
    for (final (i, image) in moreImages.indexed) {
      batch.set(ref.collection('media').doc('${i + 1}'), {'imageB64': image});
    }
    return _commitOrQueue(batch, () => _notifyMentions(post, mentions));
  }

  void _notifyMentions(Post post, Iterable<String> ids) {
    for (final id in ids) {
      if (post.isRestricted && !post.visibleTo.contains(id)) continue;
      unawaited(
        _notify(id, 'mention', 'أشار إليك في منشور', target: _refOf(post).path),
      );
    }
  }

  @override
  Future<void> editPost(
    Post post,
    String text, {
    List<String> mentions = const [],
  }) async {
    if (text.trim().isEmpty && post.albumSize == 0) throw CaveError.emptyPost;
    await _commitOrQueue(
      _db.batch()..update(_refOf(post), {
        'text': text.trim(),
        'mentions': mentions,
        'editedAt': nowMs(),
      }),
      () => _notifyMentions(
        post,
        mentions.where((m) => !post.mentions.contains(m)),
      ),
    );
  }

  final _album = <String, Future<String?>>{};
  @override
  Future<String?> postImage(Post post, int index) {
    if (index == 0) return Future.value(post.imageB64);
    final key = '${post.id}/$index';
    return _album[key] ??= _refOf(post)
        .collection('media')
        .doc('$index')
        .get()
        .then((d) => d.data()?['imageB64'] as String?)
        .catchError((Object e) {
          _album.remove(key);
          throw e;
        });
  }

  /// يحذف التعليقات والصور ثم المنشور، فلا تبقى وثائق يتيمة.
  @override
  Future<void> deletePost(Post post) async {
    final ref = _refOf(post);
    final mine = post.authorId == _requireMe.id;
    // المدير لا يقرأ محتوى المنشور الخاص؛ حذفه يمنع الوصول إلى ما تحته.
    if (mine || !post.isRestricted) {
      final children = await Future.wait([
        ref.collection('comments').get(),
        ref.collection('media').get(),
      ]);
      await _deleteAll([
        for (final c in children)
          for (final d in c.docs) d.reference,
      ]);
    }
    await ref.delete();
  }

  Future<void> _deleteAll(
    List<DocumentReference<Map<String, dynamic>>> refs,
  ) async {
    for (var i = 0; i < refs.length; i += 8) {
      final batch = _db.batch();
      refs.skip(i).take(8).forEach(batch.delete);
      await batch.commit();
    }
  }

  @override
  Stream<Post?> pinnedPost() => _share(
    'pinned',
    () => _switchMap(_db.doc('settings/feed').snapshots(), (d) {
      final id = d.data()?['pinnedPostId'] as String?;
      return id == null ? Stream<Post?>.value(null) : post(id);
    }),
  );

  @override
  Future<void> pinPost(String? postId) => _db.doc('settings/feed').set({
    'pinnedPostId': postId,
    'by': _requireMe.id,
  });

  @override
  Future<void> sharePost(Post post, String conversationId) {
    if (post.isRestricted) throw CaveError.privatePost;
    final excerpt = post.text.length > 200
        ? '${post.text.substring(0, 200)}…'
        : post.text;
    return sendMessage(
      conversationId,
      'منشور ${post.authorName}${excerpt.isEmpty ? '' : ': $excerpt'}',
      kind: 'post',
      sharedPostId: post.id,
    );
  }

  /// أفضل جهد: فشل الإشعار (حظر أو شبكة) لا يُفشل العملية الأصلية.
  /// [target] مسار ما يفتحه الإشعار داخل التطبيق.
  Future<void> _notify(
    String toId,
    String kind,
    String text, {
    String target = '',
  }) async {
    final me = _requireMe;
    if (toId == me.id) return;
    final at = nowMs();
    try {
      await _db
          .collection('notifications')
          .doc(contentIdAt(at, newContentId()))
          .set(
            CaveNotification(
              id: '',
              toId: toId,
              fromId: me.id,
              fromName: me.name,
              kind: kind,
              text: text.length > 200 ? text.substring(0, 200) : text,
              target: target,
              createdAt: at,
            ).toMap(),
          );
    } on FirebaseException catch (e) {
      debugPrint('notify $kind skipped: ${e.code}');
    }
  }

  @override
  Future<void> toggleLike(Post post) =>
      reactPost(post, post.likes.contains(_requireMe.id) ? null : '❤️');

  @override
  Future<void> reactPost(Post post, String? emoji) async {
    final id = _requireMe.id;
    await _refOf(post).update({
      'likes': emoji == null
          ? FieldValue.arrayRemove([id])
          : FieldValue.arrayUnion([id]),
      'reactions.$id': emoji ?? FieldValue.delete(),
    });
    if (emoji != null && !post.likes.contains(id)) {
      unawaited(
        _notify(
          post.authorId,
          'like',
          'تفاعل $emoji مع منشورك',
          target: _refOf(post).path,
        ),
      );
    }
  }

  @override
  Stream<List<CaveComment>> comments(
    String postId, {
    bool restricted = false,
  }) => _share(
    'comments:$restricted:$postId',
    () => _postRef(postId, restricted: restricted)
        .collection('comments')
        .orderBy('createdAt')
        .snapshots()
        .map(
          (s) => [for (final d in s.docs) CaveComment.fromMap(d.id, d.data())],
        ),
  );

  @override
  Future<void> addComment(
    Post post,
    String text, {
    String? parentId,
    String? replyToUserId,
  }) async {
    if (text.trim().length > 2000) throw CaveError.textTooLong;
    final me = _requireMe;
    final ref = _refOf(post);
    final comment = ref.collection('comments').doc();
    // القواعد لا تحرّك العدّاد إلا مع تعليق يُنشأ أو يُحذف في الدفعة نفسها.
    final batch = _db.batch()
      ..set(
        comment,
        CaveComment(
          id: '',
          authorId: me.id,
          authorName: me.name,
          text: text.trim(),
          parentId: parentId,
          createdAt: nowMs(),
        ).toMap(),
      )
      ..update(ref, {
        'commentCount': FieldValue.increment(1),
        'lastCommentId': comment.id,
      });
    await _commitOrQueue(batch, () {
      unawaited(
        _notify(post.authorId, 'comment', 'علّق على منشورك', target: ref.path),
      );
      if (replyToUserId != null && replyToUserId != post.authorId) {
        unawaited(
          _notify(replyToUserId, 'reply', 'رد على تعليقك', target: ref.path),
        );
      }
    });
  }

  @override
  Future<void> deleteComment(Post post, CaveComment comment) =>
      _deleteComment(_refOf(post), comment.id);

  Future<void> _deleteComment(
    DocumentReference<Map<String, dynamic>> post,
    String id,
  ) =>
      (_db.batch()
            ..delete(post.collection('comments').doc(id))
            ..update(post, {
              'commentCount': FieldValue.increment(-1),
              'lastCommentId': id,
            }))
          .commit();

  @override
  Stream<List<Story>> stories() => _share(
    'stories',
    () => _db
        .collection('stories')
        .where('visibleTo', arrayContains: _requireMe.id)
        .limit(60)
        .snapshots()
        .map(
          (s) =>
              [for (final d in s.docs) Story.fromMap(d.id, d.data())]
                  .where((story) => story.isLive)
                  .toList(),
        ),
  );

  /// قائمة المشاهدين صريحة: كل الأعضاء ما عدا من أخفيتها عنهم أو حظرتهم.
  @override
  Future<void> addStory({
    String? imageB64,
    String caption = '',
    int background = 0,
  }) async {
    guardImageSize(imageB64);
    if (caption.trim().length > 500) throw CaveError.textTooLong;
    if (imageB64 == null && caption.trim().isEmpty) throw CaveError.emptyStory;
    final me = _requireMe;
    final hidden = {...me.storyHiddenIds, ...me.blockedIds};
    final audience = <String>{
      me.id,
      for (final u in await users().first)
        if (!hidden.contains(u.id)) u.id,
    };
    final at = nowMs();
    final ref = _db.collection('stories').doc(contentIdAt(at, newContentId()));
    await _commitOrQueue(
      _db.batch()..set(
        ref,
        Story(
          id: ref.id,
          authorId: me.id,
          authorName: me.name,
          imageB64: imageB64,
          caption: caption.trim(),
          background: background,
          visibleTo: audience.take(200).toList(),
          createdAt: at,
        ).toMap(),
      ),
      () {},
    );
  }

  DocumentReference<Map<String, dynamic>> _storyRef(String id) =>
      _db.collection('stories').doc(id);
  CollectionReference<Map<String, dynamic>> _archive(String uid) =>
      _users.doc(uid).collection('storyArchive');

  final _viewed = <String>{};
  @override
  Future<void> viewStory(Story story) async {
    final id = _requireMe.id;
    if (story.authorId == id || !_viewed.add(story.id)) return;
    final ref = _storyRef(story.id).collection('views').doc(id);
    if ((await ref.get()).exists) return;
    await ref.set({'at': nowMs(), 'reaction': ''});
  }

  @override
  Future<void> reactStory(Story story, String emoji) async {
    final id = _requireMe.id;
    final ref = _storyRef(story.id).collection('views').doc(id);
    (await ref.get()).exists
        ? await ref.update({'reaction': emoji})
        : await ref.set({'at': nowMs(), 'reaction': emoji});
    unawaited(
      _notify(
        story.authorId,
        'story',
        'تفاعل $emoji مع قصتك',
        target: 'stories/${story.id}',
      ),
    );
  }

  @override
  Future<void> replyStory(Story story, String text) async {
    final conv = await openConversation(story.authorId);
    await sendMessage(
      conv,
      text,
      replyTo: Message(
        id: story.id,
        senderId: story.authorId,
        text: story.caption.isEmpty ? 'قصتك' : 'قصتك: ${story.caption}',
      ),
    );
  }

  @override
  Stream<List<StoryView>> storyViews(Story story) => _share(
    'views:${story.id}',
    () => _storyRef(story.id)
        .collection('views')
        .snapshots()
        .map(
          (s) => [
            for (final d in s.docs)
              StoryView(
                userId: d.id,
                at: (d.data()['at'] as num?)?.toInt() ?? 0,
                reaction: d.data()['reaction']?.toString() ?? '',
              ),
          ]..sort((a, b) => b.at.compareTo(a.at)),
        ),
  );

  @override
  Future<void> deleteStory(Story story) async {
    final ref = _storyRef(story.id);
    if (story.authorId == _requireMe.id) {
      final views = await ref.collection('views').get();
      await _deleteAll([for (final d in views.docs) d.reference]);
    }
    await ref.delete();
  }

  /// لا خادم يحذف القصص المنتهية: جهاز صاحبها ينقلها إلى أرشيفه الخاص
  /// ويحذفها من المجموعة المشتركة عند فتح التطبيق.
  Future<void> _archiveExpiredStories(String uid) async {
    final mine = await _db
        .collection('stories')
        .where('authorId', isEqualTo: uid)
        .get();
    for (final d in mine.docs) {
      final story = Story.fromMap(d.id, d.data());
      if (story.isLive) continue;
      final views = await d.reference.collection('views').get();
      final archived = _archive(uid).doc(d.id);
      if (!(await archived.get()).exists) {
        await archived.set({
          'imageB64': story.imageB64,
          'caption': story.caption,
          'background': story.background,
          'createdAt': story.createdAt,
          'viewCount': views.size,
        });
      }
      await _deleteAll([for (final v in views.docs) v.reference]);
      await d.reference.delete();
    }
  }

  @override
  Stream<List<Story>> storyArchive() => _share('archive', () {
    final me = _requireMe;
    return _archive(me.id)
        .orderBy('createdAt', descending: true)
        .limit(60)
        .snapshots()
        .map(
          (s) => [
            for (final d in s.docs)
              Story.fromMap(d.id, {
                ...d.data(),
                'authorId': me.id,
                'authorName': me.name,
              }),
          ],
        );
  });

  @override
  Future<void> deleteArchivedStory(String id) =>
      _archive(_requireMe.id).doc(id).delete();

  @override
  Future<void> setPrivateList(String list, List<String> ids) => _private(
    _requireMe.id,
    'account',
  ).set({list: ids}, SetOptions(merge: true));

  // ---------- البلاغات والإدارة ----------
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
  }) async {
    String cap(String v) => v.length > 500 ? v.substring(0, 500) : v;
    final me = _requireMe;
    try {
      await _db.collection('reports').doc('${me.id}_$targetId').set({
        'reporterId': me.id,
        'reporterName': me.name,
        'kind': kind,
        'targetId': targetId,
        'targetPath': targetPath,
        'targetAuthorId': authorId,
        'targetAuthorName': authorName,
        'reason': reason,
        'note': cap(note.trim()),
        'excerpt': cap(excerpt),
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw CaveError.alreadyReported;
      rethrow;
    }
  }

  @override
  Stream<List<Report>> openReports() => _share(
    'reports',
    () => _db
        .collection('reports')
        .where('status', isEqualTo: 'open')
        .snapshots()
        .map((s) {
          String text(Object? v) => v?.toString() ?? '';
          return [
            for (final d in s.docs)
              Report(
                id: d.id,
                kind: text(d.data()['kind']),
                targetPath: text(d.data()['targetPath']),
                targetAuthorId: text(d.data()['targetAuthorId']),
                targetAuthorName: text(d.data()['targetAuthorName']),
                reporterName: text(d.data()['reporterName']),
                reason: text(d.data()['reason']),
                note: text(d.data()['note']),
                excerpt: text(d.data()['excerpt']),
                at:
                    (d.data()['createdAt'] as Timestamp?)
                        ?.millisecondsSinceEpoch ??
                    nowMs(),
              ),
          ]..sort((a, b) => b.at.compareTo(a.at));
        }),
  );

  @override
  Future<void> closeReport(Report report, {required bool removeContent}) async {
    final me = _requireMe;
    final log = _db.collection('auditLog').doc();
    final status = removeContent ? 'removed' : 'dismissed';
    final batch = _db.batch()
      ..update(_db.collection('reports').doc(report.id), {
        'status': status,
        'auditId': log.id,
      })
      ..set(log, {
        'actorId': me.id,
        'actorName': me.name,
        'targetId': report.id,
        'targetName': report.targetAuthorName,
        'action': 'report_$status',
        'fromStatus': 'open',
        'toStatus': status,
        'fromRole': '',
        'toRole': '',
        'at': FieldValue.serverTimestamp(),
      });
    if (removeContent) {
      // المسار من المبلّغ: نقبل الأشكال المعروفة فقط.
      final path = RegExp(
        r'^(posts|privatePosts|stories)/[A-Za-z0-9]+(/comments/[A-Za-z0-9]+)?$',
      );
      if (!path.hasMatch(report.targetPath)) throw CaveError.notAllowed;
      final parts = report.targetPath.split('/');
      if (parts.length == 2 && parts.first == 'posts') {
        final doc = await _posts.doc(parts[1]).get();
        if (doc.exists) await deletePost(Post.fromMap(doc.id, doc.data()!));
      } else if (parts.length == 4 && parts.first == 'posts') {
        final comment = await _db.doc(report.targetPath).get();
        if (comment.exists) {
          await _deleteComment(_posts.doc(parts[1]), parts[3]);
        }
      } else {
        batch.delete(_db.doc(report.targetPath));
      }
    }
    await batch.commit();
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
          _markDelivered(list);
          return list;
        }),
  );

  /// وصلت الرسالة إلى تطبيقي: كتابة واحدة لكل محادثة عند وصول جديد.
  void _markDelivered(List<Conversation> list) {
    final id = _requireMe.id;
    for (final c in list) {
      // الفردية فقط: في المجموعة تُعيد كل كتابة قراءة الوثيقة عند كل عضو.
      if (c.isGroup) continue;
      if (c.lastSenderId.isEmpty || c.lastSenderId == id) continue;
      if ((c.delivered[id] ?? 0) >= c.lastAt) continue;
      unawaited(
        _db
            .collection('conversations')
            .doc(c.id)
            .update({'delivered.$id': c.lastAt})
            .catchError((Object e) => debugPrint('delivered: $e')),
      );
    }
  }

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
    String? sharedPostId,
  }) async {
    guardImageSize(imageB64);
    guardImageSize(mediaB64);
    if (text.trim().length > 4000) throw CaveError.textTooLong;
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
        replyText: replyTo == null || replyTo.deleted ? '' : _preview(replyTo),
        sharedPostId: sharedPostId,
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
    'post' => 'شارك منشورًا',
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
    if (!conv.members.contains(me.id)) throw CaveError.notMember;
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
              if (conv.mutedBy.contains(id)) continue;
              await _notify(
                id,
                'message',
                conv.isGroup ? 'رسالة في ${conv.title}' : 'أرسل لك رسالة',
                target: ref.path,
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
        // المعرّف يبدأ بزمن معكوس: الأحدث أولًا، وقراءة محدودة من الحصة.
        .orderBy(FieldPath.documentId)
        .startAt(const ['7'])
        .limit(80)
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
    final at = nowMs();
    final ref = _db.collection('calls').doc(contentIdAt(at, newContentId()));
    await ref.set({
      'callerId': me.id,
      'callerName': me.name,
      'calleeId': calleeId,
      'video': video,
      'status': 'ringing',
      'offerSdp': offerSdp,
      'answerSdp': null,
      'participants': [me.id, calleeId],
      'endedAt': 0,
      'createdAt': at,
    });
    unawaited(
      _notify(
        calleeId,
        'call',
        video ? 'مكالمة فيديو' : 'مكالمة صوتية',
        target: ref.path,
      ),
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
  Future<void> toggleSavePost(Post post) => _refOf(post).update({
    'savedBy': post.savedBy.contains(_requireMe.id)
        ? FieldValue.arrayRemove([_requireMe.id])
        : FieldValue.arrayUnion([_requireMe.id]),
  });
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

  DocumentReference<Map<String, dynamic>> _conv(String id) =>
      _db.collection('conversations').doc(id);

  /// كل تغيير في المجموعة مع سطر في سجلها؛ القواعد ترفض أحدهما دون الآخر.
  Future<void> _changeGroup(
    String id,
    String action,
    Map<String, dynamic> changes, {
    String target = '',
    void Function(WriteBatch)? also,
  }) async {
    final me = _requireMe;
    final log = _conv(id).collection('log').doc();
    final batch = _db.batch();
    also?.call(batch);
    batch
      ..update(_conv(id), {...changes, 'lastLogId': log.id})
      ..set(log, {
        'actorId': me.id,
        'actorName': me.name,
        'action': action,
        'targetName': target,
        'at': FieldValue.serverTimestamp(),
      });
    await batch.commit();
  }

  @override
  Future<void> updateGroup(
    Conversation group, {
    String? title,
    String? avatarB64,
  }) async {
    guardImageSize(avatarB64);
    final name = title?.trim();
    if (name != null) {
      if (name.isEmpty || name.length > 80) throw CaveError.groupName;
      await _changeGroup(group.id, 'rename', {'title': name}, target: name);
    }
    if (avatarB64 != null) {
      await _changeGroup(group.id, 'avatar', {'avatarB64': avatarB64});
    }
  }

  @override
  Future<void> addGroupMember(Conversation group, CaveUser user) async {
    await _changeGroup(group.id, 'add', {
      'members': FieldValue.arrayUnion([user.id]),
      'removedIds': FieldValue.arrayRemove([user.id]),
    }, target: user.name);
    unawaited(
      _notify(
        user.id,
        'group',
        'أضافك إلى ${group.title}',
        target: 'conversations/${group.id}',
      ),
    );
  }

  @override
  Future<void> removeGroupMember(Conversation group, CaveUser user) =>
      _changeGroup(group.id, 'remove', {
        'members': FieldValue.arrayRemove([user.id]),
        'adminIds': FieldValue.arrayRemove([user.id]),
        'removedIds': FieldValue.arrayUnion([user.id]),
      }, target: user.name);

  @override
  Future<void> setGroupAdmin(Conversation group, CaveUser user, bool admin) =>
      _changeGroup(group.id, admin ? 'promote' : 'demote', {
        'adminIds': admin
            ? FieldValue.arrayUnion([user.id])
            : FieldValue.arrayRemove([user.id]),
      }, target: user.name);

  @override
  Future<void> leaveGroup(Conversation group) async {
    final id = _requireMe.id;
    final lastAdmin = group.adminIds.length == 1 && group.adminIds.first == id;
    if (lastAdmin && group.members.length > 1) {
      throw CaveError.onlyAdmin;
    }
    await _changeGroup(group.id, 'leave', {
      'members': FieldValue.arrayRemove([id]),
      'adminIds': FieldValue.arrayRemove([id]),
    });
  }

  @override
  Stream<List<GroupLogEntry>> groupLog(String conversationId) => _share(
    'groupLog:$conversationId',
    () => _conv(conversationId)
        .collection('log')
        .orderBy('at', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (s) => [
            for (final d in s.docs)
              GroupLogEntry(
                actorName: d.data()['actorName']?.toString() ?? '',
                action: d.data()['action']?.toString() ?? '',
                targetName: d.data()['targetName']?.toString() ?? '',
                at:
                    (d.data()['at'] as Timestamp?)?.millisecondsSinceEpoch ??
                    nowMs(),
              ),
          ],
        ),
  );

  static String _randomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = Random.secure();
    return [for (var i = 0; i < 12; i++) chars[rnd.nextInt(chars.length)]]
        .join();
  }

  DocumentReference<Map<String, dynamic>> _groupInvite(String convId) =>
      _conv(convId).collection('admin').doc('invite');

  @override
  Future<String> createGroupInvite(Conversation group) async {
    final code = _randomCode();
    await (_db.batch()
          ..set(_groupInvite(group.id), {
            'code': code,
            'expiresAt': nowMs() + const Duration(days: 7).inMilliseconds,
          })
          ..set(_db.collection('groupInvites').doc(code), {
            'conversationId': group.id,
            'title': group.title,
            'createdBy': _requireMe.id,
          }))
        .commit();
    return code;
  }

  @override
  Future<String?> groupInvite(String conversationId) async {
    final d = (await _groupInvite(conversationId).get()).data();
    if (d == null || ((d['expiresAt'] as num?) ?? 0) <= nowMs()) return null;
    return d['code'] as String?;
  }

  @override
  Future<void> revokeGroupInvite(String conversationId) =>
      _groupInvite(conversationId).delete();

  @override
  Future<String> joinGroup(String code) async {
    final clean = code.trim().toUpperCase();
    const invalid = CaveError.groupCode;
    if (!RegExp(r'^[A-Z0-9]{10,32}$').hasMatch(clean)) throw invalid;
    final d = await _db.collection('groupInvites').doc(clean).get();
    final id = d.data()?['conversationId'] as String?;
    if (id == null) throw invalid;
    if (_convCache.containsKey(id)) return id;
    final me = _requireMe;
    try {
      await _changeGroup(
        id,
        'join',
        {
          'members': FieldValue.arrayUnion([me.id]),
        },
        also: (b) =>
            b.set(_conv(id).collection('joins').doc(me.id), {'code': clean}),
      );
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw invalid;
      rethrow;
    }
    return id;
  }

  @override
  Future<void> toggleMuteConversation(Conversation conversation) {
    final id = _requireMe.id;
    return _conv(conversation.id).update({
      'mutedBy': conversation.mutedBy.contains(id)
          ? FieldValue.arrayRemove([id])
          : FieldValue.arrayUnion([id]),
    });
  }

  @override
  Future<void> togglePinMessage(
    Conversation conversation,
    Message message,
  ) async {
    final pinned = conversation.pinnedIds.contains(message.id);
    if (!pinned && conversation.pinnedIds.length >= 5) {
      throw CaveError.pinLimit;
    }
    await _conv(conversation.id).update({
      'pinnedIds': pinned
          ? FieldValue.arrayRemove([message.id])
          : FieldValue.arrayUnion([message.id]),
    });
  }

  @override
  Stream<Message?> message(String conversationId, String messageId) => _share(
    'message:$conversationId:$messageId',
    () =>
        _msgs(conversationId)
            .doc(messageId)
            .snapshots()
            .map((d) => d.exists ? Message.fromMap(d.id, d.data()!) : null),
  );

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
    if (m.senderId != _requireMe.id) throw CaveError.notAllowed;
    await _msgs(c).doc(m.id).update({'text': text.trim(), 'editedAt': nowMs()});
  }

  @override
  Future<void> deleteMessage(String c, Message m) async {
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
        .orderBy(FieldPath.documentId)
        .startAt(const ['7'])
        .limit(60)
        .snapshots()
        .map(
          (s) =>
              [for (final d in s.docs) CallDoc.fromMap(d.id, d.data())]
                ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        ),
  );
}
