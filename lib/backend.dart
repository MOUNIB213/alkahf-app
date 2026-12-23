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
  Future<void> signOutAllDevices();
  Future<void> resetPassword(String email);
  Future<void> resendEmailVerification();

  /// بعد تأكيد البريد: يحدّث رمز الدخول ويعيد فحص صلاحية المالك.
  Future<void> refreshAccount();
  Future<void> redeemInvite(String code);
  Future<void> touchPresence();
  Future<void> setHidePresence(bool hide);
  Future<void> toggleBlock(String userId);
  Future<void> toggleMuteUser(String userId);
  Future<void> saveFcmToken(String token);

  Stream<List<CaveUser>> users();
  Stream<List<CaveUser>> pendingUsers();
  Future<void> setUserStatus(String userId, String status);
  Stream<List<CaveUser>> allMembers();
  Stream<List<AuditEntry>> auditLog();
  Future<String> contactEmail(String userId);
  Future<int> purgeLegacyPrivateFields();
  Future<String> createInvite({int maxUses = 1, Duration? validFor});
  Future<void> revokeInvite(String code);
  Stream<List<Invite>> invites();
  Future<void> updateProfile({String? name, String? bio, String? avatarB64});

  Stream<List<Post>> posts({int limit = 20});
  Stream<List<Post>> savedPosts();
  Future<void> createPost(String text, {String? imageB64, String? videoB64});
  Future<void> toggleSavePost(Post post);
  Future<void> deletePost(String postId);
  Future<void> toggleLike(Post post);
  Stream<List<CaveComment>> comments(String postId);
  Future<void> addComment(Post post, String text, {String? parentId});

  Stream<List<Story>> stories();
  Future<void> addStory({String? imageB64, String caption = ''});
  Future<void> viewStory(Story story);

  Stream<List<Conversation>> conversations();
  Future<String> openConversation(String otherId);
  Stream<List<Message>> messages(String conversationId, {int limit = 40});
  Future<String> createGroup(String title, List<String> memberIds);
  Future<void> setTyping(String conversationId, bool typing);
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
  });

  /// رسالة رفضها الخادم: أعد إرسالها بالمعرّف نفسه أو احذفها من الجهاز.
  Future<void> retryMessage(String conversationId, Message message);
  void discardFailedMessage(String conversationId, String messageId);
  Future<void> reactMessage(
    String conversationId,
    Message message,
    String emoji,
  );
  Future<void> editMessage(String conversationId, Message message, String text);
  Future<void> deleteMessage(String conversationId, Message message);
  Future<void> markConversationRead(
    String conversationId, {
    List<Message> visible = const [],
  });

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
  Stream<List<CallDoc>> callHistory();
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
