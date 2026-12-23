// اختبارات أمنية لقواعد Firestore: كل اختبار يحاول ما لا يحق له، ثم ما يحق له.
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import { initializeTestEnvironment, assertFails as no, assertSucceeds as ok } from '@firebase/rules-unit-testing';
import {
  collection, deleteDoc, doc, getDoc, getDocs, increment, arrayUnion, orderBy, query, serverTimestamp,
  setDoc, setLogLevel, updateDoc, where, writeBatch, Timestamp, deleteField,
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
const post = (id, o = {}) => ({ authorId: id, authorName: id, text: 't', likes: [], savedBy: [], commentCount: 0, createdAt: now(), ...o });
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
    b.set(doc(d, 'stories/s'), { authorId: 'ali', authorName: 'ali', caption: '', viewers: ['omar'], createdAt: now() });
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
  await ok(updateDoc(doc(as('sara'), 'posts/p'), { likes: arrayUnion('sara') }));
  await no(updateDoc(doc(as('sara'), 'posts/p'), { text: 'x' }));
  await no(updateDoc(doc(as('ali'), 'posts/p'), { authorId: 'sara' }));
  await ok(updateDoc(doc(as('ali'), 'posts/p'), { text: 'new', editedAt: now() }));
  await no(updateDoc(doc(as('sara'), 'posts/p'), { commentCount: 99 }));
  await ok(updateDoc(doc(as('sara'), 'posts/p'), { commentCount: increment(1) }));
  await no(deleteDoc(doc(as('sara'), 'posts/p')));
  await ok(deleteDoc(doc(as('boss'), 'posts/p')));
});
test('القصص: أسجّل مشاهدتي فقط', async () => {
  await no(updateDoc(doc(as('sara'), 'stories/s'), { viewers: [] }));
  await no(updateDoc(doc(as('sara'), 'stories/s'), { viewers: ['omar', 'boss'] }));
  await ok(updateDoc(doc(as('sara'), 'stories/s'), { viewers: arrayUnion('sara') }));
  await no(deleteDoc(doc(as('sara'), 'stories/s')));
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
test('المجموعة: الإدارة للمشرف، والمغادرة لنفسي', async () => {
  const g = 'conversations/grp';
  await no(updateDoc(doc(as('sara'), g), { adminIds: ['sara'] }));
  await no(updateDoc(doc(as('sara'), g), { title: 'x' }));
  await no(updateDoc(doc(as('sara'), g), { members: ['ali', 'sara'] }));
  await no(updateDoc(doc(as('boss'), g), { members: ['ali', 'sara', 'omar', 'boss'] }));
  await no(updateDoc(doc(as('sara'), g), { mutedBy: ['omar'] }));
  await ok(updateDoc(doc(as('sara'), g), { mutedBy: ['sara'] }));
  await ok(updateDoc(doc(as('sara'), g), { members: ['ali', 'omar'] }));
  await no(getDoc(doc(as('sara'), g)));
  await no(updateDoc(doc(as('ali'), g), { members: ['omar'], adminIds: [] }));
  await ok(updateDoc(doc(as('ali'), g), { title: 'new', adminIds: ['ali', 'omar'] }));
  await ok(updateDoc(doc(as('ali'), g), { members: ['omar'], adminIds: ['omar'] }));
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
  await ok(put('stories/app', { ...p.story, ...at }));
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
