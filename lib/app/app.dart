import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/design/tokens.dart';
import '../l10n/gen/strings.dart';
import 'prefs.dart';
import 'router.dart';

class CaveApp extends ConsumerWidget {
  const CaveApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    onGenerateTitle: (context) => CaveStrings.of(context).appName,
    debugShowCheckedModeBanner: false,
    theme: caveTheme(CaveTokens.light),
    darkTheme: caveTheme(CaveTokens.dark),
    themeMode: ref.watch(settingsProvider.select((s) => s.theme)),
    locale: const Locale('ar'),
    supportedLocales: CaveStrings.supportedLocales,
    localizationsDelegates: const [
      CaveStrings.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    routerConfig: ref.watch(routerProvider),
  );
}
