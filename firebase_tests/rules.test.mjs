// اختبارات أمنية لقواعد Firestore: كل اختبار يحاول ما لا يحق له، ثم ما يحق له.
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import { initializeTestEnvironment, assertFails as no, assertSucceeds as ok } from '@firebase/rules-unit-testing';
import {
  collection, deleteDoc, doc, getDoc, getDocs, increment, arrayUnion, orderBy, query, serverTimestamp,
  limit, setDoc, setLogLevel, updateDoc, where, writeBatch, Timestamp, deleteField,
} from 'firebase/firestore';

setLogLevel('silent');
let env;
const now = () => Date.now();
const sec = () => Math.floor(Date.now() / 1000);
const OWNER = 'khaldimounib1@gmail.com';
const as = (id, t = {}) => env.authenticatedContext(id, {
  email: `${id}@x.x`, email_verified: true, auth_time: sec(), ...t }).firestore();
const anon = () => env.unauthenticatedContext().firestore();
const seed = (f) => env.withSecurityRulesDisabled((c) => f(c.firestore()));
const user = (name, o = {}) => ({ name, bio: '', avatarB64: null, role: 'member', status: 'approved', createdAt: 1, hidePresence: false, ...o });
const newUser = (o = {}) => user('new', { status: 'pending', ...o });
const invite = (o = {}) => ({ createdBy: 'boss', createdAt: 1, uses: 0, maxUses: 1, redeemedBy: [], usedBy: null, revoked: false, expiresAt: 0, ...o });
const msg = (id, o = {}) => ({ senderId: id, senderName: id, text: 'hi', kind: 'text', imageB64: null, mediaB64: null, reactions: {}, readBy: [id], deleted: false, editedAt: 0, createdAt: now(), ...o });
const post = (id, o = {}) => ({ authorId: id, authorName: id, text: 't', likes: [], reactions: {}, savedBy: [], mentions: [], imageCount: 0, audience: 'all', commentCount: 0, createdAt: now(), ...o });
const rid = (t, tail = 'abcdef') => String(9999999999999 - t).padStart(13, '0') + tail;
const priv = (id, visibleTo, o = {}) => post(id, { audience: 'custom', visibleTo, ...o });
const story = (id, visibleTo, o = {}) => ({ authorId: id, authorName: id, imageB64: null, caption: 'c', background: 0, viewers: [], visibleTo, createdAt: now(), ...o });
const call = (o = {}) => ({ callerId: 'ali', callerName: 'ali', calleeId: 'sara', participants: ['ali', 'sara'], status: 'ringing', offerSdp: 'o', answerSdp: null, createdAt: now(), endedAt: 0, video: true, ...o });

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-alkahf',
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'), host: '127.0.0.1', port: 8080 },
  });
});
after(() => env.cleanup());
beforeEach(async () => {
  await env.clearFirestore();
  await seed(async (d) => {
    const b = writeBatch(d);
    b.set(doc(d, 'users/boss'), user('boss', { role: 'admin' }));
    for (const u of ['ali', 'sara', 'omar']) b.set(doc(d, `users/${u}`), user(u));
    b.set(doc(d, 'users/pend'), user('pend', { status: 'pending' }));
    b.set(doc(d, 'users/sus'), user('sus', { status: 'suspended' }));
    b.set(doc(d, 'users/ban'), user('ban', { status: 'banned' }));
    b.set(doc(d, 'users/ali/private/account'), { fcmToken: 'T', blockedIds: ['omar'], mutedIds: [] });
    b.set(doc(d, 'users/pend/private/contact'), { email: 'pend@x.x' });
    b.set(doc(d, 'posts/p'), post('ali', { likes: ['ali'] }));
    b.set(doc(d, 'posts/p/comments/c0'), { authorId: 'omar', authorName: 'omar', text: 'x', createdAt: 1 });
    b.set(doc(d, 'privatePosts/pp'), priv('ali', ['ali', 'sara']));
    b.set(doc(d, 'privatePosts/pp/comments/c0'), { authorId: 'sara', authorName: 'sara', text: 'x', createdAt: 1 });
    b.set(doc(d, 'privatePosts/pp/media/1'), { imageB64: 'x' });
    b.set(doc(d, 'stories/s'), story('ali', ['ali', 'sara']));
    b.set(doc(d, 'stories/s/views/sara'), { at: 1, reaction: '' });
    b.set(doc(d, 'conversations/ali_sara'), { members: ['ali', 'sara'], isGroup: false, adminIds: [], unread: {}, typing: {}, mutedBy: [], lastText: '', lastAt: 1, title: '' });
    b.set(doc(d, 'conversations/ali_sara/messages/m'), msg('ali'));
    b.set(doc(d, 'conversations/ali_omar'), { members: ['ali', 'omar'], isGroup: false, adminIds: [] });
    b.set(doc(d, 'conversations/grp'), { members: ['ali', 'sara', 'omar'], isGroup: true, adminIds: ['ali'], title: 'g', unread: {}, typing: {}, mutedBy: [] });
    b.set(doc(d, 'calls/c'), call());
    b.set(doc(d, 'notifications/n'), { toId: 'ali', fromId: 'sara', fromName: 'sara', kind: 'like', text: '', read: false, createdAt: 1 });
    for (const [k, v] of Object.entries({ GOODCODE: invite(), USEDCODE: invite({ uses: 1, redeemedBy: ['z'] }), DEADCODE: invite({ revoked: true }), OLDCODE1: invite({ expiresAt: now() - 1000 }), MANYCODE: invite({ maxUses: 3, uses: 1, redeemedBy: ['z'] }), LEGACY41: { createdBy: 'boss', usedBy: null, createdAt: 1 }, LEGUSED1: { createdBy: 'boss', usedBy: 'z', createdAt: 1 } })) b.set(doc(d, `invites/${k}`), v);
    await b.commit();
  });
});

const redeem = (d, id, code, u = {}) => {
  const b = writeBatch(d);
  b.set(doc(d, `users/${id}`), newUser({ status: 'approved', inviteCode: code, ...u }));
  b.update(doc(d, `invites/${code}`), { uses: increment(1), redeemedBy: arrayUnion(id), usedBy: id });
  return b.commit();
};
const moderate = (d, actor, target, to, { log = {}, usr = {}, from = {}, id = 'L1' } = {}) => {
  const b = writeBatch(d);
  b.update(doc(d, `users/${target}`), { status: to, lastAuditId: id, ...usr });
  b.set(doc(d, `auditLog/${id}`), { actorId: actor, actorName: actor, targetId: target, targetName: target, action: to, fromStatus: from.status ?? 'approved', toStatus: to, fromRole: from.role ?? 'member', toRole: usr.role ?? 'member', at: serverTimestamp(), ...log });
  return b.commit();
};

// ---- التسجيل والدعوات
test('غريب لا يعتمد نفسه ولا يصبح مديرًا', async () => {
  await no(setDoc(doc(as('evil'), 'users/evil'), newUser({ status: 'approved' })));
  await no(setDoc(doc(as('evil'), 'users/evil'), newUser({ status: 'approved', role: 'admin' })));
  await no(setDoc(doc(as('evil'), 'users/evil'), newUser({ role: 'admin' })));
  await no(setDoc(doc(as('evil'), 'users/other'), newUser()));
  await ok(setDoc(doc(as('evil'), 'users/evil'), newUser()));
  await no(updateDoc(doc(as('evil'), 'users/evil'), { status: 'approved' }));
  await no(updateDoc(doc(as('evil'), 'users/evil'), { role: 'admin' }));
});
test('بريد المالك لا يعطي الإدارة إلا بعد تأكيده', async () => {
  const boss = newUser({ status: 'approved', role: 'admin' });
  await no(setDoc(doc(as('f', { email: OWNER, email_verified: false }), 'users/f'), boss));
  await ok(setDoc(doc(as('f', { email: OWNER, email_verified: false }), 'users/f'), newUser()));
  await no(updateDoc(doc(as('f', { email: OWNER, email_verified: false }), 'users/f'), { status: 'approved', role: 'admin' }));
  await ok(updateDoc(doc(as('f', { email: OWNER }), 'users/f'), { status: 'approved', role: 'admin' }));
});
test('الدعوة الصالحة تعتمد صاحبها مرة واحدة', async () => {
  await ok(redeem(as('n1'), 'n1', 'GOODCODE'));
  await no(redeem(as('n2'), 'n2', 'GOODCODE'));
});
test('دعوة متعددة وقديمة v4.1', async () => {
  await ok(redeem(as('n1'), 'n1', 'MANYCODE'));
  await ok(redeem(as('n2'), 'n2', 'MANYCODE'));
  await no(redeem(as('n3'), 'n3', 'MANYCODE'));
  await ok(redeem(as('n4'), 'n4', 'LEGACY41'));
  await no(redeem(as('n5'), 'n5', 'LEGUSED1'));
});
test('دعوة مستعملة أو ملغاة أو منتهية أو وهمية مرفوضة', async () => {
  for (const c of ['USEDCODE', 'DEADCODE', 'OLDCODE1', 'NOTTHERE']) await no(redeem(as('n1'), 'n1', c));
  await no(redeem(as('n1'), 'n1', 'GOODCODE', { role: 'admin' }));
});
test('لا اعتماد بدعوة دون استهلاكها، ولا استهلاك دون حساب', async () => {
  await no(setDoc(doc(as('n1'), 'users/n1'), newUser({ status: 'approved', inviteCode: 'GOODCODE' })));
  await no(updateDoc(doc(as('ali'), 'invites/GOODCODE'), { uses: 1, redeemedBy: ['ali'], usedBy: 'ali' }));
});
test('المعلّق يستعمل دعوة لاحقًا، والمحظور لا', async () => {
  const up = (id) => { const d = as(id); const b = writeBatch(d);
    b.update(doc(d, `users/${id}`), { status: 'approved', inviteCode: 'MANYCODE' });
    b.update(doc(d, 'invites/MANYCODE'), { uses: increment(1), redeemedBy: arrayUnion(id), usedBy: id }); return b.commit(); };
  await no(up('ban')); await no(up('sus')); await ok(up('pend'));
});
test('إدارة الدعوات للمدير فقط', async () => {
  await no(setDoc(doc(as('ali'), 'invites/NEWCODE1'), invite({ createdBy: 'ali' })));
  await ok(setDoc(doc(as('boss'), 'invites/NEWCODE1'), invite()));
  await no(getDocs(collection(as('ali'), 'invites')));
  await no(updateDoc(doc(as('ali'), 'invites/GOODCODE'), { revoked: true }));
  await ok(updateDoc(doc(as('boss'), 'invites/GOODCODE'), { revoked: true }));
});

// ---- الوصول حسب الحالة والجلسة
test('غير المعتمد لا يقرأ محتوى المجتمع', async () => {
  for (const d of [anon(), as('pend'), as('sus'), as('ban'), as('nobody')])
    for (const p of ['posts/p', 'stories/s', 'users/ali', 'conversations/ali_sara', 'conversations/ali_sara/messages/m', 'calls/c'])
      await no(getDoc(doc(d, p)));
  await ok(getDoc(doc(as('pend'), 'users/pend')));
  await ok(getDoc(doc(as('sara'), 'posts/p')));
});
test('الخروج من كل الأجهزة يبطل الجلسات القديمة على الخادم', async () => {
  const old = { auth_time: sec() - 3600 };
  await ok(getDoc(doc(as('sara', old), 'posts/p')));
  await no(updateDoc(doc(as('sara'), 'users/sara'), { sessionsValidAfter: Timestamp.fromMillis(1) }));
  await ok(updateDoc(doc(as('sara', old), 'users/sara'), { sessionsValidAfter: serverTimestamp() }));
  await no(getDoc(doc(as('sara', old), 'posts/p')));
  await ok(getDoc(doc(as('sara', { auth_time: sec() + 1 }), 'posts/p')));
});

// ---- الخصوصية
test('البريد ورمز الإشعارات والحظر خاصة', async () => {
  await no(getDoc(doc(as('sara'), 'users/ali/private/account')));
  await no(getDoc(doc(as('boss'), 'users/ali/private/account')));
  await ok(getDoc(doc(as('ali'), 'users/ali/private/account')));
  await no(getDoc(doc(as('sara'), 'users/pend/private/contact')));
  await ok(getDoc(doc(as('boss'), 'users/pend/private/contact')));
  await no(setDoc(doc(as('ali'), 'users/ali/private/contact'), { email: 'fake@x.x' }));
  await no(updateDoc(doc(as('ali'), 'users/ali'), { email: 'ali@x.x' }));
});
test('ترحيل v4.1: العضو يحذف حقوله الخاصة من وثيقته العامة', async () => {
  await seed((d) => updateDoc(doc(d, 'users/ali'), { email: 'ali@x.x', fcmToken: 'T', blockedIds: [], mutedIds: [] }));
  await ok(updateDoc(doc(as('ali'), 'users/ali'), { email: deleteField(), fcmToken: deleteField(), blockedIds: deleteField(), mutedIds: deleteField() }));
});
test('المدير يحذف بريدًا مكشوفًا من v4.1 ولا يكتبه', async () => {
  await seed((d) => updateDoc(doc(d, 'users/ali'), { email: 'ali@x.x', fcmToken: 'T' }));
  await no(updateDoc(doc(as('sara'), 'users/ali'), { email: deleteField(), fcmToken: deleteField() }));
  await no(updateDoc(doc(as('boss'), 'users/ali'), { email: 'other@x.x' }));
  await ok(updateDoc(doc(as('boss'), 'users/ali'), { email: deleteField(), fcmToken: deleteField() }));
});
test('الحضور: كلٌّ يكتب حضوره', async () => {
  await ok(setDoc(doc(as('ali'), 'presence/ali'), { lastSeen: now() }));
  await no(setDoc(doc(as('ali'), 'presence/sara'), { lastSeen: now() }));
  await no(getDocs(collection(as('pend'), 'presence')));
});

// ---- الإدارة والتدقيق
test('قرار المدير يلزمه سجل تدقيق مطابق', async () => {
  await no(updateDoc(doc(as('boss'), 'users/pend'), { status: 'approved' }));
  await no(moderate(as('boss'), 'boss', 'pend', 'approved', { from: { status: 'pending' }, log: { toStatus: 'rejected' } }));
  await no(moderate(as('boss'), 'boss', 'pend', 'approved', { from: { status: 'pending' }, log: { actorId: 'ali' } }));
  await ok(moderate(as('boss'), 'boss', 'pend', 'approved', { from: { status: 'pending' } }));
  await no(updateDoc(doc(as('boss'), 'auditLog/L1'), { action: 'x' }));
  await no(deleteDoc(doc(as('boss'), 'auditLog/L1')));
  await no(getDoc(doc(as('ali'), 'auditLog/L1')));
});
test('تعليق وحظر، ولا عضو يدير، ولا مدير يغيّر نفسه أو ملف غيره', async () => {
  await no(moderate(as('ali'), 'ali', 'sara', 'banned'));
  await no(moderate(as('boss'), 'boss', 'boss', 'banned', { from: { role: 'admin' }, usr: { role: 'admin' } }));
  await no(updateDoc(doc(as('boss'), 'users/ali'), { name: 'hacked' }));
  await no(moderate(as('boss'), 'boss', 'sara', 'weird'));
  await ok(moderate(as('boss'), 'boss', 'sara', 'banned'));
  await no(getDoc(doc(as('sara'), 'posts/p')));
});

// ---- المنشورات والقصص
test('المنشورات: لا انتحال ولا عبث بإعجابات الغير', async () => {
  await no(setDoc(doc(as('sara'), 'posts/x'), post('ali')));
  await no(setDoc(doc(as('sara'), 'posts/x'), post('sara', { authorName: 'boss' })));
  await no(setDoc(doc(as('sara'), 'posts/x'), post('sara', { likes: ['ali'] })));
  await ok(setDoc(doc(as('sara'), 'posts/x'), post('sara')));
  await no(updateDoc(doc(as('sara'), 'posts/p'), { likes: [] }));
  await no(updateDoc(doc(as('sara'), 'posts/p'), { likes: ['ali', 'omar'] }));
  await no(updateDoc(doc(as('sara'), 'posts/p'), { likes: arrayUnion('sara') }));
  await no(updateDoc(doc(as('sara'), 'posts/p'), { likes: arrayUnion('sara'), 'reactions.sara': '❤️', 'reactions.omar': '❤️' }));
  await no(updateDoc(doc(as('sara'), 'posts/p'), { 'reactions.sara': '❤️' }));
  await ok(updateDoc(doc(as('sara'), 'posts/p'), { likes: arrayUnion('sara'), 'reactions.sara': '❤️' }));
  await ok(updateDoc(doc(as('sara'), 'posts/p'), { 'reactions.sara': '😂' }));
  await no(updateDoc(doc(as('sara'), 'posts/p'), { likes: ['ali'] }));
  await ok(updateDoc(doc(as('sara'), 'posts/p'), { likes: ['ali'], 'reactions.sara': deleteField() }));
  await no(updateDoc(doc(as('sara'), 'posts/p'), { text: 'x' }));
  await no(updateDoc(doc(as('ali'), 'posts/p'), { authorId: 'sara' }));
  await ok(updateDoc(doc(as('ali'), 'posts/p'), { text: 'new', editedAt: now() }));
  await no(updateDoc(doc(as('sara'), 'posts/p'), { commentCount: 99 }));
  await no(updateDoc(doc(as('sara'), 'posts/p'), { commentCount: increment(1), lastCommentId: 'ghost' }));
  await no(updateDoc(doc(as('sara'), 'posts/p'), { commentCount: increment(1), lastCommentId: 'c0' }));
  await no(deleteDoc(doc(as('sara'), 'posts/p')));
  await ok(deleteDoc(doc(as('boss'), 'posts/p')));
});
test('منشور v4.1 بلا reactions: التفاعل وإزالته يعملان', async () => {
  await seed((d) => setDoc(doc(d, 'posts/old'), { authorId: 'ali', authorName: 'ali', text: 'x', imageB64: null, likes: ['omar'], savedBy: [], commentCount: 0, createdAt: 1 }));
  await ok(updateDoc(doc(as('omar'), 'posts/old'), { likes: [], 'reactions.omar': deleteField() }));
  await ok(updateDoc(doc(as('sara'), 'posts/old'), { likes: arrayUnion('sara'), 'reactions.sara': '👍' }));
  await ok(comment(as('sara'), 'posts/old', 'k1', 'sara'));
  await ok(updateDoc(doc(as('sara'), 'posts/old'), { savedBy: arrayUnion('sara') }));
});
const comment = (d, path, id, by, delta = 1) => {
  const b = writeBatch(d);
  if (delta > 0) b.set(doc(d, `${path}/comments/${id}`), { authorId: by, authorName: by, text: 'x', parentId: null, createdAt: now() });
  else b.delete(doc(d, `${path}/comments/${id}`));
  b.update(doc(d, path), { commentCount: increment(delta), lastCommentId: id });
  return b.commit();
};
test('التعليقات: العدّاد مع التعليق فقط، والحذف لصاحبه أو صاحب المنشور أو المدير', async () => {
  await ok(comment(as('sara'), 'posts/p', 'c1', 'sara'));
  await no(comment(as('sara'), 'posts/p', 'c2', 'ali'));
  await no(comment(as('sara'), 'posts/p', 'c0', 'sara', -1));
  await no(updateDoc(doc(as('sara'), 'posts/p'), { commentCount: increment(-1), lastCommentId: 'c0' }));
  await ok(comment(as('sara'), 'posts/p', 'c1', 'sara', -1));
  await ok(comment(as('ali'), 'posts/p', 'c0', 'ali', -1));
  await seed((d) => setDoc(doc(d, 'posts/p/comments/c9'), { authorId: 'omar', authorName: 'omar', text: 'x', createdAt: 1 }));
  await ok(comment(as('boss'), 'posts/p', 'c9', 'boss', -1));
});
test('الجمهور المخصص: غير المسموح له لا يصل بأي طريق، ولا المدير', async () => {
  for (const u of ['omar', 'boss', 'pend']) {
    const d = as(u);
    for (const p of ['privatePosts/pp', 'privatePosts/pp/comments/c0', 'privatePosts/pp/media/1']) await no(getDoc(doc(d, p)));
    await no(getDocs(collection(d, 'privatePosts')));
    await no(getDocs(query(collection(d, 'privatePosts'), where('authorId', '==', 'ali'))));
    await no(getDocs(query(collection(d, 'privatePosts'), where('visibleTo', 'array-contains', 'sara'))));
    await no(getDocs(collection(d, 'privatePosts/pp/comments')));
    await no(updateDoc(doc(d, 'privatePosts/pp'), { likes: arrayUnion(u), [`reactions.${u}`]: 'x' }));
    await no(comment(d, 'privatePosts/pp', 'cx', u));
  }
  await ok(getDocs(query(collection(as('omar'), 'privatePosts'), where('visibleTo', 'array-contains', 'omar'), limit(20))));
  const mine = await getDocs(query(collection(as('sara'), 'privatePosts'), where('visibleTo', 'array-contains', 'sara'), limit(20)));
  if (mine.size !== 1) throw new Error('sara should see exactly one');
  await ok(comment(as('sara'), 'privatePosts/pp', 'c1', 'sara'));
  await no(updateDoc(doc(as('sara'), 'privatePosts/pp'), { visibleTo: ['ali', 'sara', 'omar'] }));
});
test('إنشاء منشور خاص: لا «أنا فقط» مع آخرين، ولا معرّف يقفز إلى القمة', async () => {
  const t = now(); const d = as('ali');
  const put = (id, o) => setDoc(doc(d, `privatePosts/${id}`), priv('ali', ['ali', 'sara'], { createdAt: t, ...o }));
  await no(put(rid(t), { audience: 'me' }));
  await no(put(rid(t), { audience: 'all' }));
  await no(put(rid(t), { visibleTo: ['sara'] }));
  await no(put('0000000000000abcdef', {}));
  await no(setDoc(doc(d, 'posts/leak'), priv('ali', ['ali'])));
  await ok(put(rid(t), {}));
  await ok(put(rid(t, 'zzzzzz'), { audience: 'me', visibleTo: ['ali'] }));
});
test('ألبوم الصور: مع المنشور نفسه ومن صاحبه فقط', async () => {
  const album = (d, id, by, n = '1') => { const b = writeBatch(d);
    b.set(doc(d, `posts/${id}`), post(by, { imageCount: 2 })); b.set(doc(d, `posts/${id}/media/${n}`), { imageB64: 'x' }); return b.commit(); };
  await ok(album(as('sara'), 'al1', 'sara'));
  await no(album(as('sara'), 'al2', 'sara', '9'));
  await no(setDoc(doc(as('sara'), 'posts/p/media/1'), { imageB64: 'x' }));
  await no(setDoc(doc(as('sara'), 'posts/al1/media/2'), { imageB64: 'x' }));
  await no(deleteDoc(doc(as('omar'), 'posts/al1/media/1')));
  await ok(deleteDoc(doc(as('sara'), 'posts/al1/media/1')));
});
test('التثبيت في الرئيسية للمدير ولمنشور عام موجود', async () => {
  await no(setDoc(doc(as('ali'), 'settings/feed'), { pinnedPostId: 'p', by: 'ali' }));
  await no(setDoc(doc(as('boss'), 'settings/feed'), { pinnedPostId: 'pp', by: 'boss' }));
  await ok(setDoc(doc(as('boss'), 'settings/feed'), { pinnedPostId: 'p', by: 'boss' }));
  await ok(setDoc(doc(as('boss'), 'settings/feed'), { pinnedPostId: null, by: 'boss' }));
  await ok(getDoc(doc(as('ali'), 'settings/feed')));
});
test('القصص: من أُخفيت عنه لا يقرؤها، والمشاهدون لصاحبها فقط', async () => {
  for (const u of ['omar', 'boss']) {
    await no(getDoc(doc(as(u), 'stories/s')));
    await no(getDocs(collection(as(u), 'stories')));
    await no(setDoc(doc(as(u), `stories/s/views/${u}`), { at: now(), reaction: '' }));
  }
  await ok(getDocs(query(collection(as('sara'), 'stories'), where('visibleTo', 'array-contains', 'sara'), limit(60))));
  await ok(getDocs(query(collection(as('ali'), 'stories'), where('authorId', '==', 'ali'))));
  await no(getDocs(collection(as('sara'), 'stories/s/views')));
  await ok(getDocs(collection(as('ali'), 'stories/s/views')));
  await ok(updateDoc(doc(as('sara'), 'stories/s/views/sara'), { reaction: '❤️' }));
  await no(updateDoc(doc(as('sara'), 'stories/s/views/sara'), { at: 5 }));
  await no(setDoc(doc(as('sara'), 'stories/s/views/omar'), { at: now(), reaction: '' }));
  await no(updateDoc(doc(as('ali'), 'stories/s'), { visibleTo: ['ali', 'sara', 'omar'] }));
  await no(deleteDoc(doc(as('sara'), 'stories/s')));
  const t = now();
  await no(setDoc(doc(as('sara'), 'stories/0000000000000abcdef'), story('sara', ['sara'], { createdAt: t })));
  await ok(setDoc(doc(as('sara'), `stories/${rid(t)}`), story('sara', ['sara'], { createdAt: t })));
});
test('أرشيف القصص وقوائمي الخاصة لي وحدي', async () => {
  const a = { imageB64: null, caption: 'c', background: 1, createdAt: 1, viewCount: 3 };
  await ok(setDoc(doc(as('ali'), 'users/ali/storyArchive/s1'), a));
  await no(setDoc(doc(as('sara'), 'users/ali/storyArchive/s2'), a));
  for (const u of ['sara', 'boss']) await no(getDocs(collection(as(u), 'users/ali/storyArchive')));
  await ok(setDoc(doc(as('ali'), 'users/ali/private/account'), { closeIds: ['sara'], storyHiddenIds: ['omar'], storyMutedIds: [] }, { merge: true }));
  await no(getDoc(doc(as('omar'), 'users/ali/private/account')));
});

test('المدير ينهي جلسات عضو بسجل، ولا يفعلها عضو', async () => {
  const revoke = (u, withLog = true) => { const d = as(u); const b = writeBatch(d);
    b.update(doc(d, 'users/sara'), { sessionsValidAfter: serverTimestamp(), lastAuditId: `S${u}` });
    if (withLog) b.set(doc(d, `auditLog/S${u}`), { actorId: u, actorName: u, targetId: 'sara', targetName: 'sara', action: 'revoke_sessions', fromStatus: 'approved', toStatus: 'approved', fromRole: 'member', toRole: 'member', at: serverTimestamp() });
    return b.commit(); };
  await no(revoke('ali'));
  await no(revoke('boss', false));
  await ok(revoke('boss'));
});

// ---- البلاغات
const report = (by, o = {}) => ({ reporterId: by, reporterName: by, kind: 'post', targetId: 'p', targetPath: 'posts/p', targetAuthorId: 'ali', targetAuthorName: 'ali', reason: 'abuse', note: '', excerpt: 't', status: 'open', createdAt: serverTimestamp(), ...o });
test('البلاغ: مرة واحدة، باسم صاحبه، ويقرؤه المدير فقط', async () => {
  await no(setDoc(doc(as('sara'), 'reports/omar_p'), report('omar')));
  await no(setDoc(doc(as('sara'), 'reports/random'), report('sara')));
  await no(setDoc(doc(as('ali'), 'reports/ali_p'), report('ali')));
  await no(setDoc(doc(as('pend'), 'reports/pend_p'), report('pend')));
  await ok(setDoc(doc(as('sara'), 'reports/sara_p'), report('sara')));
  await no(setDoc(doc(as('sara'), 'reports/sara_p'), report('sara', { note: 'again' })));
  for (const u of ['ali', 'sara']) await no(getDoc(doc(as(u), 'reports/sara_p')));
  await ok(getDocs(query(collection(as('boss'), 'reports'), where('status', '==', 'open'))));
});
test('إغلاق البلاغ يلزمه سجل، ومع حذف المحتوى المخالف', async () => {
  await seed(async (d) => { await setDoc(doc(d, 'reports/sara_p'), { ...report('sara'), createdAt: 1 }); await setDoc(doc(d, 'reports/sara_pp'), { ...report('sara'), targetId: 'pp', targetPath: 'privatePosts/pp', createdAt: 1 }); });
  const close = (u, id, to, path, log = {}) => { const d = as(u); const b = writeBatch(d);
    b.update(doc(d, `reports/${id}`), { status: to, auditId: `A${id}` });
    b.set(doc(d, `auditLog/A${id}`), { actorId: u, actorName: u, targetId: id, targetName: 'ali', action: `report_${to}`, fromStatus: 'open', toStatus: to, fromRole: '', toRole: '', at: serverTimestamp(), ...log });
    if (path) b.delete(doc(d, path)); return b.commit(); };
  await no(updateDoc(doc(as('boss'), 'reports/sara_p'), { status: 'dismissed' }));
  await no(close('ali', 'sara_p', 'dismissed'));
  await no(close('boss', 'sara_p', 'dismissed', null, { action: 'report_removed' }));
  await ok(close('boss', 'sara_p', 'dismissed'));
  await no(close('boss', 'sara_p', 'removed'));
  await ok(close('boss', 'sara_pp', 'removed', 'privatePosts/pp'));
});

// ---- الرسائل
const convs = (d, id) => getDocs(query(collection(d, 'conversations'), where('members', 'array-contains', id)));
test('المحادثة لأعضائها فقط، حتى المدير لا يقرأ', async () => {
  for (const u of ['omar', 'boss']) {
    await no(getDoc(doc(as(u), 'conversations/ali_sara')));
    await no(getDocs(query(collection(as(u), 'conversations/ali_sara/messages'), orderBy('createdAt'))));
    await no(setDoc(doc(as(u), 'conversations/ali_sara/messages/x'), msg(u)));
  }
  await no(convs(as('omar'), 'ali'));
  await ok(convs(as('ali'), 'ali'));
  await ok(getDocs(query(collection(as('sara'), 'conversations/ali_sara/messages'), orderBy('createdAt', 'desc'))));
});
test('فتح محادثة جديدة يعمل، والخطف مرفوض', async () => {
  const c = (m, o = {}) => ({ members: m, isGroup: false, adminIds: [], unread: {}, title: '', ...o });
  await ok(getDoc(doc(as('omar'), 'conversations/omar_sara')));
  await no(setDoc(doc(as('ali'), 'conversations/omar_sara'), c(['ali', 'boss'])));
  await no(setDoc(doc(as('ali'), 'conversations/omar_sara'), c(['omar', 'sara'])));
  await no(setDoc(doc(as('ali'), 'conversations/x_y'), c(['ali', 'sara'], { isGroup: true, title: 'g', adminIds: ['ali'] })));
  await ok(setDoc(doc(as('omar'), 'conversations/omar_sara'), c(['omar', 'sara'])));
});
test('الرسائل: لا انتحال ولا عبث، والتعديل لصاحبها', async () => {
  const m = 'conversations/ali_sara/messages/m';
  await no(setDoc(doc(as('sara'), 'conversations/ali_sara/messages/x'), msg('ali')));
  await no(setDoc(doc(as('sara'), 'conversations/ali_sara/messages/x'), msg('sara', { senderName: 'ali' })));
  await no(setDoc(doc(as('sara'), 'conversations/ali_sara/messages/x'), msg('sara', { readBy: ['sara', 'ali'] })));
  await ok(setDoc(doc(as('sara'), 'conversations/ali_sara/messages/x'), msg('sara')));
  await no(updateDoc(doc(as('sara'), m), { text: 'x' }));
  await no(updateDoc(doc(as('sara'), m), { 'reactions.ali': 'x' }));
  await ok(updateDoc(doc(as('sara'), m), { 'reactions.sara': 'x' }));
  await no(updateDoc(doc(as('sara'), m), { readBy: ['sara'] }));
  await ok(updateDoc(doc(as('sara'), m), { readBy: arrayUnion('sara') }));
  await no(updateDoc(doc(as('ali'), m), { senderId: 'sara' }));
  await ok(updateDoc(doc(as('ali'), m), { text: 'e', editedAt: now() }));
  await ok(updateDoc(doc(as('ali'), m), { deleted: true, text: '', imageB64: null, mediaB64: null }));
  await no(updateDoc(doc(as('ali'), m), { text: 'back', editedAt: now() }));
});
test('الحظر مفروض على الخادم: رسائل ومكالمات وإشعارات', async () => {
  await no(setDoc(doc(as('omar'), 'conversations/ali_omar/messages/x'), msg('omar')));
  await no(setDoc(doc(as('omar'), 'calls/x'), call({ callerId: 'omar', callerName: 'omar', calleeId: 'ali', participants: ['omar', 'ali'] })));
  await no(setDoc(doc(as('omar'), 'notifications/x'), { toId: 'ali', fromId: 'omar', fromName: 'omar', kind: 'like', text: '', read: false }));
  await ok(setDoc(doc(as('omar'), 'conversations/grp/messages/x'), msg('omar')));
});
let logSeq = 0;
const editGroup = (d, by, action, changes, log = {}, extra) => {
  const id = `G${++logSeq}`; const b = writeBatch(d);
  if (extra) extra(b);
  b.update(doc(d, 'conversations/grp'), { ...changes, lastLogId: id });
  b.set(doc(d, `conversations/grp/log/${id}`), { actorId: by, actorName: by, action, targetName: '', at: serverTimestamp(), ...log });
  return b.commit();
};
test('المجموعة: الإدارة للمشرف وبسجل، والمغادرة لنفسي', async () => {
  const g = 'conversations/grp';
  await no(editGroup(as('sara'), 'sara', 'promote', { adminIds: ['sara'] }));
  await no(editGroup(as('sara'), 'sara', 'rename', { title: 'x' }));
  await no(editGroup(as('sara'), 'sara', 'remove', { members: ['ali', 'sara'] }));
  await no(editGroup(as('boss'), 'boss', 'join', { members: ['ali', 'sara', 'omar', 'boss'] }));
  await no(updateDoc(doc(as('sara'), g), { mutedBy: ['omar'] }));
  await ok(updateDoc(doc(as('sara'), g), { mutedBy: ['sara'] }));
  await no(updateDoc(doc(as('sara'), g), { members: ['ali', 'omar'] }));
  await ok(editGroup(as('sara'), 'sara', 'leave', { members: ['ali', 'omar'] }));
  await no(getDoc(doc(as('sara'), g)));
  await no(editGroup(as('ali'), 'ali', 'leave', { members: ['omar'], adminIds: [] }));
  await no(updateDoc(doc(as('ali'), g), { title: 'بلا سجل' }));
  await no(editGroup(as('ali'), 'ali', 'rename', { title: 'z' }, { actorId: 'omar' }));
  await ok(editGroup(as('ali'), 'ali', 'promote', { title: 'new', adminIds: ['ali', 'omar'] }));
  await ok(editGroup(as('ali'), 'ali', 'leave', { members: ['omar'], adminIds: ['omar'] }));
  await ok(getDocs(collection(as('omar'), `${g}/log`)));
  await no(getDocs(collection(as('ali'), `${g}/log`)));
  await ok(editGroup(as('omar'), 'omar', 'leave', { members: [], adminIds: [] }));
});
test('الانضمام برمز: صالح وغير ملغى، ولمن لم يُخرَج', async () => {
  const setInvite = (u, code, expiresAt = now() + 1e6) => { const d = as(u); const b = writeBatch(d);
    b.set(doc(d, 'conversations/grp/admin/invite'), { code, expiresAt });
    b.set(doc(d, `groupInvites/${code}`), { conversationId: 'grp', title: 'g', createdBy: u }); return b.commit(); };
  const join = (u, code) => { const d = as(u); return editGroup(d, u, 'join', { members: arrayUnion(u) }, {}, (b) => b.set(doc(d, `conversations/grp/joins/${u}`), { code })); };
  await no(setInvite('sara', 'SARACODE11'));
  await no(join('boss', 'AAAAAAAAAA'));
  await ok(setInvite('ali', 'AAAAAAAAAA'));
  await no(getDoc(doc(as('sara'), 'conversations/grp/admin/invite')));
  await no(getDocs(collection(as('boss'), 'groupInvites')));
  await ok(getDoc(doc(as('boss'), 'groupInvites/AAAAAAAAAA')));
  await no(join('boss', 'WRONGCODE1'));
  await no(join('pend', 'AAAAAAAAAA'));
  await no(editGroup(as('boss'), 'boss', 'join', { members: arrayUnion('boss') }));
  await ok(join('boss', 'AAAAAAAAAA'));
  await ok(editGroup(as('ali'), 'ali', 'remove', { members: ['ali', 'sara', 'omar'], removedIds: ['boss'] }));
  await no(join('boss', 'AAAAAAAAAA'));
  await ok(editGroup(as('ali'), 'ali', 'add', { removedIds: [] }));
  await ok(setInvite('ali', 'BBBBBBBBBB'));
  await no(join('boss', 'AAAAAAAAAA'));
  await ok(setInvite('ali', 'CCCCCCCCCC', now() - 1));
  await no(join('boss', 'CCCCCCCCCC'));
  await ok(setInvite('ali', 'DDDDDDDDDD'));
  await ok(deleteDoc(doc(as('ali'), 'conversations/grp/admin/invite')));
  await no(join('boss', 'DDDDDDDDDD'));
});
test('تثبيت الرسائل، ووصولها، وحذف المشرف', async () => {
  const c = 'conversations/ali_sara', g = 'conversations/grp';
  await ok(updateDoc(doc(as('sara'), c), { pinnedIds: ['m'] }));
  await no(updateDoc(doc(as('sara'), c), { pinnedIds: ['1', '2', '3', '4', '5', '6'] }));
  await no(updateDoc(doc(as('sara'), g), { pinnedIds: ['m'] }));
  await ok(updateDoc(doc(as('ali'), g), { pinnedIds: ['m'] }));
  await ok(updateDoc(doc(as('sara'), c), { 'delivered.sara': now() }));
  await no(updateDoc(doc(as('sara'), c), { 'delivered.ali': now() }));
  await no(updateDoc(doc(as('sara'), c), { 'typing.ali': now() }));
  await no(updateDoc(doc(as('sara'), c), { lastSenderId: 'ali' }));
  await seed((d) => setDoc(doc(d, `${g}/messages/m`), msg('sara')));
  const wipe = { deleted: true, text: '', imageB64: null, mediaB64: null };
  await no(updateDoc(doc(as('omar'), `${g}/messages/m`), wipe));
  await no(updateDoc(doc(as('ali'), `${g}/messages/m`), { text: 'edited', editedAt: 1 }));
  await ok(updateDoc(doc(as('ali'), `${g}/messages/m`), wipe));
  await no(updateDoc(doc(as('ali'), `${c}/messages/m2`), wipe));
});
test('إرسال ذرّي: رسالة وعدّاد وإشعار في دفعة واحدة', async () => {
  const d = as('ali'); const b = writeBatch(d);
  b.set(doc(d, 'conversations/ali_sara/messages/u1'), msg('ali'));
  b.update(doc(d, 'conversations/ali_sara'), { lastText: 'hi', lastAt: now(), lastSenderId: 'ali', 'unread.sara': increment(1), 'typing.ali': 0 });
  b.set(doc(d, 'notifications/u1_sara'), { toId: 'sara', fromId: 'ali', fromName: 'ali', kind: 'message', text: 'x', read: false, createdAt: now() });
  await ok(b.commit());
});

// ---- الإشعارات والمكالمات
test('الإشعارات: لا تزوير ولا قراءة لغير صاحبها', async () => {
  const n = (o) => ({ toId: 'ali', fromId: 'sara', fromName: 'sara', kind: 'like', text: '', read: false, createdAt: 1, ...o });
  await no(setDoc(doc(as('sara'), 'notifications/x'), n({ fromName: 'boss' })));
  await no(setDoc(doc(as('sara'), 'notifications/x'), n({ fromId: 'boss' })));
  await ok(setDoc(doc(as('sara'), 'notifications/x'), n({})));
  await no(getDoc(doc(as('sara'), 'notifications/n')));
  await ok(deleteDoc(doc(as('ali'), 'notifications/n')));
});
test('المكالمات للطرفين، ولكل طرف صلاحياته', async () => {
  const cand = (d, side, id) => setDoc(doc(d, `calls/c/${side}/${id}`), { candidate: 'x' });
  const list = (u, id) => getDocs(query(collection(as(u), 'calls'), where('participants', 'array-contains', id)));
  await ok(list('sara', 'sara')); await no(list('omar', 'sara'));
  await ok(getDocs(query(collection(as('sara'), 'calls'), where('calleeId', '==', 'sara'), where('status', '==', 'ringing'))));
  await ok(getDocs(query(collection(as('sara'), 'posts'), where('savedBy', 'array-contains', 'sara'))));
  await ok(getDocs(query(collection(as('sara'), 'notifications'), where('toId', '==', 'sara'))));
  await ok(getDocs(query(collection(as('sara'), 'users'), where('status', '==', 'approved'))));
  await no(getDoc(doc(as('omar'), 'calls/c')));
  await no(cand(as('omar'), 'callerCandidates', '1'));
  await no(cand(as('sara'), 'callerCandidates', '1'));
  await no(cand(as('ali'), 'whatever', '1'));
  await ok(cand(as('ali'), 'callerCandidates', '1'));
  await ok(cand(as('sara'), 'calleeCandidates', '1'));
  await no(updateDoc(doc(as('ali'), 'calls/c'), { status: 'accepted', answerSdp: 'x' }));
  await no(updateDoc(doc(as('sara'), 'calls/c'), { callerId: 'omar' }));
  await ok(updateDoc(doc(as('sara'), 'calls/c'), { status: 'accepted', answerSdp: 'a', acceptedAt: now() }));
  await ok(updateDoc(doc(as('ali'), 'calls/c'), { status: 'ended', endedAt: now() }));
  await no(updateDoc(doc(as('sara'), 'calls/c'), { status: 'accepted' }));
});

// ---- العقد مع التطبيق: هذه الحمولات يولّدها test/v5_test.dart من نماذج Dart نفسها
test('حمولات التطبيق الفعلية مقبولة', async () => {
  const p = JSON.parse(readFileSync(new URL('./payloads.json', import.meta.url), 'utf8'));
  const d = as('ali'); const at = { createdAt: now() };
  const put = (path, data) => setDoc(doc(d, path), data);
  await ok(put('conversations/ali_sara/messages/app', { ...p.message, ...at }));
  await ok(put('posts/app', { ...p.post, ...at }));
  await ok(put('posts/p/comments/app', { ...p.comment, ...at }));
  await ok(put(`privatePosts/${p.contentId}`, p.privatePost));
  await no(put(`privatePosts/${p.contentId}zz`, { ...p.privatePost, ...at }));
  await ok(put(`stories/${p.contentId}`, p.story));
  await ok(put('conversations/ali_boss', p.direct));
  await ok(put('conversations/newgroup', p.group));
  await ok(put('notifications/app', { ...p.notification, ...at }));
});
test('دفعة قراءة رسائل كما يرسلها التطبيق', async () => {
  await seed(async (d) => { for (let i = 0; i < 8; i++) await setDoc(doc(d, `conversations/ali_sara/messages/r${i}`), msg('ali')); });
  const d = as('sara'); const b = writeBatch(d);
  for (let i = 0; i < 8; i++) b.update(doc(d, `conversations/ali_sara/messages/r${i}`), { readBy: arrayUnion('sara') });
  await ok(b.commit());
});

// ---- ربط التصميم الجديد
test('الترقية وإزالة الإدارة بسجل مطابق، ولا أحد يغيّر دور نفسه', async () => {
  await ok(moderate(as('boss'), 'boss', 'ali', 'approved', { usr: { role: 'admin' }, log: { action: 'promote' } }));
  await ok(moderate(as('boss'), 'boss', 'ali', 'approved', { usr: { role: 'member' }, from: { role: 'admin' }, log: { action: 'demote' }, id: 'L2' }));
  await no(moderate(as('boss'), 'boss', 'boss', 'approved', { usr: { role: 'member' }, from: { role: 'admin' }, id: 'L3' }));
  await no(moderate(as('sara'), 'sara', 'sara', 'approved', { usr: { role: 'admin' }, id: 'L4' }));
  await no(updateDoc(doc(as('boss'), 'users/ali'), { role: 'admin' }));
});

test('حساب بلا وثيقة: ينشئها صاحبها معلّقة، فيراها المدير مع بريده', async () => {
  const d = as('lost');
  await ok(getDoc(doc(d, 'users/lost')));
  await ok(setDoc(doc(d, 'users/lost'), newUser({ name: 'lost' })));
  await ok(setDoc(doc(d, 'users/lost/private/contact'), { email: 'lost@x.x' }));
  const pending = await ok(getDocs(query(collection(as('boss'), 'users'), where('status', '==', 'pending'))));
  if (!pending.docs.some((x) => x.id === 'lost')) throw new Error('الطلب لا يظهر للمدير');
  await ok(getDoc(doc(as('boss'), 'users/lost/private/contact')));
  await no(getDoc(doc(as('sara'), 'users/lost/private/contact')));
});

test('تثبيت المحادثات في قائمتي الخاصة وحدي', async () => {
  await ok(setDoc(doc(as('ali'), 'users/ali/private/account'), { pinnedConvIds: ['ali_sara'] }, { merge: true }));
  await no(setDoc(doc(as('ali'), 'users/ali/private/account'), { pinnedConvIds: Array(51).fill('x') }, { merge: true }));
  await no(getDoc(doc(as('sara'), 'users/ali/private/account')));
});

test('الإشعار يحمل مسارًا محدود الطول، ويُقرأ الأحدث أولًا بلا فهرس', async () => {
  const n = (o = {}) => ({ toId: 'ali', fromId: 'sara', fromName: 'sara', kind: 'like', text: 't', target: 'posts/p', read: false, createdAt: now(), ...o });
  await ok(setDoc(doc(as('sara'), `notifications/${rid(now())}`), n()));
  await no(setDoc(doc(as('sara'), 'notifications/x1'), n({ target: 'x'.repeat(201) })));
  await no(setDoc(doc(as('sara'), 'notifications/x2'), n({ extra: 1 })));
  const { documentId, startAt } = await import('firebase/firestore');
  await ok(getDocs(query(collection(as('ali'), 'notifications'), where('toId', '==', 'ali'), orderBy(documentId()), startAt('7'), limit(80))));
  await ok(getDocs(query(collection(as('ali'), 'calls'), where('participants', 'array-contains', 'ali'), orderBy(documentId()), startAt('7'), limit(60))));
});

test('لا حقول مجهولة في المنشور والتعليق والقصة والرسالة والمكالمة', async () => {
  const d = as('ali'), t = now();
  await no(setDoc(doc(d, 'posts/n1'), post('ali', { pinned: true })));
  await no(setDoc(doc(d, `stories/${rid(t)}`), story('ali', ['ali'], { createdAt: t, x: 1 })));
  await no(setDoc(doc(d, 'conversations/ali_sara/messages/n1'), msg('ali', { x: 1 })));
  await no(setDoc(doc(d, 'calls/n1'), call({ x: 1 })));
});
