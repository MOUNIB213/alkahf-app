import 'package:alkahf/app/router.dart';
import 'package:alkahf/core/errors.dart';
import 'package:alkahf/core/design/pressable.dart';
import 'package:alkahf/data/backend.dart' show nowMs;
import 'package:alkahf/domain/models.dart';
import 'package:alkahf/features/calls/presentation/call_screen.dart';
import 'package:alkahf/features/feed/presentation/post_slab.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app_harness.dart';
import 'support/memory_backend.dart';

final _me = member('me', 'منيب', closeIds: ['x']);
final _boss = member('me', 'منيب', role: 'admin');
final _sara = member('x', 'سارة', bio: 'قهوة وكتب', seenMinutesAgo: 1);
final _ali = member('y', 'علي');

MemoryBackend _circle({CaveUser? me}) =>
    MemoryBackend(me: me ?? _me, others: [_sara, _ali]);

Post _post(
  String id,
  String author, {
  String text = '',
  int minutesAgo = 5,
  PostAudience audience = PostAudience.all,
}) => Post(
  id: id,
  authorId: author,
  authorName: author == 'x' ? 'سارة' : 'منيب',
  text: text.isEmpty ? 'نص $id' : text,
  audience: audience,
  createdAt: nowMs() - minutesAgo * 60000,
);

Message _msg(
  String id,
  String from, {
  int at = 0,
  String kind = 'text',
  bool failed = false,
}) => Message(
  id: id,
  senderId: from,
  senderName: from,
  kind: kind,
  text: 'نص $id',
  readBy: [from],
  createdAt: nowMs() - 3600000 + at * 1000,
  failed: failed,
);

Conversation _direct({List<String> pinned = const []}) => Conversation(
  id: 'me_x',
  members: const ['me', 'x'],
  lastText: 'أهلًا',
  lastAt: nowMs(),
  lastSenderId: 'x',
  unread: const {'me': 2},
  pinnedIds: pinned,
);

Conversation _group({List<String> admins = const ['me']}) => Conversation(
  id: 'g',
  members: const ['me', 'x', 'y'],
  title: 'رحلة الجمعة',
  isGroup: true,
  adminIds: admins,
  lastAt: nowMs(),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('الباب', () {
    testWidgets('أول تشغيل: تعريف مرة واحدة ثم الدخول ثم الرئيسية', (t) async {
      final b = MemoryBackend(others: [_sara]);
      final h = await AppHarness.open(t, b, introSeen: false);
      expect(h.at, Routes.welcome);
      await h.tap('تخطَّ');
      expect(h.at, Routes.enter);
      await h.settle(30);
      await h.type('x@test.dz', field: 0);
      await h.type('secret1', field: 1);
      await h.tap('دخول');
      expect(b.log, contains('signIn:x@test.dz'));
      expect(h.at, Routes.home);
    });

    testWidgets('خطأ الدخول عربي ولا يغلق الشاشة', (t) async {
      final b = MemoryBackend();
      final h = await AppHarness.open(t, b);
      await h.settle(30);
      await h.type('no@test.dz', field: 0);
      await h.type('secret1', field: 1);
      await h.tap('دخول');
      expect(h.at, Routes.enter);
      expect(find.textContaining('صحيح'), findsWidgets);
      await h.settle(60);
    });

    testWidgets('حساب جديد بلا دعوة ينتظر، والقبول يفتح الباب وحده', (t) async {
      final b = MemoryBackend(me: member('u', 'نور', status: 'pending'));
      final h = await AppHarness.open(t, b);
      expect(h.at, Routes.wait);
      await b.setUserStatus('u', 'approved');
      await h.settle();
      expect(h.at, Routes.home);
    });

    testWidgets('لكل حالة رسالتها، ولا شاشة داخلية تُفتح منها', (t) async {
      for (final (status, text) in [
        ('rejected', 'لم'),
        ('suspended', 'موقوف'),
        ('banned', 'محظور'),
      ]) {
        final b = MemoryBackend(me: member('u', 'نور', status: status));
        final h = await AppHarness.open(t, b);
        await h.go(Routes.chats);
        expect(h.at, Routes.wait, reason: status);
        expect(find.textContaining(text), findsWidgets, reason: status);
        expect(find.text('راسل الدعم'), findsOneWidget, reason: status);
      }
    });

    testWidgets('الإيقاف يغلق كل ما فوق الرئيسية فورًا', (t) async {
      final b = _circle()..chats.add(_direct());
      final h = await AppHarness.open(t, b);
      await h.push(Routes.chat('me_x'));
      expect(h.at, '/chat/me_x');
      await b.setUserStatus('me', 'suspended');
      await h.settle();
      expect(h.at, Routes.wait);
      expect(find.text('أهلًا'), findsNothing);
    });

    testWidgets('الخروج يعيد إلى باب الدخول', (t) async {
      final h = await AppHarness.open(t, _circle());
      await h.push(Routes.settings);
      await h.tap('تسجيل الخروج');
      await h.tap('تسجيل الخروج');
      expect(h.at, Routes.enter);
      await h.settle(30);
    });
  });

  group('المنشورات', () {
    testWidgets('المثبّت أولًا ولا يتكرر، والمحظور لا يظهر', (t) async {
      final b = _circle(me: member('me', 'منيب', blockedIds: ['y']))
        ..feed.addAll([_post('a', 'x'), _post('b', 'me'), _post('c', 'y')])
        ..pinnedId = 'a';
      await AppHarness.open(t, b);
      expect(find.text('نص a'), findsOneWidget);
      expect(find.text('ثبّته المدير'), findsOneWidget);
      expect(find.text('نص b'), findsOneWidget);
      expect(find.text('نص c'), findsNothing);
    });

    testWidgets('النشر مرة واحدة، والجمهور المختار يصل إلى الخادم', (t) async {
      final b = _circle();
      final h = await AppHarness.open(t, b);
      await h.push(Routes.compose);
      await h.type('للمقربين');
      await h.tap('الأصدقاء المقربون');
      await h.tester.ensureVisible(find.text('انشر'));
      b.slow = const Duration(milliseconds: 400);
      final button = t.getCenter(find.text('انشر'));
      await t.tapAt(button);
      await t.tapAt(button);
      await t.pump(const Duration(milliseconds: 50));
      await t.tapAt(button);
      await h.settle();
      expect(b.log.where((l) => l.startsWith('post:')), [
        'post:للمقربين:close:[x]:[]',
      ]);
      expect(h.at, Routes.home);
      expect(find.text('للمقربين'), findsOneWidget);
      await h.settle(40);
    });

    testWidgets('مسودة لم تُنشر لا تضيع بلا سؤال', (t) async {
      final h = await AppHarness.open(t, _circle());
      await h.push(Routes.compose);
      await h.type('نص طويل');
      await t.binding.handlePopRoute();
      await h.settle();
      expect(h.at, Routes.compose);
      expect(find.text('إلغاء'), findsOneWidget);
    });

    testWidgets('التفاعل يظهر فورًا، ويعود إن رفضه الخادم', (t) async {
      final b = _circle()..feed.add(_post('a', 'x'));
      final h = await AppHarness.open(t, b);
      await h.tap('أعجبني');
      expect(b.log, contains('react:❤️'));
      expect(find.textContaining('إعجاب واحد'), findsOneWidget);
      b.fail['reactPost'] = CaveError.offline;
      await h.tap('أعجبني');
      expect(find.textContaining('إعجاب واحد'), findsOneWidget);
      await h.settle(60);
    });

    testWidgets('ضغطة طويلة تختار نوع التفاعل', (t) async {
      final b = _circle()..feed.add(_post('a', 'x'));
      final h = await AppHarness.open(t, b);
      await t.longPress(find.text('أعجبني'));
      await h.settle();
      await h.tap(find.bySemanticsLabel('أضحكني'));
      expect(b.log, contains('react:😂'));
    });

    testWidgets('خيارات المنشور بحسب صاحبه ودوره', (t) async {
      Future<void> menu(
        CaveUser me,
        Post p,
        List<String> yes,
        List<String> no,
      ) async {
        final h = await AppHarness.open(t, _circle(me: me)..feed.add(p));
        await h.tap(find.bySemanticsLabel('خيارات المنشور'));
        for (final x in yes) {
          expect(find.text(x), findsWidgets, reason: '${p.id} $x');
        }
        for (final x in no) {
          expect(find.text(x), findsNothing, reason: '${p.id} $x');
        }
      }

      await menu(_me, _post('mine', 'me'), ['تعديل', 'حذف'], ['إبلاغ']);
      await menu(_me, _post('hers', 'x'), ['إبلاغ'], ['حذف', 'تعديل']);
      await menu(_boss, _post('admin', 'x'), ['حذف', 'إبلاغ'], ['تعديل']);
    });

    testWidgets('الرد على رد ينضم إلى أصله، والرد اليتيم لا يختفي', (t) async {
      final b = _circle()
        ..feed.add(_post('a', 'x'))
        ..commentsOf['a'] = const [
          CaveComment(id: '1', authorId: 'x', authorName: 'سارة', text: 'أصل'),
          CaveComment(
            id: '2',
            authorId: 'y',
            authorName: 'علي',
            text: 'فرع',
            parentId: '1',
          ),
          CaveComment(
            id: '3',
            authorId: 'y',
            authorName: 'علي',
            text: 'يتيم',
            parentId: 'gone',
          ),
        ];
      final h = await AppHarness.open(t, b);
      await h.push(Routes.postAt('a'));
      expect(find.text('يتيم'), findsOneWidget);
      await h.tap(find.text('رد').at(1));
      await h.type('شكرًا');
      await h.tap(find.bySemanticsLabel('إرسال'));
      expect(b.log, contains('comment:شكرًا:1:y'));
    });

    testWidgets('منشور محذوف أو خاص أُخرجت منه: رسالة لا خطأ', (t) async {
      final b = _circle();
      final h = await AppHarness.open(t, b);
      await h.push(Routes.postAt('gone'));
      expect(h.title('لم يعد المنشور موجودًا'), findsOneWidget);
      expect(find.byType(PostSlab), findsNothing);
    });
  });

  group('استقلال القراءات', () {
    testWidgets('فشل القصص لا يخفي المنشورات، وفشل المنشورات يُعاد بزر', (
      t,
    ) async {
      final b = _circle()
        ..feed.add(_post('a', 'x'))
        ..fail['stories'] = CaveError.offline;
      final h = await AppHarness.open(t, b);
      expect(find.text('نص a'), findsOneWidget);
      b.fail['posts'] = CaveError.offline;
      final h2 = await AppHarness.open(t, b);
      expect(find.text('نص a'), findsNothing);
      b.fail.clear();
      await h2.tap('إعادة المحاولة');
      expect(find.text('نص a'), findsOneWidget);
      expect(h.at, isNotNull);
    });

    testWidgets('عدد إدارة واحد يفشل فيظهر — وحده', (t) async {
      final b = MemoryBackend(
        me: _boss,
        others: [
          _sara,
          member('n', 'جديد', status: 'pending'),
        ],
      )..fail['openReports'] = CaveError.notAllowed;
      final h = await AppHarness.open(t, b);
      await h.push(Routes.admin);
      expect(find.text('—'), findsOneWidget);
      expect(find.text('جديد'), findsOneWidget);
    });
  });

  group('القصص', () {
    Story story(String id, String author, int hoursAgo) => Story(
      id: id,
      authorId: author,
      authorName: author == 'x' ? 'سارة' : 'منيب',
      caption: 'قصة $id',
      createdAt: nowMs() - hoursAgo * 3600000,
    );

    testWidgets('تتقدم وحدها، وتُسجَّل المشاهدة، وتُغلق بعد الأخيرة', (
      t,
    ) async {
      final b = _circle()
        ..storyList.addAll([story('1', 'x', 3), story('2', 'x', 2)]);
      final h = await AppHarness.open(t, b);
      await h.push(Routes.story('x'));
      expect(find.text('قصة 1'), findsOneWidget);
      await h.settle(60);
      expect(find.text('قصة 2'), findsOneWidget);
      expect(b.log, containsAll(['view:1', 'view:2']));
      await h.settle(75);
      expect(h.at, Routes.home);
    });

    testWidgets('اليسار للتالية، والضغط المطوّل يوقف الوقت', (t) async {
      final b = _circle()
        ..storyList.addAll([story('1', 'x', 3), story('2', 'x', 2)]);
      final h = await AppHarness.open(t, b);
      await h.push(Routes.story('x'));
      final hold = await t.startGesture(const Offset(300, 450));
      await h.settle(90);
      expect(find.text('قصة 1'), findsOneWidget);
      await hold.up();
      await t.tapAt(const Offset(60, 450));
      await h.settle(5);
      expect(find.text('قصة 2'), findsOneWidget);
      await t.tapAt(const Offset(360, 450));
      await h.settle(5);
      expect(find.text('قصة 1'), findsOneWidget);
    });

    testWidgets('المشاهدون لصاحب القصة وحده، والرد لغيره', (t) async {
      final b = _circle()
        ..storyList.addAll([story('m', 'me', 1), story('1', 'x', 2)])
        ..viewsOf['m'] = [StoryView(userId: 'x', at: nowMs())];
      final h = await AppHarness.open(t, b);
      await h.push(Routes.story('me'));
      expect(find.byType(TextField), findsNothing);
      await h.tap(find.textContaining('شاهدها'));
      expect(find.text('سارة'), findsWidgets);
      final h2 = await AppHarness.open(t, b);
      await h2.push(Routes.story('x'));
      await h2.type('جميلة');
      await t.testTextInput.receiveAction(TextInputAction.send);
      await h2.settle();
      expect(b.log, contains('storyReply:1:جميلة'));
    });
  });

  group('المحادثة', () {
    Future<AppHarness> chat(
      WidgetTester t,
      List<Message> messages, {
      Conversation? conversation,
      CaveUser? me,
    }) async {
      final c = conversation ?? _direct();
      final b = _circle(me: me)
        ..chats.add(c)
        ..messagesOf[c.id] = messages;
      final h = await AppHarness.open(t, b);
      await h.push(Routes.chat(c.id));
      return h;
    }

    testWidgets('الأحدث ظاهر، والأقدم يُحمّل عند التمرير فقط', (t) async {
      final h = await chat(t, [
        for (var i = 0; i < 90; i++) _msg('$i', 'x', at: i),
      ]);
      expect(find.text('نص 89'), findsOneWidget);
      expect(h.backend.log, isNot(contains('messages:80')));
      for (var i = 0; i < 3; i++) {
        await t.drag(find.byType(ListView).last, const Offset(0, 5000));
        await h.settle(2);
      }
      expect(h.backend.log, contains('messages:80'));
    });

    testWidgets('القراءة مرة لكل رسالة، ومؤشر الكتابة لا يتكرر', (t) async {
      final h = await chat(t, [_msg('1', 'x')]);
      for (var i = 0; i < 3; i++) {
        h.backend.changed();
        await h.settle(2);
      }
      expect(h.backend.log.where((l) => l == 'read').length, 1);
      for (final s in ['ا', 'اه', 'اهل']) {
        await t.enterText(find.byType(TextField).last, s);
      }
      expect(h.backend.log.where((l) => l == 'typing').length, 1);
    });

    testWidgets('إرسال ورد، وتبقى المسودة إن رُفض الإرسال', (t) async {
      final h = await chat(t, [_msg('1', 'x')]);
      await t.longPress(find.text('نص 1'));
      await h.settle();
      await h.tap('رد');
      await h.type('تمام');
      h.backend.fail['sendMessage'] = CaveError.notAllowed;
      await h.tap(find.bySemanticsLabel('إرسال'));
      expect(find.text('تمام'), findsOneWidget);
      h.backend.fail.clear();
      await h.tap(find.bySemanticsLabel('إرسال'));
      expect(h.backend.log, contains('send:تمام:1'));
      await h.settle(60);
    });

    testWidgets('الفاشلة تُعاد بمعرّفها نفسه', (t) async {
      final h = await chat(t, [_msg('f1', 'me', failed: true)]);
      await h.tap('نص f1');
      await h.tap('أعد الإرسال');
      expect(h.backend.log, contains('retry:f1'));
    });

    testWidgets('الاتصال ظاهر بين اثنين، ولا يظهر في المجموعة', (t) async {
      await chat(t, const []);
      expect(find.text('صوت'), findsOneWidget);
      expect(find.text('فيديو'), findsOneWidget);
      await chat(t, const [], conversation: _group());
      expect(find.text('صوت'), findsNothing);
      expect(find.text('فيديو'), findsNothing);
    });

    testWidgets('من حظرته: لا حقل كتابة ولا اتصال', (t) async {
      await chat(t, const [], me: member('me', 'منيب', blockedIds: ['x']));
      expect(find.byType(TextField), findsNothing);
      expect(find.text('صوت'), findsNothing);
    });

    testWidgets('حذف رسالة غيري لمشرف المجموعة فقط', (t) async {
      for (final (admins, yes) in [
        (['me'], true),
        (['x'], false),
      ]) {
        final h = await chat(t, [
          _msg('1', 'y'),
        ], conversation: _group(admins: admins));
        await t.longPress(find.text('نص 1'));
        await h.settle();
        expect(find.text('احذفها للجميع'), yes ? findsOneWidget : findsNothing);
        expect(find.text('ثبّتها'), yes ? findsOneWidget : findsNothing);
      }
    });

    testWidgets('المثبّتة القديمة تُحمّل ويُنتقل إليها', (t) async {
      final h = await chat(t, [
        for (var i = 0; i < 120; i++) _msg('$i', 'x', at: i),
      ], conversation: _direct(pinned: ['3']));
      expect(find.text('نص 3'), findsOneWidget, reason: 'في الشريط وحده');
      await t.tap(find.text('نص 3'));
      await h.settle(40);
      expect(find.text('نص 3'), findsNWidgets(2));
      await h.settle(30);
    });

    testWidgets('الثبيت والبحث في قائمة المحادثات', (t) async {
      final b = _circle(me: member('me', 'منيب', pinnedConvIds: ['g']))
        ..chats.addAll([_direct(), _group()]);
      final h = await AppHarness.open(t, b);
      await h.go(Routes.chats);
      double y(String x) => t.getTopLeft(find.text(x)).dy;
      expect(y('رحلة الجمعة') < y('سارة'), isTrue);
      await h.type('سار');
      expect(find.text('رحلة الجمعة'), findsNothing);
      expect(find.text('سارة'), findsOneWidget);
    });
  });

  group('المجموعة', () {
    testWidgets('أفعال الإدارة للمشرف، والإخراج بتأكيد', (t) async {
      final b = _circle()..chats.add(_group());
      final h = await AppHarness.open(t, b);
      await h.push(Routes.group('g'));
      await h.tap('سارة');
      await h.tap('إخراج من المجموعة');
      expect(b.log, isNot(contains('removeMember:x')));
      await h.tap('إخراج من المجموعة');
      expect(b.log, contains('removeMember:x'));

      final b2 = _circle()..chats.add(_group(admins: ['x']));
      final h2 = await AppHarness.open(t, b2);
      await h2.push(Routes.group('g'));
      expect(find.text('غيّر الاسم'), findsNothing);
      expect(find.text('رمز الانضمام'), findsNothing);
    });
  });

  group('الصديق والخصوصية', () {
    testWidgets('الأفعال الثلاثة كبيرة وبأسمائها، والرسالة تفتح محادثة', (
      t,
    ) async {
      final h = await AppHarness.open(t, _circle());
      await h.push(Routes.friend('x'));
      for (final x in ['رسالة', 'مكالمة صوتية', 'مكالمة فيديو']) {
        expect(find.text(x), findsOneWidget);
        final box = t.getSize(
          find
              .ancestor(of: find.text(x), matching: find.byType(CavePressable))
              .first,
        );
        expect(box.height, greaterThanOrEqualTo(48));
      }
      await h.tap('رسالة');
      expect(h.at, '/chat/c-x');
    });

    testWidgets('الحظر بتأكيد، ويخفي الاتصال، ويُلغى من المكان نفسه', (
      t,
    ) async {
      final b = _circle();
      final h = await AppHarness.open(t, b);
      await h.push(Routes.friend('x'));
      await h.tap('حظر وكتم وإبلاغ');
      await h.tap('حظر');
      expect(b.log, isNot(contains('block:x')));
      await h.tap('حظر');
      expect(b.log, contains('block:x'));
      expect(find.text('مكالمة صوتية'), findsNothing);
      await h.tap('ألغِ الحظر');
      expect(find.text('مكالمة صوتية'), findsOneWidget);
    });

    testWidgets('قائمة المقربين تُعدّل من الإعدادات', (t) async {
      final b = _circle();
      final h = await AppHarness.open(t, b);
      await h.push(Routes.privateList('closeIds'));
      expect(find.text('سارة'), findsOneWidget);
      await h.tap('أزل');
      expect(b.log, contains('closeIds=[]'));
      expect(find.text('سارة'), findsNothing);
    });
  });

  group('الإشعارات والمكالمات', () {
    testWidgets('الإشعار يفتح هدفه، وتُعلَّم مقروءة مرة واحدة', (t) async {
      final b = _circle()
        ..feed.add(_post('a', 'me'))
        ..inbox.addAll([
          CaveNotification(
            id: '1',
            toId: 'me',
            fromId: 'x',
            fromName: 'سارة',
            kind: 'comment',
            target: 'posts/a',
            createdAt: nowMs(),
          ),
        ]);
      final h = await AppHarness.open(t, b);
      await h.push(Routes.notifications);
      expect(find.text('جديدة'), findsOneWidget);
      expect(b.log.where((l) => l == 'notificationsRead').length, 1);
      await h.tap('سارة: تعليق على منشورك');
      expect(h.at, '/post/all/a');
    });

    testWidgets('المكالمة الواردة تظهر فوق أي شاشة، والرفض يصل', (t) async {
      final b = _circle();
      final h = await AppHarness.open(t, b);
      await h.go(Routes.explore);
      b
        ..callList.add(
          CallDoc(
            id: 'k',
            callerId: 'x',
            callerName: 'سارة',
            calleeId: 'me',
            video: false,
            createdAt: nowMs(),
          ),
        )
        ..changed();
      await h.settle();
      expect(find.text('مكالمة صوتية واردة'), findsOneWidget);
      expect(CallScreen.isOpen, isTrue);
      await h.tap('ارفض');
      expect(b.log, contains('call:k:rejected'));
      expect(h.at, Routes.explore);
      expect(CallScreen.isOpen, isFalse);
    });
  });

  group('الإدارة', () {
    MemoryBackend admin() => MemoryBackend(
      me: _boss,
      others: [
        _ali,
        member('n', 'جديد', status: 'pending'),
      ],
    );

    testWidgets('القبول والحظر بتأكيد، والإلغاء لا يفعل شيئًا', (t) async {
      final b = admin();
      final h = await AppHarness.open(t, b);
      await h.push(Routes.admin);
      expect(find.text('n@test.dz'), findsOneWidget);
      await h.tap('قبول');
      expect(b.log, isNot(contains('n->approved')));
      await h.tap('قبول');
      expect(b.log, contains('n->approved'));
      expect(h.title('لا طلبات معلقة'), findsOneWidget);

      await h.tap(find.text('الأعضاء'));
      await h.tap('علي');
      await h.tap('حظر من الكهف');
      await h.tap('إلغاء');
      expect(b.log, isNot(contains('y->banned')));
      await h.tap('علي');
      await h.tap('حظر من الكهف');
      await h.tap('حظر من الكهف');
      expect(b.log, contains('y->banned'));
      await h.settle(40);
    });

    testWidgets('حذف المحتوى متاح للمنشور لا للرسالة', (t) async {
      final b = admin()
        ..reports.addAll(const [
          Report(
            id: '1',
            kind: 'message',
            targetPath: 'conversations/c/messages/m',
            targetAuthorId: 'y',
          ),
        ]);
      final h = await AppHarness.open(t, b);
      await h.push(Routes.admin);
      await h.tap('البلاغات');
      expect(find.text('أغلق البلاغ'), findsOneWidget);
      expect(find.text('احذف المحتوى'), findsNothing);
    });

    testWidgets('عضو عادي لا يرى الإدارة ولو فتح مسارها', (t) async {
      final h = await AppHarness.open(t, _circle());
      await h.go(Routes.me);
      expect(find.text('إدارة الدائرة'), findsNothing);
      await h.push(Routes.admin);
      expect(find.text('الطلبات'), findsNothing);
    });

    testWidgets('المالك لا يُحظر ولا تُنزع إدارته', (t) async {
      final owner = CaveUser(
        id: 'o',
        name: 'المالك',
        email: 'khaldimounib1@gmail.com',
        role: 'admin',
        status: 'approved',
      );
      final b = MemoryBackend(me: _boss, others: [owner]);
      final h = await AppHarness.open(t, b);
      await h.push(Routes.admin);
      await h.tap(find.text('الأعضاء'));
      await h.tap('المالك');
      expect(find.text('حظر من الكهف'), findsNothing);
      expect(find.text('إزالة الإدارة'), findsNothing);
    });
  });
}
