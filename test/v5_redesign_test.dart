import 'dart:io';

import 'package:alkahf/intro_animation.dart';
import 'package:alkahf/local_backend.dart';
import 'package:alkahf/main.dart';
import 'package:alkahf/models.dart';
import 'package:alkahf/screens_chat.dart';
import 'package:alkahf/screens_explore.dart';
import 'package:alkahf/screens_posts.dart';
import 'package:alkahf/screens_stories.dart';
import 'package:alkahf/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _me = CaveUser(id: 'me', name: 'منيب', email: '', status: 'approved');

class _Fake extends LocalBackend {
  _Fake(super.prefs);
  final log = <String>[];
  @override
  bool get isLocal => false;
  @override
  CaveUser? get currentUser => _me;
  @override
  Stream<CaveUser?> authState() => Stream.value(_me);
  @override
  Stream<List<CaveUser>> users() => Stream.value(const [_me]);
  @override
  Stream<List<Post>> posts({int limit = 20}) => Stream.value(const []);
  @override
  Stream<Post?> pinnedPost() => Stream.value(null);
  @override
  Stream<List<Story>> stories() => Stream.value(const []);
  @override
  Stream<List<CaveNotification>> notifications() => Stream.value(const []);
  @override
  Stream<List<CallDoc>> incomingCalls() => const Stream.empty();
  @override
  Stream<List<Conversation>> conversations() {
    log.add('conversations');
    return Stream.value(const []);
  }

  @override
  Future<void> viewStory(Story story) async {}
  @override
  Future<void> toggleLike(Post post) async => log.add('like');
}

Future<_Fake> _fake() async {
  SharedPreferences.setMockInitialValues({'onboarding_done': true});
  return _Fake(await SharedPreferences.getInstance());
}

Future<void> _show(
  WidgetTester t,
  Widget child, {
  bool dark = false,
  double scale = 1,
}) async {
  await t.pumpWidget(
    MaterialApp(
      theme: caveTheme(dark: dark),
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: Directionality(textDirection: TextDirection.rtl, child: child!),
      ),
      home: child,
    ),
  );
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

/// PNG بحجم 4×3.
const _pixel =
    'iVBORw0KGgoAAAANSUhEUgAAAAQAAAADCAIAAAA7ljmRAAAAEElEQVR4nGOQzn8BRww4OQBIzhFZ51LoFwAAAABJRU5ErkJggg==';

void main() {
  group('المكوّنات المجسّمة', () {
    test('لكل أيقونة ملف، ولا ملف بلا أيقونة، ومعها رخصتها', () {
      final files = {
        for (final f in Directory('assets/icons3d').listSync())
          f.uri.pathSegments.last,
      };
      expect(files, {for (final i in Ico.values) '${i.name}.webp', 'LICENSE'});
    });

    testWidgets('الزر يهبط تحت الإصبع ثم يعود، ويعمل مرة واحدة', (t) async {
      var taps = 0;
      await _show(
        t,
        Scaffold(
          body: Center(child: Button3D('انشر', onPressed: () => taps++)),
        ),
      );
      final rest = t.getTopLeft(find.text('انشر')).dy;
      final g = await t.startGesture(t.getCenter(find.text('انشر')));
      await t.pump(const Duration(milliseconds: 200));
      await t.pump(const Duration(milliseconds: 200));
      expect(t.getTopLeft(find.text('انشر')).dy, greaterThan(rest + 1));
      await g.up();
      await t.pumpAndSettle();
      expect(t.getTopLeft(find.text('انشر')).dy, closeTo(rest, .01));
      expect(taps, 1);
    });

    testWidgets('المعطّل والمشغول لا يستجيبان', (t) async {
      var taps = 0;
      await _show(
        t,
        Scaffold(
          body: Column(
            children: [
              const Button3D('معطّل', onPressed: null),
              Button3D('مشغول', busy: true, onPressed: () => taps++),
            ],
          ),
        ),
      );
      await t.tap(find.text('معطّل'));
      await t.tap(find.text('مشغول'));
      await t.pump(const Duration(milliseconds: 200));
      expect(taps, 0);
    });

    testWidgets('الزر الدائري يُقرأ باسمه ومساحة لمسه كافية', (t) async {
      final handle = t.ensureSemantics();
      await _show(
        t,
        Scaffold(
          body: Center(
            child: Round3D(tooltip: 'إرفاق', ico: Ico.file, onPressed: () {}),
          ),
        ),
      );
      expect(
        t.getSemantics(find.byType(Icon3D)),
        isSemantics(isButton: true, hasTapAction: true),
      );
      expect(find.byTooltip('إرفاق'), findsOneWidget);
      handle.dispose();
    });
  });

  group('الحركة', () {
    testWidgets('«تقليل الحركة» يوقف الحركات المتكررة فورًا', (t) async {
      addTearDown(() => caveReduceMotion.value = false);
      await _show(
        t,
        const Scaffold(body: LiquidBackground(child: TypingDots())),
      );
      expect(t.hasRunningAnimations, isTrue);
      caveReduceMotion.value = true;
      await t.pump();
      await t.pump();
      expect(t.hasRunningAnimations, isFalse);
    });

    testWidgets('الحالة الفارغة تتحرك ثم تستقر فلا تستنزف البطارية', (t) async {
      await _show(
        t,
        const Scaffold(
          body: EmptyState(ico: Ico.camera, title: 'فارغ'),
        ),
      );
      expect(t.hasRunningAnimations, isTrue);
      await t.pump(const Duration(seconds: 12));
      await t.pump();
      expect(t.hasRunningAnimations, isFalse);
    });

    testWidgets('المقدمة تكشف ما تحتها، ولا تُعرض مع تقليل الحركة', (t) async {
      addTearDown(() => caveReduceMotion.value = false);
      const intro = CaveIntro(child: Scaffold(body: Text('الدخول')));
      await _show(t, intro);
      expect(find.text('الدخول'), findsNothing);
      await t.pump(const Duration(seconds: 3));
      await t.pump();
      expect(find.text('الدخول'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      caveReduceMotion.value = true;
      await _show(t, intro);
      expect(find.text('الدخول'), findsOneWidget);
    });
  });

  group('الهيكل', () {
    testWidgets('التبويب لا يُبنى قبل زيارته، ويبقى بعدها', (t) async {
      final b = await _fake();
      await _show(t, CaveShell(backend: b, me: _me));
      expect(find.byType(ExploreScreen, skipOffstage: false), findsNothing);
      expect(find.byType(MessagesScreen, skipOffstage: false), findsNothing);
      await t.tap(find.byType(NavigationDestination).at(1));
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.byType(NavigationDestination).at(0));
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(ExploreScreen), findsNothing);
      expect(find.byType(ExploreScreen, skipOffstage: false), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });

    for (final dark in [false, true]) {
      testWidgets('كل التبويبات بخط 200% على شاشة ضيقة، داكن: $dark', (
        t,
      ) async {
        t.view.physicalSize = const Size(320, 640);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final b = await _fake();
        await _show(
          t,
          CaveShell(backend: b, me: _me),
          dark: dark,
          scale: 2,
        );
        for (var i = 1; i < 5; i++) {
          await t.tap(find.byType(NavigationDestination).at(i));
          await t.pump(const Duration(milliseconds: 600));
          // أي تجاوز لحدود الشاشة يصل هنا كاستثناء.
          expect(t.takeException(), isNull, reason: 'التبويب $i');
        }
        await t.pumpWidget(const SizedBox());
      });
    }
  });

  group('المنشورات والقصص', () {
    Future<_Fake> card(WidgetTester t, Map<String, String> reactions) async {
      final b = await _fake();
      await _show(
        t,
        Scaffold(
          body: ListView(
            children: [
              PostCard(
                backend: b,
                me: _me,
                post: Post(
                  id: '1',
                  authorId: 'x',
                  authorName: 'سارة',
                  imageB64: _pixel,
                  likes: [...reactions.keys],
                  reactions: reactions,
                  createdAt: 1,
                ),
              ),
            ],
          ),
        ),
      );
      // الصورة بلا ارتفاع حتى تُفك، فلمسها قبل ذلك لا يصيب شيئًا.
      await t.runAsync(
        () => precacheImage(
          t
              .widgetList<Image>(find.byType(Image))
              .map((i) => i.image)
              .firstWhere((i) => i is MemoryImage),
          t.element(find.byType(PostCard)),
        ),
      );
      await t.pumpAndSettle();
      final photo = find.bySemanticsLabel('صورة من سارة');
      expect(t.getSize(photo).height, greaterThan(100));
      await t.tap(photo);
      await t.pump(const Duration(milliseconds: 80));
      await t.tap(photo);
      await t.pumpAndSettle();
      return b;
    }

    testWidgets('لمستان على الصورة تضيفان إعجابًا', (t) async {
      expect((await card(t, {})).log, ['like']);
    });

    testWidgets('ولا تزيلان تفاعلًا سابقًا', (t) async {
      expect((await card(t, {'me': '😂'})).log, isEmpty);
    });

    testWidgets('التنقل بين القصص: اليسار للتالية واليمين للسابقة', (t) async {
      final b = await _fake();
      Story story(String id) => Story(
        id: id,
        authorId: 'x',
        authorName: 'سارة',
        caption: 'قصة $id',
        createdAt: 1,
      );
      await _show(
        t,
        StoryViewer(stories: [story('أ'), story('ب')], backend: b, me: _me),
      );
      expect(find.text('قصة أ'), findsOneWidget);
      await t.tapAt(const Offset(60, 300));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      await t.pump();
      expect(find.text('قصة ب'), findsOneWidget);
      expect(find.text('قصة أ'), findsNothing);
      await t.tapAt(const Offset(740, 300));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      await t.pump();
      expect(find.text('قصة أ'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  });
}
