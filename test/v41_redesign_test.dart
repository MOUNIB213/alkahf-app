import 'package:alkahf/local_backend.dart';
import 'package:alkahf/main.dart';
import 'package:alkahf/models.dart';
import 'package:alkahf/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('v4.1 navigation bar theme is defined in both modes', () {
    for (final theme in [caveTheme(), caveTheme(dark: true)]) {
      expect(theme.navigationBarTheme.height, 68);
      expect(theme.navigationBarTheme.elevation, 0);
      expect(theme.tabBarTheme.indicatorColor, CaveColors.mint);
    }
  });

  testWidgets('v4.1 shell uses Material 3 NavigationBar with 5 tabs', (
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
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(find.byType(IndexedStack), findsWidgets);
  });
}
