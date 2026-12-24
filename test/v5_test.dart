import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:alkahf/firebase_backend.dart';
import 'package:alkahf/local_backend.dart';
import 'package:alkahf/main.dart';
import 'package:alkahf/models.dart';
import 'package:alkahf/screens_auth.dart';
import 'package:alkahf/screens_chat.dart';
import 'package:alkahf/screens_extra.dart';
import 'package:alkahf/screens_profile.dart';
import 'package:alkahf/shared_stream.dart';
import 'package:alkahf/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// بديل اختبار يسجّل ما تطلبه الشاشات فعلًا من طبقة البيانات.
class _Fake extends LocalBackend {
  _Fake(super.prefs);
  final log = <String>[];
  final messagesOut = StreamController<List<Message>>.broadcast();
  final account = StreamController<CaveUser?>.broadcast();
  List<Message> current = [];
  List<CaveUser> members = [];

  @override
  bool get isLocal => false;
  @override
  Stream<CaveUser?> authState() => account.stream;
  @override
  CaveUser? get currentUser => _user('me', 'منيب', role: 'admin');
  @override
  Stream<List<Message>> messages(String conversationId, {int limit = 40}) {
    log.add('messages:$limit');
    return Stream.multi((c) {
      c.add(current);
      final sub = messagesOut.stream.listen(c.add);
      c.onCancel = sub.cancel;
    });
  }

  @override
  Future<void> markConversationRead(
    String conversationId, {
    List<Message> visible = const [],
  }) async => log.add('read');
  @override
  Future<void> setTyping(String conversationId, bool typing) async =>
      log.add('typing');
  @override
  Future<void> retryMessage(String conversationId, Message message) async =>
      log.add('retry:${message.id}');
  @override
  Stream<List<Conversation>> conversations() => Stream.value(const []);
  @override
  Stream<List<CaveUser>> pendingUsers() => Stream.value([
    for (final u in members)
      if (u.status == 'pending') u,
  ]);
  @override
  Stream<List<CaveUser>> allMembers() => Stream.value(members);
  @override
  Future<String> contactEmail(String userId) async => '$userId@test.dz';
  @override
  Future<void> setUserStatus(String userId, String status) async =>
      log.add('$userId->$status');
  @override
  Future<void> redeemInvite(String code) async => log.add('redeem:$code');
}

CaveUser _user(
  String id,
  String name, {
  String role = 'member',
  String status = 'approved',
}) => CaveUser(id: id, name: name, email: '', role: role, status: status);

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

Widget _app(Widget child) => MaterialApp(
  theme: caveTheme(),
  home: Directionality(textDirection: TextDirection.rtl, child: child),
);

Future<_Fake> _fake() async {
  SharedPreferences.setMockInitialValues({'onboarding_done': true});
  return _Fake(await SharedPreferences.getInstance());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

    test('مدة المكالمة ووصف حالتها', () {
      CallDoc c(Map<String, dynamic> m) => CallDoc.fromMap('c', m);
      expect(
        callStatusLabel(
          c({'status': 'ended', 'acceptedAt': 1000, 'endedAt': 66000}),
        ),
        '01:05',
      );
      expect(callStatusLabel(c({'status': 'missed'})), 'لم يُرد عليها');
      expect(callStatusLabel(c({'status': 'ended', 'endedAt': 9})), 'أُلغيت');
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

  group('المحادثة', () {
    Future<_Fake> open(WidgetTester tester, List<Message> messages) async {
      final b = await _fake()
        ..current = messages;
      await tester.pumpWidget(
        _app(
          ChatScreen(
            backend: b,
            me: _user('me', 'منيب'),
            other: _user('x', 'سارة'),
            conversationId: 'me_x',
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      return b;
    }

    testWidgets('الرسالة الأحدث ظاهرة، والأقدم تُحمّل عند التمرير', (t) async {
      final b = await open(t, [
        for (var i = 0; i < 40; i++) _msg('$i', 'x', at: i + 1),
      ]);
      expect(find.textContaining('نص 39'), findsOneWidget);
      expect(b.log.where((l) => l == 'messages:80'), isEmpty);
      await t.drag(find.byType(ListView).first, const Offset(0, 6000));
      await t.pump();
      await t.drag(find.byType(ListView).first, const Offset(0, 6000));
      await t.pump();
      expect(b.log, contains('messages:80'));
    });

    testWidgets('القراءة تُسجَّل مرة، لا مع كل تحديث', (t) async {
      final b = await open(t, [_msg('1', 'x')]);
      for (var i = 0; i < 3; i++) {
        b.messagesOut.add([_msg('1', 'x')]);
        await t.pump();
        await t.pump();
      }
      expect(b.log.where((l) => l == 'read').length, 1);
    });

    testWidgets('مؤشر الكتابة لا يُرسل مع كل حرف', (t) async {
      final b = await open(t, const []);
      for (final s in ['ا', 'اه', 'اهل', 'اهلا']) {
        await t.enterText(find.byType(TextField).last, s);
      }
      expect(b.log.where((l) => l == 'typing').length, 1);
    });

    testWidgets('الرسالة الفاشلة تظهر ويعاد إرسالها بالمعرّف نفسه', (t) async {
      final b = await open(t, [_msg('f1', 'me', failed: true)]);
      expect(find.textContaining('فشل الإرسال'), findsOneWidget);
      await t.tap(find.textContaining('نص f1'));
      await t.pumpAndSettle();
      await t.tap(find.text('إعادة الإرسال'));
      await t.pumpAndSettle();
      expect(b.log, contains('retry:f1'));
    });

    testWidgets('لا أزرار مكالمة في المجموعات', (t) async {
      final b = await _fake();
      await t.pumpWidget(
        _app(
          ChatScreen(
            backend: b,
            me: _user('me', 'منيب'),
            other: _user('g', 'الأصدقاء'),
            conversationId: 'g',
            isGroup: true,
          ),
        ),
      );
      await t.pump();
      expect(find.byType(CallActionBar), findsNothing);
      expect(find.byTooltip('مكالمة صوتية'), findsNothing);
      expect(find.byTooltip('مكالمة فيديو'), findsNothing);
    });
  });

  group('الحالات والإدارة', () {
    testWidgets('كل حالة لها رسالتها، والدعوة للمعلّق فقط', (t) async {
      final b = await _fake();
      caveReduceMotion.value = true;
      addTearDown(() => caveReduceMotion.value = false);
      for (final (status, text, invite) in [
        ('pending', 'طلبك قيد المراجعة', true),
        ('rejected', 'لم تُقبل عضويتك', false),
        ('suspended', 'عضويتك معلّقة مؤقتًا', false),
        ('banned', 'حُظر هذا الحساب', false),
      ]) {
        await t.pumpWidget(
          _app(
            PendingScreen(
              backend: b,
              user: _user('u', 'ن', status: status),
            ),
          ),
        );
        await t.pump();
        expect(find.text(text), findsOneWidget);
        expect(find.byType(TextField), invite ? findsOneWidget : findsNothing);
      }
    });

    testWidgets('المدير يقبل ويحظر بتأكيد', (t) async {
      final b = await _fake()
        ..members = [
          _user('new', 'جديد', status: 'pending'),
          _user('ali', 'علي'),
        ];
      await t.pumpWidget(_app(AdminScreen(backend: b)));
      await t.pumpAndSettle();
      expect(find.text('new@test.dz'), findsOneWidget);
      await t.tap(find.byTooltip('قبول'));
      await t.pumpAndSettle();
      expect(b.log, contains('new->approved'));

      await t.tap(find.text('الأعضاء'));
      await t.pumpAndSettle();
      Future<void> ban(String answer) async {
        await t.tap(find.byTooltip('تغيير الحالة').last);
        await t.pumpAndSettle();
        await t.tap(find.text('حظر').last);
        await t.pumpAndSettle();
        await t.tap(find.text(answer));
        await t.pumpAndSettle();
      }

      await ban('إلغاء');
      expect(b.log, isNot(contains('ali->banned')));
      await ban('تأكيد');
      expect(b.log, contains('ali->banned'));
    });

    testWidgets('تعليق العضو يغلق الشاشات المفتوحة فوق الرئيسية', (t) async {
      final b = await _fake();
      caveReduceMotion.value = true;
      addTearDown(() => caveReduceMotion.value = false);
      await t.pumpWidget(AlkahfApp(backend: b));
      b.account.add(_user('u', 'نور'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      final nav = t.state<NavigatorState>(find.byType(Navigator).first);
      nav.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('محادثة خاصة')),
        ),
      );
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('محادثة خاصة'), findsOneWidget);
      b.account.add(_user('u', 'نور', status: 'suspended'));
      // إطار للحدث، وإطار لبدء الحركة، وإطار لنهايتها، وإطار لإزالة الشاشة.
      await t.pump();
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.pump();
      expect(find.text('محادثة خاصة'), findsNothing);
      expect(find.text('عضويتك معلّقة مؤقتًا'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  });
}
