import 'dart:convert';

import 'package:alkahf/app/router.dart';
import 'package:alkahf/core/design/arch.dart';
import 'package:alkahf/core/design/tokens.dart';
import 'package:alkahf/core/errors.dart';
import 'package:alkahf/data/backend.dart' show nowMs;
import 'package:alkahf/domain/models.dart';
import 'package:alkahf/features/auth/presentation/entrance_screen.dart';
import 'package:alkahf/features/calls/presentation/call_screen.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/memory_backend.dart';
import 'preview_support.dart';

/// كل شاشات التطبيق الحقيقي على 320 و412 بالمظهرين، ومع خط مكبّر.
/// أي تجاوز لحدود الشاشة يُسقط الاختبار. الأسماء والنصوص هنا عينات معاينة
/// ولا يوجد منها شيء في lib/.
///
/// PREVIEW_OUT=/path flutter test test/design/preview_test.dart  ← يحفظ الصور
void main() {
  late List<String> scenes;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadDeclaredFonts();
    // إضافة القرب أصلية ولا وجود لها هنا؛ نعاين شكل الشاشة قبل البحث فقط.
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final name in ['nearby_connections', 'nearby_connections/events']) {
      messenger.setMockMethodCallHandler(
        MethodChannel(name),
        (_) async => null,
      );
    }
  });

  int ago(num minutes) => nowMs() - (minutes * 60000).round();

  MemoryBackend circle({bool empty = false}) {
    final me = member(
      'me',
      'منيب',
      role: 'admin',
      bio: 'باب الكهف مفتوح لكم.',
      seenMinutesAgo: 0,
      closeIds: ['s', 'y'],
      pinnedConvIds: ['g'],
    );
    if (empty) return MemoryBackend(me: me);
    final b = MemoryBackend(
      me: me,
      others: [
        member(
          'y',
          'ياسين',
          bio: 'أصوّر الجبال وأتأخر عن المواعيد.',
          seenMinutesAgo: 1,
        ),
        member('s', 'سارة', bio: 'قهوة وكتب', seenMinutesAgo: 2),
        member('a', 'أمين', seenMinutesAgo: 130),
        member('h', 'هدى', seenMinutesAgo: 3000),
        member('k', 'كريم', status: 'pending'),
        member('l', 'عبد الرحمن بن عبد العزيز', status: 'pending'),
      ],
    );
    Post post(
      String id,
      String by,
      String name,
      String text,
      num at, {
      String? image,
      int likes = 0,
      int comments = 0,
      PostAudience audience = PostAudience.all,
      int images = 0,
    }) => Post(
      id: id,
      authorId: by,
      authorName: name,
      text: text,
      imageB64: image,
      imageCount: images,
      likes: ['me', 's', 'a', 'h', 'y'].take(likes).toList(),
      reactions: const {'s': '🔥', 'a': '😂'},
      commentCount: comments,
      audience: audience,
      createdAt: ago(at),
    );
    b.feed.addAll([
      post(
        'p1',
        'y',
        'ياسين',
        'وصلنا قبل الغروب بقليل. المكان أهدأ مما توقعت، والجو بارد.',
        12,
        image: scenes[0],
        likes: 4,
        comments: 2,
      ),
      post(
        'p2',
        's',
        'سارة',
        'من عنده كتاب جيد لنهاية الأسبوع؟',
        900,
        likes: 0,
        comments: 1,
        audience: PostAudience.close,
      ),
      post(
        'p3',
        'me',
        'منيب',
        'لقاؤنا يوم الجمعة بعد العصر، المكان نفسه. من سيتأخر فليكتب هنا.',
        4000,
        likes: 5,
      ),
      post('p4', 'a', 'أمين', '', 5000, image: scenes[1], images: 4, likes: 2),
    ]);
    b.images.addAll({'p4/1': scenes[2]});
    b.pinnedId = 'p3';
    b.commentsOf['p1'] = [
      CaveComment(
        id: 'c1',
        authorId: 's',
        authorName: 'سارة',
        text: 'خذوا معكم معاطف، الليل هناك قاسٍ.',
        createdAt: ago(9),
      ),
      CaveComment(
        id: 'c2',
        authorId: 'y',
        authorName: 'ياسين',
        text: 'متأخرة جدًا',
        parentId: 'c1',
        createdAt: ago(5),
      ),
    ];
    Story story(
      String id,
      String by,
      String name,
      num at, {
      String? image,
      String text = '',
      int bg = 0,
    }) => Story(
      id: id,
      authorId: by,
      authorName: name,
      imageB64: image,
      caption: text,
      background: bg,
      createdAt: ago(at),
    );
    b.storyList.addAll([
      story(
        't1',
        'y',
        'ياسين',
        60,
        image: scenes[0],
        text: 'آخر ضوء قبل النزول',
      ),
      story('t2', 's', 'سارة', 180, text: 'صباح الخير من الشرفة', bg: 1),
      story('t3', 'a', 'أمين', 300, image: scenes[1]),
      story('t4', 'me', 'منيب', 500, text: 'الباب مفتوح', bg: 3),
      story('t5', 'me', 'منيب', 3000, image: scenes[3]),
      story('t6', 'me', 'منيب', 6000, text: 'أول يوم في الكهف', bg: 0),
    ]);
    b.viewsOf['t4'] = [StoryView(userId: 'y', at: ago(20), reaction: '❤️')];
    b.chats.addAll([
      Conversation(
        id: 'c1',
        members: const ['me', 'y'],
        lastText: 'انتظرني عند الباب',
        lastAt: ago(3),
        lastSenderId: 'y',
        unread: const {'me': 2},
        pinnedIds: const ['m2'],
        typing: {'y': nowMs() + 60000},
      ),
      Conversation(
        id: 'g',
        members: const ['me', 's', 'y', 'a'],
        title: 'رحلة الجمعة',
        isGroup: true,
        adminIds: const ['me'],
        lastText: 'أنا أحضر القهوة',
        lastSenderId: 's',
        lastAt: ago(90),
        unread: const {'me': 5},
      ),
      Conversation(
        id: 'c2',
        members: const ['me', 's'],
        lastText: 'تمام، نلتقي هناك',
        lastSenderId: 'me',
        lastAt: ago(200),
      ),
      Conversation(
        id: 'c3',
        members: const ['me', 'a'],
        lastText: 'رسالة صوتية',
        lastSenderId: 'a',
        lastAt: ago(1700),
        mutedBy: const ['me'],
      ),
    ]);
    Message msg(
      String id,
      String by,
      String text,
      num at, {
      String kind = 'text',
      String? image,
      String? reply,
      String replyText = '',
      bool pending = false,
      bool failed = false,
      bool read = false,
      Map<String, String> reactions = const {},
      String file = '',
    }) => Message(
      id: id,
      senderId: by,
      senderName: by,
      text: text,
      kind: kind,
      imageB64: image,
      replyToId: reply,
      replyText: replyText,
      pending: pending,
      failed: failed,
      readBy: [by, if (read) 'y'],
      reactions: reactions,
      durationMs: 14000,
      fileName: file,
      createdAt: ago(at),
    );
    b.messagesOf['c1'] = [
      msg('m1', 'y', 'وصلت؟', 40),
      msg('m2', 'me', 'نعم، قبل ربع ساعة', 38, read: true),
      msg(
        'm3',
        'y',
        '',
        37,
        kind: 'image',
        image: scenes[0],
        reactions: const {'me': '❤️'},
      ),
      msg('m4', 'y', '', 36, kind: 'voice'),
      msg(
        'm5',
        'me',
        'أجمل من الصورة بكثير',
        30,
        reply: 'm4',
        replyText: 'رسالة صوتية',
        read: true,
      ),
      msg('m6', 'me', '', 20, kind: 'file', file: 'خريطة الطريق.pdf'),
      msg('m7', 'me', 'انتظرني عند الباب', 3, pending: true),
      msg('m8', 'me', 'هل تسمعني؟', 2, failed: true),
    ];
    b.messagesOf['g'] = [
      msg('g1', 's', 'أنا أحضر القهوة', 95),
      msg('g2', 'a', 'وأنا الخبز', 92),
      msg('g3', 'me', 'اتفقنا', 91),
    ];
    b.logOf['g'] = [
      GroupLogEntry(
        actorName: 'منيب',
        action: 'add',
        targetName: 'أمين',
        at: ago(3000),
      ),
      GroupLogEntry(
        actorName: 'سارة',
        action: 'rename',
        targetName: 'رحلة الجمعة',
        at: ago(4000),
      ),
    ];
    b.groupCodes['g'] = 'G7K2QX';
    CaveNotification note(
      String id,
      String by,
      String name,
      String kind,
      String target,
      num at, {
      bool read = false,
    }) => CaveNotification(
      id: id,
      toId: 'me',
      fromId: by,
      fromName: name,
      kind: kind,
      target: target,
      read: read,
      createdAt: ago(at),
    );
    b.inbox.addAll([
      note('n1', 's', 'سارة', 'comment', 'posts/p3', 4),
      note('n2', 'y', 'ياسين', 'message', 'conversations/c1', 6),
      note('n3', 'y', 'ياسين', 'message', 'conversations/c1', 7),
      note('n4', 'a', 'أمين', 'like', 'posts/p3', 400, read: true),
      note('n5', 'h', 'هدى', 'mention', 'posts/p1', 2000, read: true),
    ]);
    CallDoc call(
      String id,
      String from,
      String to,
      String status,
      num at, {
      int seconds = 0,
      bool video = false,
    }) => CallDoc(
      id: id,
      callerId: from,
      callerName: from,
      calleeId: to,
      status: status,
      video: video,
      createdAt: ago(at),
      acceptedAt: seconds == 0 ? 0 : ago(at),
      endedAt: seconds == 0 ? ago(at) : ago(at) + seconds * 1000,
    );
    b.callList.addAll([
      call('k1', 'y', 'me', 'ended', 70, seconds: 267),
      call('k2', 's', 'me', 'missed', 300, video: true),
      call('k3', 'me', 'a', 'rejected', 1800),
    ]);
    b.reports.add(
      Report(
        id: 'r1',
        kind: 'post',
        targetPath: 'posts/p4',
        targetAuthorId: 'a',
        targetAuthorName: 'أمين',
        reporterName: 'هدى',
        reason: 'privacy',
        excerpt: 'صورة المجموعة',
        note: 'لم يستأذنوا',
        at: ago(50),
      ),
    );
    b.inviteList.addAll([
      const Invite(code: 'KAHF7Q2M', maxUses: 5, uses: 2),
      const Invite(code: 'KAHF3M9P', maxUses: 1, uses: 1),
      const Invite(code: 'KAHF8R4T', revoked: true),
    ]);
    b.audit.addAll([
      AuditEntry(
        id: 'u1',
        actorName: 'منيب',
        targetName: 'هدى',
        fromStatus: 'pending',
        toStatus: 'approved',
        at: ago(3000),
      ),
      AuditEntry(
        id: 'u2',
        actorName: 'منيب',
        targetName: 'سارة',
        fromStatus: '',
        toStatus: '',
        action: 'promote',
        at: ago(5000),
      ),
    ]);
    return b;
  }

  MemoryBackend account(String status) =>
      MemoryBackend(me: member('k', 'كريم', status: status))
        ..emailVerified = false;

  Future<void> tab(AppHarness h, String label) => h.tap(find.text(label));

  /// اسم الصورة ← الخادم، والطريق إلى الشاشة.
  final screens =
      <String, (MemoryBackend Function(), Future<void> Function(AppHarness))>{
        'login': (() => MemoryBackend(), (h) => h.settle(30)),
        'sign_up': (() => MemoryBackend(), (h) => h.push(Routes.join)),
        'pending': (() => account('pending'), (h) async {}),
        'suspended': (() => account('suspended'), (h) async {}),
        'feed': (circle, (h) async {}),
        'feed_empty': (() => circle(empty: true), (h) async {}),
        'feed_error': (
          () => circle()
            ..fail['posts'] = CaveError.offline
            ..fail['pinnedPost'] = CaveError.offline,
          (h) async {},
        ),
        'compose': (circle, (h) => h.push(Routes.compose)),
        'post': (circle, (h) => h.push(Routes.postAt('p1'))),
        'album': (circle, (h) => h.push(Routes.postAt('p4'))),
        'saved_empty': (circle, (h) => h.push(Routes.saved)),
        'explore': (circle, (h) => h.go(Routes.explore)),
        'stories': (circle, (h) => h.go(Routes.stories)),
        'story': (circle, (h) => h.push(Routes.story('y'))),
        'story_mine': (circle, (h) => h.push(Routes.story('me'))),
        'story_new': (circle, (h) => h.push(Routes.storyNew)),
        'story_archive': (circle, (h) => h.push(Routes.storyArchive)),
        'messages': (circle, (h) => h.go(Routes.chats)),
        'messages_empty': (
          () => circle(empty: true),
          (h) => h.go(Routes.chats),
        ),
        'chat': (circle, (h) => h.push(Routes.chat('c1'))),
        'chat_group': (circle, (h) => h.push(Routes.chat('g'))),
        'group': (circle, (h) => h.push(Routes.group('g'))),
        'new_group': (circle, (h) => h.push(Routes.newGroup)),
        'friend': (circle, (h) => h.push(Routes.friend('y'))),
        'me': (circle, (h) => h.go(Routes.me)),
        'edit_profile': (circle, (h) => h.push(Routes.editProfile)),
        'settings': (circle, (h) => h.push(Routes.settings)),
        'close_list': (circle, (h) => h.push(Routes.privateList('closeIds'))),
        'calls': (circle, (h) => h.push(Routes.calls)),
        'notifications': (circle, (h) => h.push(Routes.notifications)),
        'nearby': (circle, (h) => h.push(Routes.nearby)),
        'admin': (circle, (h) => h.push(Routes.admin)),
        'admin_members': (
          circle,
          (h) async {
            await h.push(Routes.admin);
            await tab(h, 'الأعضاء');
          },
        ),
        'admin_reports': (
          circle,
          (h) async {
            await h.push(Routes.admin);
            await tab(h, 'البلاغات');
          },
        ),
        'admin_invites': (
          circle,
          (h) async {
            await h.push(Routes.admin);
            await tab(h, 'الدعوات');
          },
        ),
        'admin_log': (
          circle,
          (h) async {
            await h.push(Routes.admin);
            await tab(h, 'السجل');
          },
        ),
      };

  Future<void> loadScenes(WidgetTester tester) => tester.runAsync(() async {
    scenes = [
      for (var i = 0; i < 4; i++) base64Encode((await sampleScene(i)).bytes),
    ];
  });

  Future<AppHarness> show(
    WidgetTester tester,
    String name,
    Size size,
    ThemeMode theme, {
    double scale = 1,
    bool still = false,
  }) async {
    final (backend, open) = screens[name]!;
    final h = await AppHarness.open(
      tester,
      backend(),
      size: size,
      theme: theme,
      textScale: scale,
      still: still,
      wrap: (app) => RepaintBoundary(key: boundary, child: app),
    );
    await open(h);
    // فك ترميز الصور يحدث خارج ساعة الاختبار.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await h.settle(3);
    return h;
  }

  for (final (label, size) in [
    ('320', const Size(320, 690)),
    ('412', const Size(412, 892)),
  ]) {
    for (final theme in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('كل الشاشات $label ${theme.name}', (tester) async {
        await loadScenes(tester);
        for (final name in screens.keys) {
          await show(tester, name, size, theme);
          expect(tester.takeException(), isNull, reason: name);
          await shoot(tester, '${name}_${label}_${theme.name}');
        }
      });
    }
  }

  testWidgets('خط النظام المكبّر 1.3 على 320 لا يكسر شاشة', (tester) async {
    await loadScenes(tester);
    for (final name in screens.keys) {
      await show(
        tester,
        name,
        const Size(320, 690),
        ThemeMode.light,
        scale: 1.3,
      );
      expect(tester.takeException(), isNull, reason: name);
      await shoot(tester, 'scaled/$name');
    }
  });

  testWidgets('تقليل الحركة: لا مقدمة ولا حركة مستمرة', (tester) async {
    await loadScenes(tester);
    for (final name in screens.keys) {
      // مؤقت القصة عدّاد وقت لا حركة زخرفية، فيبقى.
      if (name.startsWith('story') && name != 'story_archive') continue;
      await show(
        tester,
        name,
        const Size(412, 892),
        ThemeMode.light,
        still: true,
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isFalse, reason: name);
    }
  });

  for (final (name, phase, video) in [
    ('call_ringing', CallPhase.ringing, false),
    ('call_connected', CallPhase.connected, false),
    ('call_incoming', CallPhase.incoming, true),
    ('call_video', CallPhase.connecting, true),
  ]) {
    testWidgets('شكل المكالمة: $name', (tester) async {
      for (final (label, size, tokens) in [
        ('320_light', const Size(320, 690), CaveTokens.light),
        ('412_light', const Size(412, 892), CaveTokens.light),
        ('412_dark', const Size(412, 892), CaveTokens.dark),
      ]) {
        tester.view
          ..devicePixelRatio = 2
          ..physicalSize = size * 2;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          previewApp(
            CallStage(
              key: UniqueKey(),
              name: 'ياسين',
              phase: phase,
              status: phase == CallPhase.connected
                  ? 'المكالمة متصلة  4:27'
                  : phase == CallPhase.incoming
                  ? 'مكالمة فيديو واردة'
                  : 'يرنّ عند ياسين',
              video: video,
              camera: video,
              onMute: () {},
              onSpeaker: () {},
              onCamera: () {},
              onFlip: () {},
              onEnd: () {},
              onAccept: () {},
              onReject: () {},
            ),
            tokens: tokens,
            textScale: label.startsWith('320') ? 1.3 : 1,
          ),
        );
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(tester.takeException(), isNull, reason: label);
        await shoot(tester, '${name}_$label');
      }
      // الصدى يتحرك ما دام يرن، ويسكن عند الاتصال.
      expect(tester.hasRunningAnimations, phase != CallPhase.connected);
    });
  }

  testWidgets('الشعار واضح بحجم أيقونة الهاتف وبلون واحد', (tester) async {
    tester.view
      ..devicePixelRatio = 2
      ..physicalSize = const Size(640, 220) * 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      previewApp(
        const Material(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              CaveMark(size: 180),
              CaveMark(size: 72),
              CaveMark(size: 48),
              CaveMark(size: 28),
              CaveMark(size: 120, mono: true),
            ],
          ),
        ),
        tokens: CaveTokens.light,
      ),
    );
    await shoot(tester, 'logo');
  });

  testWidgets('المقدمة: تكتمل خلال 3 ثوانٍ وتُتخطى بلمسة', (tester) async {
    tester.view
      ..devicePixelRatio = 2
      ..physicalSize = const Size(360, 780) * 2;
    addTearDown(tester.view.reset);
    Widget intro() => EntranceScreen(
      key: UniqueKey(),
      onSignIn: (_, _) {},
      onGoogle: () {},
      onForgot: () {},
      onCreateAccount: () {},
    );
    await tester.pumpWidget(previewApp(intro(), tokens: CaveTokens.light));
    for (var f = 0; f <= 100; f++) {
      await shoot(tester, 'intro/${f.toString().padLeft(3, '0')}');
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(tester.widget<Opacity>(find.byType(Opacity).at(1)).opacity, 1);

    await tester.pumpWidget(previewApp(intro(), tokens: CaveTokens.light));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tapAt(const Offset(180, 400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));
    expect(tester.widget<Opacity>(find.byType(Opacity).at(1)).opacity, 1);
  });
}
