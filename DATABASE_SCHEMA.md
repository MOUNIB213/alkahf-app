# مخطط Firestore

الأوقات بالميلي ثانية من الجهاز ما لم يُذكر غير ذلك.

| المسار | الحقول | من يقرأ |
|---|---|---|
| `users/{uid}` | name, bio, avatarB64, role, status, createdAt, hidePresence, inviteCode, lastAuditId, sessionsValidAfter (وقت الخادم) | المعتمدون وصاحبها |
| `users/{uid}/private/account` | fcmToken, blockedIds[], mutedIds[] | صاحبها |
| `users/{uid}/private/contact` | email | صاحبها والمدير |
| `presence/{uid}` | lastSeen | المعتمدون |
| `invites/{code}` | createdBy, createdAt, expiresAt (0 = بلا), maxUses, uses, redeemedBy[], usedBy, revoked | `get` لمن سجّل دخوله، `list` للمدير |
| `auditLog/{id}` | actorId, actorName, targetId, targetName, action, fromStatus, toStatus, fromRole, toRole, at (وقت الخادم) | المدير |
| `posts/{id}` | authorId, authorName, authorAvatarB64, text, imageB64, videoB64, likes[], savedBy[], mentions[], commentCount, createdAt | المعتمدون |
| `posts/{id}/comments/{id}` | authorId, authorName, authorAvatarB64, text, parentId, createdAt | المعتمدون |
| `stories/{id}` | authorId, authorName, authorAvatarB64, imageB64, caption, viewers[], createdAt | المعتمدون |
| `conversations/{id}` | members[], isGroup, adminIds[], title, lastText, lastAt, lastSenderId, unread{}, typing{}, mutedBy[] | الأعضاء |
| `conversations/{id}/messages/{id}` | senderId, senderName, text, kind, imageB64, mediaB64, fileName, durationMs, lat, lng, replyToId, replyText, reactions{}, readBy[], deleted, editedAt, createdAt | الأعضاء |
| `notifications/{id}` | toId, fromId, fromName, kind, text, read, createdAt | المستلم |
| `calls/{id}` | callerId, callerName, calleeId, participants[], video, status, offerSdp, answerSdp, createdAt, acceptedAt, endedAt | الطرفان |
| `calls/{id}/callerCandidates` و`calleeCandidates` | candidate, sdpMid, sdpMLineIndex | الطرفان |

- المحادثة الفردية: المعرّف = المعرّفان مرتبين بينهما `_`. معرّف المجموعة بلا `_`.
- القصص المنتهية تختفي من التطبيق لكنها **لا تُحذف من الخادم** (يلزم TTL أو خادم).
- لا فهارس مركبة مطلوبة حاليًا.
