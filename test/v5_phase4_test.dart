import 'dart:async';

import 'package:alkahf/local_backend.dart';
import 'package:alkahf/models.dart';
import 'package:alkahf/screens_chat.dart';
import 'package:alkahf/screens_group.dart';
import 'package:alkahf/screens_home.dart';
import 'package:alkahf/screens_posts.dart';
import 'package:alkahf/screens_profile.dart';
import 'package:alkahf/screens_stories.dart';
import 'package:alkahf/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

CaveUser _user(
  String id,
  String name, {
  String role = 'member',
  List<String> closeIds = const [],
  List<String> muted = const [],
  List<String> blocked = const [],
}) => CaveUser(
  id: id,
  name: name,
  email: '',
  role: role,
  status: 'approved',
  closeIds: closeIds,
  storyMutedIds: muted,
  blockedIds: blocked,
);

final _me = _user('me', 'منيب', closeIds: ['x']);

/// يسجّل ما تطلبه الشاشات من طبقة البيانات، ويعطيها بيانات ثابتة.
class _Fake extends LocalBackend {
  _Fake(super.prefs);
  final log = <String>[];
  CaveUser self = _me;
  List<CaveUser> members = [_me, _user('x', 'سارة'), _user('y', 'علي')];
  List<Post> feed = [];
  Post? pinned;
  List<CaveComment> commentList = [];
  List<Message> chat = [];
  List<Conversation> convs = [];
  List<Report> reports = [];
  Completer<bool>? publishing;

  @override
  bool get isLocal => false;
  @override
  CaveUser? get currentUser => self;
  @override
  Stream<CaveUser?> authState() => Stream.value(self);
  @override
  Stream<List<CaveUser>> users() => Stream.value(members);
  @override
  Stream<List<Post>> posts({int limit = 20}) => Stream.value(feed);
  @override
  Stream<Post?> pinnedPost() => Stream.value(pinned);
  @override
  Stream<List<Story>> stories() => Stream.value(const []);
  @override
  Stream<List<CaveNotification>> notifications() => Stream.value(const []);
  @override
  Future<bool> createPost(
    String text, {
    String? imageB64,
    String? videoB64,
    List<String> moreImages = const [],
    PostAudience audience = PostAudience.all,
    List<String> visibleTo = const [],
    List<String> mentions = const [],
    String? postId,
  }) {
    log.add('post:$text:${audience.key}:$visibleTo:$mentions');
    return publishing?.future ?? Future.value(true);
  }

  @override
  Future<void> reactPost(Post post, String? emoji) async =>
      log.add('react:$emoji');
  @override
  Future<void> deletePost(Post post) async => log.add('delete:${post.id}');
  @override
  Stream<List<CaveComment>> comments(
    String postId, {
    bool restricted = false,
  }) => Stream.value(commentList);
  @override
  Future<void> addComment(
    Post post,
    String text, {
    String? parentId,
    String? replyToUserId,
  }) async => log.add('comment:$text:$parentId:$replyToUserId');
  @override
  Future<void> viewStory(Story story) async => log.add('view:${story.id}');
  @override
  Future<void> replyStory(Story story, String text) async =>
      log.add('storyReply:${story.id}:$text');
  @override
  Stream<List<StoryView>> storyViews(Story story) =>
      Stream.value(const [StoryView(userId: 'x', at: 1, reaction: '😂')]);
  @override
  Stream<List<Conversation>> conversations() => Stream.value(convs);
  @override
  Stream<List<Message>> messages(String conversationId, {int limit = 40}) =>
      Stream.value(
        chat.length <= limit ? chat : chat.sublist(chat.length - limit),
      );
  @override
  Stream<Message?> message(String conversationId, String messageId) =>
      Stream.value(chat.where((m) => m.id == messageId).firstOrNull);
  @override
  Future<void> markConversationRead(
    String conversationId, {
    List<Message> visible = const [],
  }) async {}
  @override
  Future<void> togglePinMessage(Conversation c, Message m) async =>
      log.add('pin:${m.id}');
  @override
  Future<void> removeGroupMember(Conversation group, CaveUser user) async =>
      log.add('remove:${user.id}');
  @override
  Future<void> report({
    required String kind,
    required String targetId,
    required String targetPath,
    required String authorId,
    required String authorName,
    required String reason,
    String note = '',
    String excerpt = '',
  }) async => log.add('report:$kind:$targetPath:$reason:$excerpt');
  @override
  Stream<List<Report>> openReports() => Stream.value(reports);
  @override
  Future<void> closeReport(Report r, {required bool removeContent}) async =>
      log.add('close:${r.id}:$removeContent');
  @override
  Stream<List<CaveUser>> pendingUsers() => Stream.value(const []);
}

Future<_Fake> _fake() async {
  SharedPreferences.setMockInitialValues({'onboarding_done': true});
  return _Fake(await SharedPreferences.getInstance());
}

Future<void> _show(WidgetTester t, Widget child) async {
  await t.pumpWidget(
    MaterialApp(
      theme: caveTheme(),
      builder: (_, c) =>
          Directionality(textDirection: TextDirection.rtl, child: c!),
      home: child,
    ),
  );
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

Post _post(
  String id,
  String author, {
  PostAudience audience = PostAudience.all,
}) => Post(
  id: id,
  authorId: author,
  authorName: author,
  text: 'نص $id',
  audience: audience,
  createdAt: 1,
);

Story _story(String id, String author, int at) => Story(
  id: id,
  authorId: author,
  authorName: author,
  caption: 'قصة $id',
  createdAt: at,
);

Message _msg(int i, {String from = 'x'}) => Message(
  id: 'm$i',
  senderId: from,
  senderName: from,
  text: 'رسالة رقم $i',
  readBy: [from],
  createdAt: i + 1,
);

/// رموز التفاعل صور مجسّمة منذ التصميم الجديد، لا نص.
Finder _reaction(String emoji) =>
    find.byWidgetPredicate((w) => w is ReactionIcon && w.emoji == emoji);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('المنطق', () {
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

    test('الردود تحت أصلها، والرد اليتيم لا يختفي', () {
      CaveComment c(String id, [String? parent]) => CaveComment(
        id: id,
        authorId: 'a',
        authorName: 'a',
        text: id,
        parentId: parent,
      );
      final out = threadComments([c('1'), c('2'), c('3', '1'), c('4', 'حذف')]);
      expect(
        [for (final (x, r) in out) '${x.id}$r'],
        ['1false', '3true', '2false', '4false'],
      );
    });

    test('الإشارة إلى الاسم الأطول لا تشمل الأقصر', () {
      final users = [_user('a', 'علي'), _user('b', 'علي حسن')];
      expect(mentionedIds('مرحبا @علي حسن', users), ['b']);
      expect(mentionedIds('@علي و @علي حسن', users), ['b', 'a']);
      expect(mentionedIds('علي بلا علامة', users), isEmpty);
    });

    test('القصص: قصصي أولًا، والمكتوم والمحظور لا يظهران', () {
      final me = _user('me', 'م', muted: ['mut'], blocked: ['blk']);
      final out = groupStories([
        _story('1', 'x', 10),
        _story('2', 'x', 5),
        _story('3', 'y', 20),
        _story('4', 'me', 1),
        _story('5', 'mut', 99),
        _story('6', 'blk', 99),
      ], me);
      expect(
        [for (final g in out) g.map((s) => s.id).join()],
        ['4', '3', '21'],
      );
    });

    test('وصلت: للطرف الآخر كله، ولا تلغي «قُرئت» أو «فشل»', () {
      Conversation c(int at) => Conversation(
        id: 'c',
        members: const ['me', 'x'],
        delivered: {'x': at},
      );
      final m = _msg(9, from: 'me');
      expect(deliveryState(m, null), MessageState.sent);
      expect(deliveryState(m, c(9)), MessageState.sent);
      expect(deliveryState(m, c(10)), MessageState.delivered);
      final read = Message.fromMap('r', {
        ...m.toMap(),
        'readBy': ['me', 'x'],
      });
      expect(deliveryState(read, c(10)), MessageState.read);
      final failed = Message.fromMap('f', m.toMap(), failed: true);
      expect(deliveryState(failed, c(10)), MessageState.failed);
    });

    test('البحث: الأحدث أولًا دون المحذوف', () {
      final all = [
        _msg(1),
        Message.fromMap('d', {..._msg(2).toMap(), 'deleted': true}),
        _msg(12),
      ];
      expect([for (final m in searchMessages(all, 'رقم')) m.id], ['m12', 'm1']);
      expect(searchMessages(all, '  '), isEmpty);
    });
  });

  group('المنشورات', () {
    testWidgets('النشر مرة واحدة رغم اللمس المكرر، وبالجمهور المختار', (
      t,
    ) async {
      final b = await _fake()
        ..publishing = Completer<bool>();
      await _show(t, ComposerScreen(backend: b, me: _me));
      await t.enterText(find.byType(TextField), 'أهلًا @سارة');
      await t.tap(find.byTooltip('من يرى المنشور؟'));
      await t.pumpAndSettle();
      await t.tap(find.text('المقربون'));
      await t.pumpAndSettle();
      await t.tap(find.text('انشر'));
      await t.pump();
      await t.tap(find.text('جارٍ النشر…'), warnIfMissed: false);
      await t.pump();
      expect(b.log, ['post:أهلًا @سارة:close:[]:[x]']);
      b.publishing!.complete(false);
      await t.pump();
      expect(find.textContaining('سيُنشر تلقائيًا'), findsOneWidget);
    });

    testWidgets('خيارات المنشور بحسب صاحبه ودوره', (t) async {
      final b = await _fake();
      Future<Set<String>> options(CaveUser me, Post post) async {
        await _show(
          t,
          Scaffold(
            body: PostCard(key: UniqueKey(), backend: b, me: me, post: post),
          ),
        );
        await t.tap(find.byTooltip('خيارات المنشور'));
        await t.pumpAndSettle();
        final found = {
          for (final s in [
            'تعديل',
            'حذف',
            'إبلاغ',
            'مشاركة في محادثة',
            'تثبيت أعلى الرئيسية',
          ])
            if (find.text(s).evaluate().isNotEmpty) s,
        };
        await t.tapAt(const Offset(5, 500));
        await t.pumpAndSettle();
        return found;
      }

      final admin = _user('me', 'م', role: 'admin');
      expect(await options(_me, _post('1', 'me')), {
        'تعديل',
        'حذف',
        'مشاركة في محادثة',
      });
      expect(await options(_me, _post('2', 'x')), {
        'إبلاغ',
        'مشاركة في محادثة',
      });
      expect(
        await options(_me, _post('3', 'x', audience: PostAudience.close)),
        {'إبلاغ'},
      );
      expect(await options(admin, _post('4', 'x')), {
        'إبلاغ',
        'حذف',
        'مشاركة في محادثة',
        'تثبيت أعلى الرئيسية',
      });
    });

    testWidgets('ضغطة طويلة تختار رمز التفاعل', (t) async {
      final b = await _fake();
      await _show(
        t,
        Scaffold(
          body: PostCard(backend: b, me: _me, post: _post('1', 'x')),
        ),
      );
      await t.longPress(find.bySemanticsLabel(RegExp('^تفاعل')));
      await t.pumpAndSettle();
      await t.tap(_reaction('😂'));
      await t.pumpAndSettle();
      expect(b.log, ['react:😂']);
    });

    testWidgets('المثبّت أول الرئيسية ولا يتكرر', (t) async {
      final b = await _fake()
        ..feed = [_post('new', 'x'), _post('pin', 'x')]
        ..pinned = _post('pin', 'x');
      t.view.physicalSize = const Size(1200, 4000);
      addTearDown(t.view.reset);
      await _show(t, FeedScreen(backend: b, me: _me));
      expect(find.text('نص pin'), findsOneWidget);
      expect(find.text('منشور مثبّت'), findsOneWidget);
      expect(
        t.getTopLeft(find.text('نص pin')).dy,
        lessThan(t.getTopLeft(find.text('نص new')).dy),
      );
      await t.pump(const Duration(seconds: 2));
    });

    testWidgets('الرد على رد ينضم إلى التعليق الأصلي ويُشعر صاحبه', (t) async {
      final b = await _fake()
        ..commentList = const [
          CaveComment(id: 'c1', authorId: 'y', authorName: 'علي', text: 'أصل'),
          CaveComment(
            id: 'c2',
            authorId: 'x',
            authorName: 'سارة',
            text: 'رد',
            parentId: 'c1',
          ),
        ];
      await _show(
        t,
        CommentsScreen(backend: b, me: _me, post: _post('1', 'me')),
      );
      await t.tap(find.widgetWithText(InkWell, 'رد').last);
      await t.pump();
      expect(find.text('رد على سارة'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'شكرًا');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pump();
      expect(b.log, ['comment:شكرًا:c1:x']);
    });
  });

  group('القصص', () {
    testWidgets('تقدّم تلقائي وبعد الأخيرة إغلاق دون إغلاق ما تحته', (t) async {
      final b = await _fake();
      await _show(
        t,
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => openStories(context, b, _me, [
                _story('a', 'x', 1),
                _story('b', 'x', 2),
              ]),
              child: const Text('افتح'),
            ),
          ),
        ),
      );
      await t.tap(find.text('افتح'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('قصة a'), findsOneWidget);
      await t.pump(const Duration(seconds: 6));
      await t.pump();
      expect(find.text('قصة b'), findsOneWidget);
      expect(b.log, ['view:a', 'view:b']);
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(seconds: 6));
      await t.pumpAndSettle();
      expect(find.text('افتح'), findsOneWidget);
      expect(find.byType(StoryViewer), findsNothing);
    });

    testWidgets('المشاهدون لصاحب القصة، والرد لغيره', (t) async {
      final b = await _fake();
      await _show(
        t,
        StoryViewer(stories: [_story('a', 'x', 1)], backend: b, me: _me),
      );
      expect(find.textContaining('شاهدها'), findsNothing);
      await t.enterText(find.byType(TextField), 'جميلة');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pump();
      expect(b.log, contains('storyReply:a:جميلة'));

      await t.pumpWidget(const SizedBox());
      await _show(
        t,
        StoryViewer(stories: [_story('z', 'me', 1)], backend: b, me: _me),
      );
      expect(find.byType(TextField), findsNothing);
      await t.tap(find.text('شاهدها 1'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('سارة'), findsOneWidget);
      expect(_reaction('😂'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  });

  group('المحادثة والمجموعة', () {
    Conversation group({List<String> admins = const ['me']}) => Conversation(
      id: 'g',
      members: const ['me', 'x', 'y'],
      title: 'الرحلة',
      isGroup: true,
      adminIds: admins,
      pinnedIds: const ['m5'],
    );
    Future<_Fake> open(WidgetTester t, Conversation g) async {
      final b = await _fake()
        ..convs = [g]
        ..chat = [for (var i = 0; i < 120; i++) _msg(i)];
      await _show(
        t,
        ChatScreen(
          backend: b,
          me: _me,
          other: _user('g', 'اسم قديم'),
          conversationId: 'g',
          isGroup: true,
        ),
      );
      return b;
    }

    testWidgets('العنوان حي، والمثبتة القديمة تُحمّل ويُنتقل إليها', (t) async {
      await open(t, group());
      expect(find.text('الرحلة'), findsOneWidget);
      expect(find.text('اسم قديم'), findsNothing);
      expect(find.text('رسالة رقم 5'), findsOneWidget, reason: 'الشريط');
      await t.tap(find.text('رسالة رقم 5'));
      for (var i = 0; i < 60; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('رسالة رقم 5'), findsNWidgets(2));
      expect(find.text('رسالة رقم 119'), findsNothing);
    });

    testWidgets('التثبيت والحذف للمشرف، والبلاغ للجميع', (t) async {
      var b = await open(t, group(admins: const ['x']));
      await t.longPress(find.text('رسالة رقم 119'));
      await t.pumpAndSettle();
      expect(find.text('تثبيت'), findsNothing);
      expect(find.text('حذف للجميع'), findsNothing);
      await t.tap(find.text('إبلاغ'));
      await t.pumpAndSettle();
      await t.tap(find.text('إزعاج متكرر'));
      await t.pump();
      await t.tap(find.text('أرسل البلاغ'));
      await t.pumpAndSettle();
      expect(b.log, [
        'report:message:conversations/g/messages/m119:spam:رسالة رقم 119',
      ]);

      await t.pumpWidget(const SizedBox());
      b = await open(t, group());
      await t.longPress(find.text('رسالة رقم 119'));
      await t.pumpAndSettle();
      expect(find.text('حذف للجميع'), findsOneWidget);
      await t.tap(find.text('تثبيت'));
      await t.pumpAndSettle();
      expect(b.log, ['pin:m119']);
    });

    testWidgets('إدارة الأعضاء للمشرف فقط وبتأكيد', (t) async {
      t.view.physicalSize = const Size(1200, 4000);
      addTearDown(t.view.reset);
      final b = await _fake()
        ..convs = [
          group(admins: const ['x']),
        ];
      Future<void> show() => _show(
        t,
        GroupInfoScreen(
          key: UniqueKey(),
          backend: b,
          me: _me,
          conversationId: 'g',
        ),
      );
      await show();
      expect(find.byTooltip('إدارة العضو'), findsNothing);
      expect(find.text('إنشاء رمز'), findsNothing);
      expect(find.text('مغادرة المجموعة'), findsOneWidget);

      b.convs = [group()];
      await show();
      expect(find.text('إنشاء رمز'), findsOneWidget);
      await t.tap(find.byTooltip('إدارة العضو').first);
      await t.pumpAndSettle();
      await t.tap(find.text('إخراج من المجموعة'));
      await t.pumpAndSettle();
      expect(b.log, isEmpty);
      await t.tap(find.text('إخراج'));
      await t.pumpAndSettle();
      expect(b.log, ['remove:x']);
    });
  });

  testWidgets('المدير: حذف المحتوى متاح للمنشور لا للرسالة', (t) async {
    t.view.physicalSize = const Size(1200, 3000);
    addTearDown(t.view.reset);
    final b = await _fake()
      ..self = _user('me', 'م', role: 'admin')
      ..reports = const [
        Report(
          id: 'r1',
          kind: 'message',
          targetPath: 'conversations/a/messages/b',
          targetAuthorId: 'x',
          targetAuthorName: 'سارة',
        ),
        Report(
          id: 'r2',
          kind: 'post',
          targetPath: 'posts/p',
          targetAuthorId: 'y',
          targetAuthorName: 'علي',
          excerpt: 'كلام مسيء',
        ),
      ];
    await _show(t, AdminScreen(backend: b));
    await t.tap(find.text('البلاغات'));
    await t.pumpAndSettle();
    expect(find.text('إغلاق دون حذف'), findsNWidgets(2));
    expect(find.textContaining('لم يتحقق منه الخادم'), findsOneWidget);
    await t.tap(find.text('حذف المحتوى'));
    await t.pumpAndSettle();
    await t.tap(find.text('تأكيد'));
    await t.pumpAndSettle();
    expect(b.log, ['close:r2:true']);
  });
}
