import '../core/errors.dart';
import '../domain/models.dart';
import '../domain/session.dart';

/// واجهة البيانات الواحدة. كل قراءة بث حي، وكل فشل [CaveError] أو استثناء
/// Firebase يترجمه core/errors.dart. لا شاشة تستورد Firestore مباشرة.
abstract class CaveBackend {
  CaveUser? get currentUser;

  Stream<Session> session();

  /// يعيد فتح وثيقتي، وينشئها إن كانت مفقودة.
  void retrySession();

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

  /// false لمن دخل بحساب Google وحده.
  bool get hasPassword;
  Future<void> changePassword(String current, String next);
  Future<void> touchPresence();
  Future<void> setHidePresence(bool hide);
  Future<void> toggleBlock(String userId);
  Future<void> toggleMuteUser(String userId);
  Future<void> saveFcmToken(String token);

  Stream<List<CaveUser>> users();
  Stream<List<CaveUser>> pendingUsers();
  Future<void> setUserStatus(String userId, String status);
  Future<void> setUserRole(String userId, {required bool admin});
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
  Stream<Post?> post(String id, {bool restricted = false});

  /// تعيد false إن حُفظ المنشور على الجهاز وسيُرسل عند عودة الإنترنت.
  /// [postId] ثابت لكل مسودة، فإعادة المحاولة لا تنشر مرتين.
  Future<bool> createPost(
    String text, {
    String? imageB64,
    String? videoB64,
    List<String> moreImages = const [],
    PostAudience audience = PostAudience.all,
    List<String> visibleTo = const [],
    List<String> mentions = const [],
    String? postId,
  });
  String newContentId();
  Future<void> editPost(Post post, String text, {List<String> mentions});

  /// [index] من 1؛ الصورة 0 داخل المنشور نفسه.
  Future<String?> postImage(Post post, int index);

  /// null يزيل تفاعلي.
  Future<void> reactPost(Post post, String? emoji);
  Stream<Post?> pinnedPost();
  Future<void> pinPost(String? postId);
  Future<void> sharePost(Post post, String conversationId);
  Future<void> toggleSavePost(Post post);
  Future<void> deletePost(Post post);
  Future<void> toggleLike(Post post);
  Stream<List<CaveComment>> comments(String postId, {bool restricted = false});
  Future<void> deleteComment(Post post, CaveComment comment);
  Future<void> addComment(
    Post post,
    String text, {
    String? parentId,
    String? replyToUserId,
  });

  Stream<List<Story>> stories();
  Future<void> addStory({
    String? imageB64,
    String caption = '',
    int background = 0,
  });
  Future<void> viewStory(Story story);
  Future<void> reactStory(Story story, String emoji);
  Future<void> replyStory(Story story, String text);
  Stream<List<StoryView>> storyViews(Story story);
  Future<void> deleteStory(Story story);
  Stream<List<Story>> storyArchive();
  Future<void> deleteArchivedStory(String id);

  /// [list]: closeIds | storyHiddenIds | storyMutedIds | pinnedConvIds
  Future<void> setPrivateList(String list, List<String> ids);

  Future<void> report({
    required String kind,
    required String targetId,
    required String targetPath,
    required String authorId,
    required String authorName,
    required String reason,
    String note = '',
    String excerpt = '',
  });
  Stream<List<Report>> openReports();
  Future<void> closeReport(Report report, {required bool removeContent});
  Future<void> revokeSessions(CaveUser user);

  Stream<List<Conversation>> conversations();
  Future<String> openConversation(String otherId);
  Stream<List<Message>> messages(String conversationId, {int limit = 40});
  Future<String> createGroup(String title, List<String> memberIds);
  Future<void> updateGroup(
    Conversation group, {
    String? title,
    String? avatarB64,
  });
  Future<void> addGroupMember(Conversation group, CaveUser user);
  Future<void> removeGroupMember(Conversation group, CaveUser user);
  Future<void> setGroupAdmin(Conversation group, CaveUser user, bool admin);
  Future<void> leaveGroup(Conversation group);
  Stream<List<GroupLogEntry>> groupLog(String conversationId);

  /// رمز انضمام جديد يلغي السابق، صالح أسبوعًا. null من [groupInvite] = لا رمز.
  Future<String> createGroupInvite(Conversation group);
  Future<String?> groupInvite(String conversationId);
  Future<void> revokeGroupInvite(String conversationId);
  Future<String> joinGroup(String code);
  Future<void> toggleMuteConversation(Conversation conversation);
  Future<void> togglePinMessage(Conversation conversation, Message message);
  Stream<Message?> message(String conversationId, String messageId);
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
    String? sharedPostId,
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

/// حارس حجم الوسائط: وثيقة Firestore حدّها 1MB، نبقي الصورة تحت ~650KB نصيًا.
void guardImageSize(String? b64) {
  if (b64 != null && b64.length > 680000) {
    throw CaveError.fileTooBig;
  }
}
