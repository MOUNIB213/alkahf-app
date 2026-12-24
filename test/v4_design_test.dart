import 'package:alkahf/local_backend.dart';
import 'package:alkahf/main.dart';
import 'package:alkahf/models.dart';
import 'package:alkahf/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('v4 identity: white/navy/mint, no purple or pink', () {
    expect(CaveColors.surface, const Color(0xFFFFFFFF));
    expect(CaveColors.navy, const Color(0xFF0A1F44));
    expect(CaveColors.mint, const Color(0xFF2EC4A6));
    final light = caveTheme();
    final dark = caveTheme(dark: true);
    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
    expect(light.scaffoldBackgroundColor, CaveColors.bg);
  });

  testWidgets('states: loading, empty, error with retry', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: caveTheme(),
        home: Scaffold(
          body: ListView(
            children: [
              const CaveLoading(),
              const EmptyState(ico: Ico.explore, title: 'فارغ'),
              CaveErrorState(
                message: 'انقطع الاتصال',
                onRetry: () => retried = true,
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('جارٍ التحميل…'), findsOneWidget);
    expect(find.text('فارغ'), findsOneWidget);
    // حالات التصميم الجديد أطول، فالزر أسفل ما يبنيه ListView أول مرة.
    await tester.scrollUntilVisible(
      find.text('إعادة المحاولة'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    await tester.tap(find.text('إعادة المحاولة'));
    expect(retried, isTrue);
  });

  testWidgets('bottom nav: home explore stories messages profile', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final backend = LocalBackend(await SharedPreferences.getInstance());
    const me = CaveUser(
      id: 'me',
      name: 'منيب',
      email: 'm@m.dz',
      status: 'approved',
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: caveTheme(),
        builder: (c, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: CaveShell(backend: backend, me: me),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    for (final label in ['الرئيسية', 'استكشف', 'القصص', 'الرسائل', 'حسابي']) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    expect(find.text('الكهف منيب'), findsOneWidget);
  });
}
