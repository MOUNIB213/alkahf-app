# مخطط Firestore

الأوقات بالميلي ثانية من الجهاز ما لم يُذكر غير ذلك.

| المسار | الحقول | من يقرأ |
|---|---|---|
| `users/{uid}` | name, bio, avatarB64, role, status, createdAt, hidePresence, inviteCode, lastAuditId, sessionsValidAfter (وقت الخادم) | المعتمدون وصاحبها |
| `users/{uid}/private/account` | fcmToken, blockedIds[], mutedIds[], closeIds[], storyHiddenIds[], storyMutedIds[], pinnedConvIds[] (حتى 50) | صاحبها |
| `users/{uid}/storyArchive/{id}` | imageB64, caption, background, createdAt, viewCount | صاحبها |
| `users/{uid}/private/contact` | email | صاحبها والمدير |
| `presence/{uid}` | lastSeen | المعتمدون |
| `invites/{code}` | createdBy, createdAt, expiresAt (0 = بلا), maxUses, uses, redeemedBy[], usedBy, revoked | `get` لمن سجّل دخوله، `list` للمدير |
| `auditLog/{id}` | actorId, actorName, targetId, targetName, action, fromStatus, toStatus, fromRole, toRole, at (وقت الخادم) | المدير |
| `posts/{id}` | authorId, authorName, authorAvatarB64, text, imageB64 (الأولى), imageCount, videoB64, audience=`all`, likes[], reactions{uid: رمز}, savedBy[], mentions[] (معرّفات؛ أسماء في v4.1), commentCount, lastCommentId, editedAt, createdAt | المعتمدون |
| `privatePosts/{زمن معكوس+عشوائي}` | كالسابق مع audience=`close`/`custom`/`me` وvisibleTo[] | من في visibleTo فقط |
| `{posts أو privatePosts}/{id}/media/{1..5}` | imageB64 | من يرى المنشور |
| `settings/feed` | pinnedPostId, by | المعتمدون |
| `{posts أو privatePosts}/{id}/comments/{id}` | authorId, authorName, authorAvatarB64, text, parentId, createdAt | من يرى المنشور |
| `stories/{زمن معكوس+عشوائي}` | authorId, authorName, authorAvatarB64, imageB64, caption, background, visibleTo[], viewers[] (فارغة، من v4.1), createdAt | من في visibleTo |
| `stories/{id}/views/{uid}` | at, reaction | صاحب القصة والمشاهد نفسه |
| `reports/{uid}_{targetId}` | reporterId, reporterName, kind, targetId, targetPath, targetAuthorId, targetAuthorName, reason, note, excerpt, status, auditId, createdAt (وقت الخادم) | المدير |
| `conversations/{id}` | members[], isGroup, adminIds[], title, lastText, lastAt, lastSenderId, unread{}, typing{}, delivered{}, mutedBy[], avatarB64, pinnedIds[], removedIds[], lastLogId | الأعضاء |
| `conversations/{id}/log/{id}` | actorId, actorName, action, targetName, at (وقت الخادم) | الأعضاء |
| `conversations/{id}/admin/invite` | code, expiresAt | مشرفو المجموعة |
| `conversations/{id}/joins/{uid}` | code | لا أحد (تقرؤه القواعد) |
| `groupInvites/{code}` | conversationId, title, createdBy | `get` للمعتمدين |
| `conversations/{id}/messages/{id}` | senderId, senderName, text, kind, imageB64, mediaB64, fileName, durationMs, lat, lng, replyToId, replyText, sharedPostId, reactions{}, readBy[], deleted, editedAt, createdAt | الأعضاء |
| `notifications/{id}` | toId, fromId, fromName, kind, text, target (مسار ما يفتحه، فارغ في القديم), read, createdAt | المستلم |
| `calls/{id}` | callerId, callerName, calleeId, participants[], video, status, offerSdp, answerSdp, createdAt, acceptedAt, endedAt | الطرفان |
| `calls/{id}/callerCandidates` و`calleeCandidates` | candidate, sdpMid, sdpMLineIndex | الطرفان |

- المحادثة الفردية: المعرّف = المعرّفان مرتبين بينهما `_`. معرّف المجموعة بلا `_`.
- القصص المنتهية تختفي من التطبيق فورًا، وتُنقل إلى أرشيف صاحبها وتُحذف من المجموعة
  المشتركة **عند فتحه التطبيق بعد انتهائها**، لا قبل ذلك (يلزم TTL أو خادم).
- الزمن المعكوس في المعرّف يعطي الأحدث أولًا مع `array-contains` دون فهرس مركّب.
- لا فهارس مركبة مطلوبة: كل استعلام مرتب بالمعرّف أو بحقل واحد.
- أي حقل غير مذكور هنا ترفضه القواعد عند الإنشاء. وثائق v4.1 تُقرأ كما هي.
