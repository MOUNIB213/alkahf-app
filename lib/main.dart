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
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutCubic,
        child: IndexedStack(
          key: ValueKey(_index),
          index: _index,
          children: pages,
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF0D2145) : Colors.white,
          border: Border(
            top: BorderSide(
              color: dark ? const Color(0xFF1E3A68) : CaveColors.line,
            ),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x140A1F44),
              blurRadius: 18,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(
                  icon: LucideIcons.house,
                  label: 'الرئيسية',
                  selected: _index == 0,
                  onTap: () => setState(() => _index = 0),
                ),
                _NavItem(
                  icon: LucideIcons.compass,
                  label: 'استكشف',
                  selected: _index == 1,
                  onTap: () => setState(() => _index = 1),
                ),
                _NavItem(
                  icon: LucideIcons.circlePlay,
                  label: 'القصص',
                  selected: _index == 2,
                  onTap: () => setState(() => _index = 2),
                ),
                _NavItem(
                  icon: LucideIcons.messagesSquare,
                  label: 'الرسائل',
                  selected: _index == 3,
                  onTap: () => setState(() => _index = 3),
                ),
                _NavItem(
                  icon: LucideIcons.user,
                  label: 'حسابي',
                  selected: _index == 4,
                  onTap: () => setState(() => _index = 4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : CaveColors.muted;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? CaveColors.navy : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: selected ? 1.12 : 1,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutBack,
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
