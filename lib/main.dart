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

class AlkahfApp extends StatefulWidget {
  const AlkahfApp({super.key, required this.backend});
  final CaveBackend backend;
  @override
  State<AlkahfApp> createState() => _AlkahfAppState();
}

class _AlkahfAppState extends State<AlkahfApp> {
  CaveBackend get backend => widget.backend;
  final _navigator = GlobalKey<NavigatorState>();
  StreamSubscription<CaveUser?>? _accountSub;
  String? _openFor;

  @override
  void initState() {
    super.initState();
    // خروج أو تعليق أو تبديل حساب: أغلق كل شاشة مفتوحة فوق الرئيسية،
    // وإلا بقيت محادثة الحساب السابق ظاهرة.
    _accountSub = backend.authState().listen((user) {
      final openFor = user != null && user.isApproved ? user.id : null;
      if (_openFor != null && openFor != _openFor) {
        _navigator.currentState?.popUntil((route) => route.isFirst);
      }
      _openFor = openFor;
    }, onError: (Object _) {});
  }

  @override
  void dispose() {
    _accountSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: caveThemeMode,
      builder: (context, mode, _) => MaterialApp(
        title: 'الكهف منيب',
        navigatorKey: _navigator,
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
            return CaveShell(
              key: ValueKey(user.id),
              backend: backend,
              me: user,
            );
          },
        ),
      ),
    );
  }
}

/// هيكل التطبيق: 5 وجهات بأيقونات خطية، وزر إنشاء في الوسط.
/// يستمع للمكالمات الواردة لحظيًا ويحدّث حالة الاتصال كل 3 دقائق وعند العودة.
class CaveShell extends StatefulWidget {
  const CaveShell({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;
  @override
  State<CaveShell> createState() => _CaveShellState();
}

class _CaveShellState extends State<CaveShell> with WidgetsBindingObserver {
  int _index = 0;
  Timer? _presenceTimer;
  StreamSubscription<List<CallDoc>>? _incomingSub;
  final _seenCalls = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _touchPresence();
    CavePush.init(widget.backend);
    _presenceTimer = Timer.periodic(
      const Duration(minutes: 3),
      (_) => _touchPresence(),
    );
    if (!widget.backend.isLocal) {
      _incomingSub = widget.backend.incomingCalls().listen((calls) {
        for (final call in calls) {
          if (!_seenCalls.add(call.id) || !mounted) continue;
          if (CallScreen.isOpen) {
            // مشغول: لا نفتح مكالمة فوق مكالمة.
            widget.backend
                .updateCall(call.id, {'status': 'rejected', 'endedAt': nowMs()})
                .catchError((Object _) {});
          } else {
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
      }, onError: (Object e) => debugPrint('incoming calls: $e'));
    }
  }

  void _touchPresence() =>
      widget.backend.touchPresence().catchError((Object _) {});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _touchPresence();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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
