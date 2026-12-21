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
import 'screens_home.dart';
import 'push_service.dart';
import 'screens_extra.dart';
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
        title: 'الكهف',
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
      MessagesScreen(backend: widget.backend, me: widget.me),
      CallsScreen(backend: widget.backend, me: widget.me),
      ProfileScreen(backend: widget.backend, me: widget.me),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      floatingActionButton: FloatingActionButton(
        backgroundColor: CaveColors.coral,
        foregroundColor: Colors.white,
        tooltip: 'منشور جديد',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                ComposerScreen(backend: widget.backend, me: widget.me),
          ),
        ),
        child: const Icon(LucideIcons.plus, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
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
              icon: LucideIcons.messagesSquare,
              label: 'الرسائل',
              selected: _index == 1,
              onTap: () => setState(() => _index = 1),
            ),
            const SizedBox(width: 52),
            _NavItem(
              icon: LucideIcons.phoneCall,
              label: 'المكالمات',
              selected: _index == 2,
              onTap: () => setState(() => _index = 2),
            ),
            _NavItem(
              icon: LucideIcons.user,
              label: 'حسابي',
              selected: _index == 3,
              onTap: () => setState(() => _index = 3),
            ),
          ],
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
    final color = selected ? CaveColors.primary : CaveColors.muted;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? CaveColors.primary.withValues(alpha: 0.13)
              : Colors.transparent,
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
