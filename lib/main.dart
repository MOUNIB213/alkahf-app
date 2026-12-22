import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backend.dart';
import 'config.dart';
import 'firebase_backend.dart';
import 'firebase_options.dart';
import 'local_backend.dart';
import 'models.dart';
import 'screens_auth.dart';
import 'screens_chat.dart';
import 'screens_explore.dart';
import 'screens_home.dart';
import 'push_service.dart';
import 'screens_profile.dart';
import 'theme.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final CaveBackend backend;
  if (CaveConfig.firebaseConfigured) {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.android);
    backend = FirebaseBackend();
  } else {
    backend = LocalBackend(await SharedPreferences.getInstance());
  }
  final prefs = await SharedPreferences.getInstance();
  caveThemeMode.value = ThemeMode.values.firstWhere(
    (m) => m.name == prefs.getString('theme_mode'),
    orElse: () => ThemeMode.system,
  );
  caveReduceMotion.value = prefs.getBool('reduce_motion') ?? false;
  runApp(AlkahfApp(backend: backend));
}

class AlkahfApp extends StatelessWidget {
  const AlkahfApp({super.key, required this.backend});
  final CaveBackend backend;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: caveThemeMode,
      builder: (context, mode, _) => MaterialApp(
        title: 'الكهف منيب',
        debugShowCheckedModeBanner: false,
        theme: caveTheme(),
        darkTheme: caveTheme(dark: true),
        themeMode: mode,
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: StreamBuilder<CaveUser?>(
          stream: backend.authState(),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: AnimatedCaveBackground(
                  child: Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                ),
              );
            }
            final user = snap.data;
            if (user == null) return AuthScreen(backend: backend);
            if (!user.isApproved) {
              return PendingScreen(backend: backend, user: user);
            }
            return CaveShell(backend: backend, me: user);
          },
        ),
      ),
    );
  }
}

/// هيكل التطبيق: 5 وجهات بأيقونات خطية، وزر إنشاء في الوسط.
/// يستمع للمكالمات الواردة لحظيًا ويحدّث حالة الاتصال كل دقيقة.
class CaveShell extends StatefulWidget {
  const CaveShell({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;
  @override
  State<CaveShell> createState() => _CaveShellState();
}

class _CaveShellState extends State<CaveShell> {
  int _index = 0;
  Timer? _presenceTimer;
  StreamSubscription<List<CallDoc>>? _incomingSub;
  final _seenCalls = <String>{};

  @override
  void initState() {
    super.initState();
    widget.backend.touchPresence();
    CavePush.init(widget.backend);
    _presenceTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => widget.backend.touchPresence(),
    );
    if (!widget.backend.isLocal) {
      _incomingSub = widget.backend.incomingCalls().listen((calls) {
        for (final call in calls) {
          if (_seenCalls.add(call.id) && mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CallScreen(
                  backend: widget.backend,
                  other: CaveUser(
                    id: call.callerId,
                    name: call.callerName,
                    email: '',
                  ),
                  video: call.video,
                  outgoing: false,
                  incomingCall: call,
                ),
              ),
            );
          }
        }
      });
    }
  }

  @override
  void dispose() {
    _presenceTimer?.cancel();
    _incomingSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      FeedScreen(backend: widget.backend, me: widget.me),
      ExploreScreen(backend: widget.backend, me: widget.me),
      StoriesScreen(backend: widget.backend, me: widget.me),
      MessagesScreen(backend: widget.backend, me: widget.me),
      ProfileScreen(backend: widget.backend, me: widget.me),
    ];
    return Scaffold(
      // IndexedStack وحده يحفظ موضع التمرير وحالة كل تبويب.
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(LucideIcons.house),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.compass),
            label: 'استكشف',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.circlePlay),
            label: 'القصص',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.messagesSquare),
            label: 'الرسائل',
          ),
          NavigationDestination(icon: Icon(LucideIcons.user), label: 'حسابي'),
        ],
      ),
    );
  }
}
