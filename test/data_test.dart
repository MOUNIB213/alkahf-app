import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:alkahf/app/router.dart';
import 'package:alkahf/core/errors.dart';
import 'package:alkahf/core/media.dart';
import 'package:alkahf/data/firebase_backend.dart';
import 'package:alkahf/data/shared_stream.dart';
import 'package:alkahf/domain/models.dart';
import 'package:alkahf/features/notifications/presentation/notifications_screen.dart';
import 'package:alkahf/l10n/gen/strings.dart';
import 'package:alkahf/l10n/gen/strings_ar.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

Message _msg(
  String id,
  String from, {
  int at = 1,
  bool pending = false,
  bool failed = false,
}) => Message(
  id: id,
  senderId: from,
  senderName: from,
  text: 'نص $id',
  readBy: [from],
  createdAt: at,
  pending: pending,
  failed: failed,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('الأخطاء', () {
    final CaveStrings s = CaveStringsAr();

    test('كل خطأ معروف نصه عربي، ولا يتكرر نص عام', () {
      final texts = {for (final e in CaveError.values) e: caveErrorText(s, e)};
      for (final e in texts.entries) {
        expect(e.value, matches(RegExp('[ء-ي]')), reason: e.key.name);
      }
      expect(texts.values.where((t) => t == s.errUnknown).length, 1);
    });

    test('استثناء Firebase لا يصل خامًا إلى الشاشة', () {
      FirebaseException fb(String code) => FirebaseException(
        plugin: 'cloud_firestore',
        code: code,
        message: 'X',
      );
      expect(caveErrorOf(fb('permission-denied')), CaveError.notAllowed);
      expect(caveErrorOf(fb('unavailable')), CaveError.offline);
      expect(caveErrorOf(fb('resource-exhausted')), CaveError.quota);
      expect(caveErrorOf(fb('internal')), CaveError.unknown);
      expect(caveErrorText(s, StateError('secret stack')), s.errUnknown);
    });
  });

  group('الإشعارات', () {
    test('رسائل الصديق الواحد تُجمع، وغيرها لا', () {
      CaveNotification n(String id, String kind, String target) =>
          CaveNotification(
            id: id,
            toId: 'me',
            fromId: 'x',
            fromName: 'x',
            kind: kind,
            target: target,
          );
      final lines = linesOf([
        n('1', 'message', 'conversations/a'),
        n('2', 'message', 'conversations/a'),
        n('3', 'message', 'conversations/b'),
        n('4', 'like', 'posts/p'),
        n('5', 'like', 'posts/p'),
      ]);
      expect([for (final l in lines) l.count], [2, 1, 1, 1]);
    });

    test('كل هدف يفتح شاشته، والمجهول لا يفتح شيئًا', () {
      expect(Routes.ofTarget('posts/p1'), '/post/all/p1');
      expect(Routes.ofTarget('posts/p1/comments/c'), '/post/all/p1');
      expect(Routes.ofTarget('privatePosts/p2'), '/post/private/p2');
      expect(Routes.ofTarget('conversations/a_b'), '/chat/a_b');
      expect(Routes.ofTarget('calls/z'), Routes.calls);
      expect(Routes.ofTarget('stories/z'), Routes.stories);
      expect(Routes.ofTarget(''), isNull);
      expect(Routes.ofTarget('users/x'), isNull);
    });
  });

  group('نماذج قديمة وجديدة', () {
    test('CaveUser roundtrip وحالة الاتصال', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final user = CaveUser(
        id: 'u1',
        name: 'منيب',
        email: 'a@b.c',
        role: 'admin',
        status: 'approved',
        lastSeen: now,
      );
      final back = CaveUser.fromMap('u1', user.toMap());
      expect(back.name, 'منيب');
      expect(back.isAdmin, isTrue);
      expect(back.isApproved, isTrue);
      expect(back.isOnline, isTrue);
    });

    test('القصة تنتهي بعد 24 ساعة', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final fresh = Story(
        id: 's1',
        authorId: 'u1',
        authorName: 'منيب',
        createdAt: now,
      );
      final old = Story(
        id: 's2',
        authorId: 'u1',
        authorName: 'منيب',
        createdAt: now - 25 * 3600 * 1000,
      );
      expect(fresh.isLive, isTrue);
      expect(old.isLive, isFalse);
    });

    test('الطرف الآخر في المحادثة', () {
      const conv = Conversation(id: 'c', members: ['a', 'b']);
      expect(conv.otherId('a'), 'b');
      expect(conv.otherId('b'), 'a');
    });

    test('message rich roundtrip: voice/reply/reaction/read', () {
      const m = Message(
        id: 'm1',
        senderId: 'u1',
        senderName: 'منيب',
        kind: 'voice',
        mediaB64: 'AA==',
        durationMs: 3000,
        replyToId: 'm0',
        replyText: 'سلام',
        reactions: {'u2': '❤️'},
        readBy: ['u1', 'u2'],
        createdAt: 1,
      );
      final back = Message.fromMap('m1', m.toMap());
      expect(back.kind, 'voice');
      expect(back.reactions['u2'], '❤️');
      expect(back.readBy, contains('u2'));
      expect(back.replyText, 'سلام');
    });

    test('group conversation + typing roundtrip', () {
      const c = Conversation(
        id: 'g1',
        members: ['a', 'b', 'c'],
        title: 'الأصدقاء',
        isGroup: true,
        adminIds: ['a'],
        typing: {'b': 123},
      );
      final back = Conversation.fromMap('g1', c.toMap());
      expect(back.isGroup, isTrue);
      expect(back.typing['b'], 123);
      expect(back.adminIds, ['a']);
    });

    test('hide presence makes user offline; story viewers; saved post', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final u = CaveUser(
        id: 'u',
        name: 'x',
        email: 'e',
        lastSeen: now,
        hidePresence: true,
        blockedIds: const ['z'],
      );
      expect(u.isOnline, isFalse);
      expect(CaveUser.fromMap('u', u.toMap()).blockedIds, ['z']);
      const s = Story(
        id: 's',
        authorId: 'u',
        authorName: 'x',
        viewers: ['a', 'b'],
        createdAt: 1,
      );
      expect(Story.fromMap('s', s.toMap()).viewers.length, 2);
      const p = Post(
        id: 'p',
        authorId: 'u',
        authorName: 'x',
        savedBy: ['me'],
        mentions: ['friend'],
      );
      expect(Post.fromMap('p', p.toMap()).savedBy, ['me']);
    });

    test('إعجاب v4.1 بلا رمز يظهر ❤️، والجمهور المجهول عام', () {
      final p = Post.fromMap('p', {
        'likes': ['a', 'b'],
        'reactions': {'b': '😂'},
      });
      expect(p.reactionOf('a'), '❤️');
      expect(p.reactionOf('b'), '😂');
      expect(p.reactionOf('c'), isNull);
      expect(p.audience, PostAudience.all);
    });
  });

  group('SharedStream', () {
    test('اشتراك واحد بالمصدر، وآخر قيمة للمستمع الجديد', () async {
      var opened = 0;
      final source = StreamController<int>.broadcast();
      final shared = SharedStream<int>(() {
        opened++;
        return source.stream;
      });
      final a = <int>[], b = <int>[];
      final sa = shared.stream.listen(a.add);
      await pumpEventQueue();
      source.add(1);
      await pumpEventQueue();
      final sb = shared.stream.listen(b.add);
      await pumpEventQueue();
      expect(opened, 1);
      expect(a, [1]);
      expect(b, [1]);
      await sa.cancel();
      await sb.cancel();
      expect(source.hasListener, isFalse, reason: 'يُغلق مع آخر مستمع');
      final sc = shared.stream.listen((_) {});
      await pumpEventQueue();
      expect(opened, 2);
      await sc.cancel();
    });

    test('الخطأ يصل، والمستمع التالي يفتح مصدرًا سليمًا', () async {
      var n = 0;
      final shared = SharedStream<int>(
        () => n++ == 0 ? Stream.error('denied') : Stream.value(7),
      );
      await expectLater(shared.stream, emitsError('denied'));
      await pumpEventQueue();
      expect(await shared.stream.first, 7);
    });

    test('combineLatest: خطأ الثاني لا يوقف الأول', () async {
      final out = await combineLatest<int, int, int>(
        Stream.value(5),
        Stream.error('x'),
        10,
        (a, b) => a + b,
      ).first;
      expect(out, 15);
    });
  });

  group('النماذج', () {
    test('حالات الرسالة', () {
      expect(_msg('a', 'me', pending: true).state, MessageState.sending);
      expect(_msg('a', 'me').state, MessageState.sent);
      expect(_msg('a', 'me', failed: true).state, MessageState.failed);
      const read = Message(
        id: 'a',
        senderId: 'me',
        senderName: 'me',
        readBy: ['me', 'x'],
      );
      expect(read.state, MessageState.read);
    });

    test('الدعوة: انتهاء وإلغاء واستنفاد ورموز v4.1', () {
      Invite inv(Map<String, dynamic> m) => Invite.fromMap('C', m);
      expect(inv({'maxUses': 2, 'uses': 1}).isUsable, isTrue);
      expect(inv({'maxUses': 2, 'uses': 2}).isUsable, isFalse);
      expect(inv({'maxUses': 1, 'revoked': true}).isUsable, isFalse);
      expect(inv({'maxUses': 1, 'expiresAt': 1}).isUsable, isFalse);
      expect(inv({'usedBy': null}).isUsable, isTrue);
      expect(inv({'usedBy': 'z'}).isUsable, isFalse);
    });

    test('مدة المكالمة من لحظة الرد، لا من الرنين', () {
      CallDoc c(Map<String, dynamic> m) => CallDoc.fromMap('c', m);
      expect(
        c({'status': 'ended', 'acceptedAt': 1000, 'endedAt': 66000}).duration,
        const Duration(seconds: 65),
      );
      expect(c({'status': 'missed', 'endedAt': 9}).duration, isNull);
    });

    test('الصورة نفسها تعيد البايتات نفسها فلا يعاد رسمها', () {
      final b64 = base64Encode(List.filled(100, 7));
      expect(identical(b64Bytes(b64), b64Bytes(b64)), isTrue);
      expect(b64Bytes('***'), isNull);
    });

    // العقد مع firestore.rules: الاختبار الأمني يرسل هذه الحمولات نفسها.
    test('حمولات الكتابة تطابق ما تختبره القواعد', () {
      final payloads = {
        'message': const Message(
          id: '',
          senderId: 'ali',
          senderName: 'ali',
          text: 'hi',
          readBy: ['ali'],
          createdAt: 1,
        ).toMap(),
        'post': const Post(
          id: '',
          authorId: 'ali',
          authorName: 'ali',
          text: 'hi',
          createdAt: 1,
        ).toMap(),
        'privatePost': const Post(
          id: '',
          authorId: 'ali',
          authorName: 'ali',
          text: 'hi',
          audience: PostAudience.close,
          visibleTo: ['ali', 'boss'],
          createdAt: 1700000000000,
        ).toMap(),
        // المعرّف كما يولّده التطبيق؛ القواعد تتحقق من مطابقته للوقت.
        'contentId': FirebaseBackend.contentIdAt(1700000000000, 'Abc123xyz'),
        'comment': const CaveComment(
          id: '',
          authorId: 'ali',
          authorName: 'ali',
          text: 'hi',
          createdAt: 1,
        ).toMap(),
        'story': const Story(
          id: '',
          authorId: 'ali',
          authorName: 'ali',
          visibleTo: ['ali', 'boss'],
          createdAt: 1700000000000,
        ).toMap(),
        'direct': const Conversation(
          id: '',
          members: ['ali', 'boss'],
          lastAt: 1,
          unread: {'ali': 0, 'boss': 0},
        ).toMap(),
        'group': const Conversation(
          id: '',
          members: ['ali', 'sara'],
          title: 'g',
          isGroup: true,
          adminIds: ['ali'],
          lastAt: 1,
          unread: {'ali': 0, 'sara': 0},
        ).toMap(),
        'notification': const CaveNotification(
          id: '',
          toId: 'sara',
          fromId: 'ali',
          fromName: 'ali',
          kind: 'message',
          text: 'hi',
          createdAt: 1,
        ).toMap(),
      };
      final file = File('firebase_tests/payloads.json');
      final json = '${const JsonEncoder.withIndent('  ').convert(payloads)}\n';
      if (Platform.environment['UPDATE_PAYLOADS'] == '1') {
        file.writeAsStringSync(json);
      }
      expect(file.readAsStringSync(), json);
    });
  });
}
