import 'package:alkahf/core/design/arch.dart';
import 'package:alkahf/core/design/tokens.dart';
import 'package:alkahf/features/admin/presentation/admin_screen.dart';
import 'package:alkahf/features/auth/presentation/entrance_screen.dart';
import 'package:alkahf/features/auth/presentation/pending_screen.dart';
import 'package:alkahf/features/calls/presentation/call_screen.dart';
import 'package:alkahf/features/chat/presentation/chat_screen.dart';
import 'package:alkahf/features/feed/presentation/feed_screen.dart';
import 'package:alkahf/features/profile/presentation/friend_screen.dart';
import 'package:alkahf/features/shell/presentation/nav_bar.dart';
import 'package:alkahf/features/stories/presentation/story_niche.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'preview_support.dart';

/// كل الشاشات الأساسية على 320 و412 بالمظهرين، ومع خط مكبّر.
/// أي تجاوز لحدود الشاشة يُسقط الاختبار. الأسماء والنصوص هنا عينات معاينة
/// ولا يوجد منها شيء في lib/.
///
/// PREVIEW_OUT=/path flutter test test/design/preview_test.dart  ← يحفظ الصور
void main() {
  late List<MemoryImage> scenes;
  late Map<String, Widget Function()> screens;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadDeclaredFonts();
  });

  Widget shell(int i, Widget child) => Scaffold(
    body: child,
    bottomNavigationBar: CaveNavBar(
      index: i,
      onChanged: (_) {},
      unread: i == 3 ? 0 : 3,
    ),
  );

  Future<void> prepare(WidgetTester tester) async {
    await tester.runAsync(() async {
      scenes = [for (var i = 0; i < 4; i++) await sampleScene(i)];
    });
    final posts = [
      PostItem(
        id: 'p1',
        author: 'ياسين',
        time: 'قبل 12 دقيقة',
        text: 'وصلنا قبل الغروب بقليل. المكان أهدأ مما توقعت، والجو بارد.',
        images: [scenes[0]],
        likes: 7,
        comments: 3,
        liked: true,
        online: true,
      ),
      const PostItem(
        id: 'p2',
        author: 'سارة',
        time: 'أمس 21:40',
        text: 'من عنده كتاب جيد لنهاية الأسبوع؟',
        likes: 2,
        comments: 11,
        closeOnly: true,
      ),
    ];
    final pinned = const PostItem(
      id: 'p3',
      author: 'منيب',
      time: 'الخميس 18:05',
      text: 'لقاؤنا يوم الجمعة بعد العصر، المكان نفسه. من سيتأخر فليكتب هنا.',
      likes: 9,
      comments: 4,
      pinned: true,
      online: true,
    );
    final stories = [
      StoryItem(author: 'ياسين', image: scenes[0], time: 'قبل ساعة'),
      const StoryItem(
        author: 'سارة',
        caption: 'صباح الخير من الشرفة',
        time: 'قبل 3 ساعات',
      ),
      StoryItem(author: 'أمين', image: scenes[1], time: 'قبل 5 ساعات'),
      StoryItem(
        author: 'هدى',
        image: scenes[2],
        time: 'قبل 9 ساعات',
        seen: true,
      ),
      StoryItem(
        author: 'كريم',
        image: scenes[3],
        time: 'قبل 20 ساعة',
        seen: true,
      ),
    ];
    screens = {
      'login': () => EntranceScreen(
        playIntro: false,
        onSignIn: (_, _) {},
        onGoogle: () {},
        onForgot: () {},
        onCreateAccount: () {},
      ),
      'pending': () => PendingScreen(
        emailVerified: false,
        onRefresh: () {},
        onRedeem: (_) {},
        onResend: () {},
        onSignOut: () {},
      ),
      'feed': () => shell(
        0,
        FeedScreen(
          me: 'منيب',
          posts: [pinned, ...posts],
          stories: stories,
          unreadNotifications: 2,
        ),
      ),
      'feed_photo': () =>
          shell(0, FeedScreen(me: 'منيب', posts: posts, stories: stories)),
      'feed_loading': () =>
          shell(0, const FeedScreen(me: 'منيب', state: FeedState.loading)),
      'feed_empty': () => shell(0, const FeedScreen(me: 'منيب')),
      'feed_error': () =>
          shell(0, const FeedScreen(me: 'منيب', state: FeedState.error)),
      'stories': () => shell(
        2,
        StoriesScreen(stories: stories, onOpen: (_) {}, onAdd: () {}),
      ),
      'messages': () => shell(
        3,
        const ConversationsScreen(
          items: [
            ConversationItem(
              title: 'ياسين',
              last: '',
              typing: true,
              time: '21:48',
              unread: 2,
              online: true,
            ),
            ConversationItem(
              title: 'رحلة الجمعة',
              last: 'سارة: أنا أحضر القهوة',
              time: '20:15',
              unread: 5,
            ),
            ConversationItem(
              title: 'سارة',
              last: 'تمام، نلتقي هناك',
              time: '18:02',
              online: true,
            ),
            ConversationItem(
              title: 'أمين',
              last: 'رسالة صوتية',
              time: 'أمس',
              muted: true,
            ),
            ConversationItem(title: 'هدى', last: 'شكرًا!', time: 'الاثنين'),
          ],
        ),
      ),
      'chat': () => ChatScreen(
        name: 'ياسين',
        online: true,
        draft: 'سأخرج بعد قليل',
        messages: [
          const MessageItem('وصلت؟', time: '21:30'),
          const MessageItem('نعم، قبل ربع ساعة', time: '21:32', mine: true),
          MessageItem('', time: '21:33', image: scenes[0]),
          const MessageItem('', time: '21:35', voice: '0:14', first: false),
          const MessageItem(
            'أجمل من الصورة بكثير',
            time: '21:40',
            mine: true,
            replyTo: 'ياسين',
            replyText: 'رسالة صوتية',
          ),
          const MessageItem(
            'انتظرني عند الباب',
            time: '21:48',
            mine: true,
            state: Delivery.queued,
            first: false,
          ),
        ],
      ),
      'call_ringing': () => const CallScreen(name: 'ياسين'),
      'call_connected': () =>
          const CallScreen(name: 'ياسين', connected: true, duration: '04:27'),
      'friend': () => FriendScreen(
        name: 'ياسين',
        bio: 'أصوّر الجبال وأتأخر عن المواعيد.',
        online: true,
        posts: posts,
      ),
      'admin': () => const AdminScreen(
        pending: 2,
        members: 14,
        reports: null,
        invites: 3,
        requests: [
          JoinRequest(
            name: 'كريم',
            email: 'karim@example.com',
            when: 'اليوم 14:20',
          ),
          JoinRequest(
            name: 'هدى',
            email: 'houda.with.a.long.address@example.com',
            when: 'أمس 09:05',
            code: 'KAHF-7Q2M',
          ),
        ],
      ),
      'admin_empty': () => const AdminScreen(
        pending: 0,
        members: 14,
        reports: 0,
        invites: 3,
        requests: [],
      ),
    };
  }

  Future<void> show(
    WidgetTester tester,
    Widget child,
    Size size,
    CaveTokens tokens, {
    double scale = 1,
  }) async {
    tester.view
      ..devicePixelRatio = 2
      ..physicalSize = size * 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      previewApp(
        KeyedSubtree(key: UniqueKey(), child: child),
        tokens: tokens,
        textScale: scale,
      ),
    );
    await tester.runAsync(() async {
      for (final img in scenes) {
        await precacheImage(img, tester.element(find.byWidget(child)));
      }
    });
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  for (final (label, size) in [
    ('320', const Size(320, 690)),
    ('412', const Size(412, 892)),
  ]) {
    for (final tokens in [CaveTokens.light, CaveTokens.dark]) {
      final mode = tokens.isDark ? 'dark' : 'light';
      testWidgets('كل الشاشات $label $mode', (tester) async {
        await prepare(tester);
        for (final e in screens.entries) {
          await show(tester, e.value(), size, tokens);
          expect(tester.takeException(), isNull, reason: e.key);
          await shoot(tester, '${e.key}_${label}_$mode');
        }
      });
    }
  }

  testWidgets('خط النظام المكبّر 1.3 على 320 لا يكسر شاشة', (tester) async {
    await prepare(tester);
    for (final e in screens.entries) {
      await show(
        tester,
        e.value(),
        const Size(320, 690),
        CaveTokens.light,
        scale: 1.3,
      );
      expect(tester.takeException(), isNull, reason: e.key);
      await shoot(tester, 'scaled/${e.key}');
    }
  });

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

  testWidgets('المكالمة: الصدى يعمل عند الرنين ويسكن عند الاتصال', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 2
      ..physicalSize = const Size(360, 780) * 2;
    addTearDown(tester.view.reset);
    Widget call(bool on) => previewApp(
      CallScreen(name: 'ياسين', connected: on, duration: on ? '00:01' : ''),
      tokens: CaveTokens.light,
    );
    await tester.pumpWidget(call(false));
    for (var f = 0; f < 110; f++) {
      if (f == 80) await tester.pumpWidget(call(true));
      await shoot(tester, 'call/${f.toString().padLeft(3, '0')}');
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('إعادة استعمال الودجت: العنوان والإعجاب يتبعان المحتوى الجديد', (
    tester,
  ) async {
    const a = PostItem(id: 'a', author: 'أ', time: '', text: 'أ', liked: true);
    const b = PostItem(id: 'b', author: 'ب', time: '', text: 'ب');
    Widget feed(FeedState st, [List<PostItem> posts = const []]) => previewApp(
      Scaffold(
        body: FeedScreen(me: 'م', state: st, posts: posts),
      ),
      tokens: CaveTokens.light,
    );
    await tester.pumpWidget(feed(FeedState.ready));
    await tester.pumpAndSettle();
    await tester.pumpWidget(feed(FeedState.error));
    await tester.pumpAndSettle();
    expect(find.text('تعذّر'), findsOneWidget);
    expect(find.text('لا'), findsNothing);

    await tester.pumpWidget(feed(FeedState.ready, [a]));
    await tester.pumpWidget(feed(FeedState.ready, [b]));
    await tester.pumpAndSettle();
    expect(find.textContaining('إعجاب واحد'), findsNothing);
  });

  testWidgets('المقدمة: تكتمل خلال 3 ثوانٍ وتُتخطى بلمسة', (tester) async {
    await prepare(tester);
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

  testWidgets('تقليل الحركة: لا مقدمة ولا مؤقتات', (tester) async {
    await prepare(tester);
    for (final e in screens.entries) {
      await tester.pumpWidget(
        previewApp(e.value(), tokens: CaveTokens.light, still: true),
      );
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse, reason: e.key);
    }
  });
}
