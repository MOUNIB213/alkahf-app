import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/prefs.dart';
import 'app/providers.dart';
import 'data/firebase_backend.dart';
import 'data/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final (_, prefs) = await (
    Firebase.initializeApp(options: DefaultFirebaseOptions.android),
    SharedPreferences.getInstance(),
  ).wait;
  runApp(
    ProviderScope(
      // إعادة المحاولة بزر ظاهر، لا في الخفاء: كل قراءة تُحسب من الحصة المجانية.
      retry: (_, _) => null,
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        backendProvider.overrideWithValue(FirebaseBackend()),
      ],
      child: const CaveApp(),
    ),
  );
}
