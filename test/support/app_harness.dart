import 'package:alkahf/app/app.dart';
import 'package:alkahf/app/prefs.dart';
import 'package:alkahf/app/providers.dart';
import 'package:alkahf/app/router.dart';
import 'package:alkahf/core/design/motion.dart';
import 'package:alkahf/features/notifications/data/push.dart';
import 'package:alkahf/features/settings/presentation/settings_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'memory_backend.dart';

/// التطبيق الحقيقي كاملًا: موجّهه ومزوّداته وشاشاته، فوق خادم في الذاكرة.
class AppHarness {
  AppHarness._(this.tester, this.backend, this.container);
  final WidgetTester tester;
  final MemoryBackend backend;
  final ProviderContainer container;

  static Future<AppHarness> open(
    WidgetTester tester,
    MemoryBackend backend, {
    bool introSeen = true,
    Size size = const Size(412, 892),
    ThemeMode theme = ThemeMode.light,
    double textScale = 1,
    bool still = false,
    Widget Function(Widget app)? wrap,
  }) async {
    SharedPreferences.setMockInitialValues({
      'intro_seen': introSeen,
      'theme_mode': theme.name,
      'reduce_motion': still,
    });
    final prefs = await SharedPreferences.getInstance();
    tester.view
      ..devicePixelRatio = 2
      ..physicalSize = size * 2
      ..padding = const FakeViewPadding(top: 52)
      ..viewPadding = const FakeViewPadding(top: 52);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    // إعداد عام للتطبيق كله: لا ينتقل من اختبار إلى الذي بعده.
    addTearDown(() => CaveMotion.reduce.value = false);
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        backendProvider.overrideWithValue(backend),
        pushProvider.overrideWithValue((_) async {}),
        versionProvider.overrideWith((_) async => '5.0.0 (1)'),
      ],
    );
    final app = UncontrolledProviderScope(
      container: container,
      child: const CaveApp(),
    );
    // مفتاح جديد: لا تبقى حالة من تطبيق فُتح قبله في الاختبار نفسه.
    await tester.pumpWidget(
      KeyedSubtree(key: UniqueKey(), child: wrap?.call(app) ?? app),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      container.dispose();
    });
    final h = AppHarness._(tester, backend, container);
    await h.settle();
    return h;
  }

  GoRouter get router => container.read(routerProvider);
  String get at =>
      router.routerDelegate.currentConfiguration.last.matchedLocation;

  /// ثانية وربع من الإطارات: تكفي كل انتقال، ولا تنتظر حركة مستمرة.
  Future<void> settle([int frames = 14]) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 90));
    }
  }

  Future<void> go(String path) async {
    router.go(path);
    await settle();
  }

  Future<void> push(String path, {Object? extra}) async {
    router.push(path, extra: extra);
    await settle();
  }

  Future<void> tap(Object target) async {
    final f = switch (target) {
      final Finder f => f,
      final String text => find.text(text),
      _ => throw ArgumentError.value(target),
    };
    // القوائم الطويلة لا تبني ما تحت الشاشة: نمرّر كما يفعل الإصبع.
    for (var i = 0; i < 12 && f.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -350));
      await tester.pump();
    }
    await tester.ensureVisible(f.last);
    await tester.pump();
    await tester.tap(f.last);
    await settle();
  }

  /// عنوان يُقرأ جملة واحدة وإن كانت كلماته تصعد منفصلة.
  Finder title(String text) => find.bySemanticsLabel(text);

  Future<void> type(String text, {int field = -1}) async {
    final fields = find.byType(TextField);
    await tester.enterText(field < 0 ? fields.last : fields.at(field), text);
    await settle(3);
  }
}
