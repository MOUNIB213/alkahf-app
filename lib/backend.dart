import 'models.dart';

/// واجهة البيانات الواحدة: Firebase الحقيقي متعدد المستخدمين،
/// أو الوضع المحلي للتجربة على جهاز واحد قبل إعداد Firebase.
/// كل القوائم Streams لحظية (Realtime) في الوضعين.
abstract class CaveBackend {
  bool get isLocal;
  String get modeLabel;
  CaveUser? get currentUser;
  Stream<CaveUser?> authState();

  Future<void> signIn(String email, String password);
  Future<void> signUp(
    String name,
    String email,
    String password, {
    String inviteCode = '',
  });
  Future<void> signInGoogle({String inviteCode = ''});
  Future<void> signOut();
  Future<void> touchPresence();

  Stream<List<CaveUser>> users();
  Stream<List<CaveUser>> pendingUsers();
  Future<void> setUserStatus(String userId, String status);
  Future<String> createInvite();
  Stream<List<Invite>> invites();
  Future<void> updateProfile({String? name, String? bio, String? avatarB64});

  Stream<List<Post>> posts();
  Future<void> createPost(String text, {String? imageB64});
  Future<void> deletePost(String postId);
  Future<void> toggleLike(Post post);
  Stream<List<CaveComment>> comments(String postId);
  Future<void> addComment(Post post, String text);

  Stream<List<Story>> stories();
  Future<void> addStory({String? imageB64, String caption = ''});

  Stream<List<Conversation>> conversations();
  Future<String> openConversation(String otherId);
  Stream<List<Message>> messages(String conversationId);
  Future<void> sendMessage(
    String conversationId,
    String text, {
    String? imageB64,
  });
  Future<void> markConversationRead(String conversationId);

  Stream<List<CaveNotification>> notifications();
  Future<void> markNotificationsRead();

  // إشارة مكالمات WebRTC
  Future<String> startCall({
    required String calleeId,
    required bool video,
    required String offerSdp,
  });
  Stream<CallDoc?> callStream(String callId);
  Stream<List<CallDoc>> incomingCalls();
  Future<void> updateCall(String callId, Map<String, dynamic> fields);
  Future<void> addIceCandidate(
    String callId,
    String side,
    Map<String, dynamic> candidate,
  );
  Stream<List<Map<String, dynamic>>> iceCandidates(String callId, String side);
}

int nowMs() => DateTime.now().millisecondsSinceEpoch;

/// حارس حجم الصور: وثيقة Firestore حدّها 1MB، نبقي الصورة تحت ~650KB نصيًا.
void guardImageSize(String? b64) {
  if (b64 != null && b64.length > 680000) {
    throw 'الصورة كبيرة جدًا، اختر صورة أصغر';
  }
}
