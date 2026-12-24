import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backend.dart';
import 'config.dart';
import 'firebase_backend.dart';
import 'firebase_options.dart';
import 'intro_animation.dart';
import 'local_backend.dart';
import 'models.dart';
import 'push_service.dart';
import 'screens_auth.dart';
import 'screens_chat.dart';
import 'screens_explore.dart';
import 'screens_home.dart';
import 'screens_profile.dart';
import 'screens_stories.dart';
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

  Widget _home() => StreamBuilder<CaveUser?>(
    stream: backend.authState(),
    builder: (context, snap) {
      if (snap.connectionState == ConnectionState.waiting) {
        return const SplashWait();
      }
      final user = snap.data;
      if (user == null) return AuthScreen(backend: backend);
      if (!user.isApproved) return PendingScreen(backend: backend, user: user);
      return CaveShell(key: ValueKey(user.id), backend: backend, me: user);
    },
  );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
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
      home: _home(),
    ),
  );
}

/// هيكل التطبيق: خمسة تبويبات بأيقونات مجسّمة. يستمع للمكالمات الواردة،
/// ويحدّث حالة الاتصال كل 3 دقائق وعند العودة إلى التطبيق.
class CaveShell extends StatefulWidget {
  const CaveShell({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;
  @override
  State<CaveShell> createState() => _CaveShellState();
}

class _CaveShellState extends State<CaveShell> with WidgetsBindingObserver {
  int _index = 0;

  /// التبويب يُبنى عند أول زيارة، فلا تُحمّل بيانات الخمسة معًا عند الفتح.
  final _visited = {0};
  Timer? _presenceTimer;
  StreamSubscription<List<CallDoc>>? _incomingSub;
  final _seenCalls = <String>{};

  static const _tabs = [
    (Ico.home, 'الرئيسية'),
    (Ico.explore, 'استكشف'),
    (Ico.stories, 'القصص'),
    (Ico.chat, 'الرسائل'),
    (Ico.user, 'حسابي'),
  ];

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
      _incomingSub = widget.backend.incomingCalls().listen(
        _onIncoming,
        onError: (Object e) => debugPrint('incoming calls: $e'),
      );
    }
  }

  void _onIncoming(List<CallDoc> calls) {
    for (final call in calls) {
      if (!_seenCalls.add(call.id) || !mounted) continue;
      if (CallScreen.isOpen) {
        // مشغول: لا نفتح مكالمة فوق مكالمة.
        widget.backend
            .updateCall(call.id, {'status': 'rejected', 'endedAt': nowMs()})
            .catchError((Object _) {});
        continue;
      }
      go<void>(
        context,
        CallScreen(
          backend: widget.backend,
          other: CaveUser(id: call.callerId, name: call.callerName, email: ''),
          video: call.video,
          outgoing: false,
          incomingCall: call,
        ),
        up: true,
      );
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

  void _select(int i) {
    if (i == _index) return;
    HapticFeedback.selectionClick();
    setState(() {
      _index = i;
      _visited.add(i);
    });
  }

  Widget _tab(int i) {
    final (backend, me) = (widget.backend, widget.me);
    return switch (i) {
      0 => FeedScreen(backend: backend, me: me),
      1 => ExploreScreen(backend: backend, me: me),
      2 => StoriesScreen(backend: backend, me: me),
      3 => MessagesScreen(backend: backend, me: me),
      _ => ProfileScreen(backend: backend, me: me),
    };
  }

  Widget _messagesBadge(Widget icon) => widget.backend.isLocal
      ? icon
      : StreamBuilder<List<Conversation>>(
          stream: widget.backend.conversations(),
          builder: (context, snap) {
            final unread = (snap.data ?? const <Conversation>[])
                .where((c) => (c.unread[widget.me.id] ?? 0) > 0)
                .length;
            return Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread', textScaler: TextScaler.noScaling),
              backgroundColor: CaveColors.danger,
              textColor: Colors.white,
              child: icon,
            );
          },
        );

  @override
  Widget build(BuildContext context) => Scaffold(
    // IndexedStack يحفظ موضع التمرير، وTickerMode يوقف حركات التبويب المخفي.
    body: Center(
      child: ConstrainedBox(
        // على الشاشات العريضة يبقى العمود بعرض مقروء.
        constraints: const BoxConstraints(maxWidth: 720),
        child: IndexedStack(
          index: _index,
          children: [
            for (var i = 0; i < _tabs.length; i++)
              TickerMode(
                enabled: i == _index,
                child: _visited.contains(i) ? _tab(i) : const SizedBox.shrink(),
              ),
          ],
        ),
      ),
    ),
    bottomNavigationBar: DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.line)),
      ),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _select,
          destinations: [
            for (final (i, (ico, label)) in _tabs.indexed)
              NavigationDestination(
                label: label,
                icon: i == 3
                    ? _messagesBadge(_NavIcon(ico, i == _index))
                    : _NavIcon(ico, i == _index),
              ),
          ],
        ),
      ),
    ),
  );
}

/// أيقونة التبويب تقفز وتستعيد ألوانها عند اختيارها.
class _NavIcon extends StatelessWidget {
  const _NavIcon(this.ico, this.selected);
  final Ico ico;
  final bool selected;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: selected ? 1 : 0),
    duration: Duration(milliseconds: motionOff(context) ? 0 : 480),
    curve: selected ? Curves.elasticOut : Curves.easeOutCubic,
    builder: (_, v, child) => Transform.translate(
      offset: Offset(0, -2 * v),
      child: Transform.scale(scale: .92 + .20 * v, child: child),
    ),
    child: Icon3D(ico, size: 27, dim: !selected),
  );
}
