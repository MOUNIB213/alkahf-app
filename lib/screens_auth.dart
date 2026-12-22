import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'intro_animation.dart';
import 'models.dart';
import 'theme.dart';
import 'ui.dart';

/// دخول بأقل خطوات: بريد وكلمة مرور وزر واحد، أو Google بضغطة.
/// الخلفية موشن غرافيك متحركة والبطاقة زجاجية تنزلق صعودًا.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.backend});
  final CaveBackend backend;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _invite = TextEditingController();
  bool _signUp = false;
  bool _showPassword = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _invite.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) showCaveError(context, _friendly(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendly(Object e) {
    final s = e.toString();
    if (s.contains('invalid-credential') ||
        s.contains('wrong-password') ||
        s.contains('user-not-found')) {
      return 'البريد أو كلمة المرور غير صحيحة';
    }
    if (s.contains('email-already-in-use')) {
      return 'هذا البريد مسجل أصلًا، سجّل الدخول';
    }
    if (s.contains('weak-password'))
      return 'كلمة المرور قصيرة، 6 أحرف على الأقل';
    if (s.contains('invalid-email')) return 'صيغة البريد غير صحيحة';
    if (s.contains('network')) return 'لا اتصال بالإنترنت';
    return s.replaceFirst('Exception: ', '');
  }

  Future<void> _submit() => _run(() async {
    if (_signUp) {
      if (_name.text.trim().isEmpty) throw 'اكتب اسمك';
      await widget.backend.signUp(
        _name.text,
        _email.text,
        _password.text,
        inviteCode: _invite.text,
      );
    } else {
      await widget.backend.signIn(_email.text, _password.text);
    }
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CaveIntro(
        child: AnimatedCaveBackground(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 30),
              child: Column(
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.86, end: 1),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutBack,
                    builder: (context, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(36),
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFFF5B731),
                            Color(0xFF2EC4A6),
                            Color(0xFF38BDF8),
                          ],
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x66F5B731),
                            blurRadius: 34,
                            offset: Offset(0, 12),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(31),
                        child: Image.asset(
                          'assets/branding/logo.png',
                          width: 122,
                          height: 122,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'الكهف',
                    style: TextStyle(
                      fontSize: 46,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const Text(
                    'دائرتك الخاصة… أنت وأصدقاؤك فقط',
                    style: TextStyle(color: Color(0xFFCFE6E2), fontSize: 15),
                  ),
                  const SizedBox(height: 8),
                  Chip(
                    avatar: const Icon(
                      LucideIcons.shieldCheck,
                      size: 16,
                      color: CaveColors.primaryDark,
                    ),
                    label: Text(
                      widget.backend.modeLabel,
                      style: const TextStyle(fontSize: 12),
                    ),
                    backgroundColor: const Color(0xFFE8C991),
                    side: BorderSide.none,
                  ),
                  const SizedBox(height: 16),
                  const Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FeaturePill(
                        icon: LucideIcons.video,
                        label: 'مكالمات فيديو',
                        color: Color(0xFFF0643C),
                      ),
                      _FeaturePill(
                        icon: LucideIcons.phone,
                        label: 'مكالمات صوتية',
                        color: Color(0xFFF5B731),
                      ),
                      _FeaturePill(
                        icon: LucideIcons.messagesSquare,
                        label: 'رسائل لحظية',
                        color: Color(0xFF2EC4A6),
                      ),
                      _FeaturePill(
                        icon: LucideIcons.bluetooth,
                        label: 'قريب بلا نت',
                        color: Color(0xFF38BDF8),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 36, end: 0),
                    duration: const Duration(milliseconds: 620),
                    curve: Curves.easeOutCubic,
                    builder: (context, dy, child) => Transform.translate(
                      offset: Offset(0, dy),
                      child: child,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                        child: Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: CaveColors.surface.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.65),
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black26,
                                blurRadius: 28,
                                offset: Offset(0, 12),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SegmentedButton<bool>(
                                segments: const [
                                  ButtonSegment(
                                    value: false,
                                    label: Text('تسجيل الدخول'),
                                  ),
                                  ButtonSegment(
                                    value: true,
                                    label: Text('حساب جديد'),
                                  ),
                                ],
                                selected: {_signUp},
                                onSelectionChanged: (s) =>
                                    setState(() => _signUp = s.first),
                              ),
                              const SizedBox(height: 16),
                              if (_signUp) ...[
                                TextField(
                                  controller: _name,
                                  decoration: const InputDecoration(
                                    labelText: 'الاسم',
                                    prefixIcon: Icon(LucideIcons.user),
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              TextField(
                                controller: _email,
                                keyboardType: TextInputType.emailAddress,
                                decoration: const InputDecoration(
                                  labelText: 'البريد الإلكتروني',
                                  prefixIcon: Icon(LucideIcons.mail),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _password,
                                obscureText: !_showPassword,
                                decoration: InputDecoration(
                                  labelText: 'كلمة المرور',
                                  prefixIcon: const Icon(LucideIcons.lock),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _showPassword
                                          ? LucideIcons.eyeOff
                                          : LucideIcons.eye,
                                    ),
                                    onPressed: () => setState(
                                      () => _showPassword = !_showPassword,
                                    ),
                                  ),
                                ),
                              ),
                              if (_signUp && !widget.backend.isLocal) ...[
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _invite,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  decoration: const InputDecoration(
                                    labelText: 'رمز الدعوة (إن وجد)',
                                    helperText:
                                        'بدون رمز ينتظر حسابك موافقة منيب',
                                    prefixIcon: Icon(LucideIcons.keyRound),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 18),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: CaveColors.coral,
                                  minimumSize: const Size(0, 56),
                                ),
                                onPressed: _busy ? null : _submit,
                                child: _busy
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.4,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        _signUp ? 'إنشاء الحساب' : 'ادخل الكهف',
                                      ),
                              ),
                              if (!_signUp)
                                TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () => _run(() async {
                                          if (_email.text.trim().isEmpty) {
                                            throw 'اكتب بريدك أولًا';
                                          }
                                          await widget.backend.resetPassword(
                                            _email.text,
                                          );
                                          if (mounted) {
                                            showCaveOk(
                                              context,
                                              'أُرسل رابط استعادة الحساب إلى بريدك',
                                            );
                                          }
                                        }),
                                  child: const Text('نسيت كلمة المرور؟'),
                                ),
                              if (!widget.backend.isLocal) ...[
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed: _busy
                                      ? null
                                      : () => _run(
                                          () => widget.backend.signInGoogle(
                                            inviteCode: _invite.text,
                                          ),
                                        ),
                                  icon: const Icon(LucideIcons.badgeCheck),
                                  label: const Text('الدخول بحساب Google'),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 52),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        LucideIcons.shieldCheck,
                        size: 16,
                        color: Color(0xFF9FD8CC),
                      ),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'لا يدخل إلا من يوافق عليه منيب أو يحمل رمز دعوة',
                          style: TextStyle(
                            color: Color(0xFFCFE6E2),
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  const _FeaturePill({
    required this.icon,
    required this.label,
    required this.color,
  });
  final IconData icon;
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// شاشة انتظار الموافقة.
class PendingScreen extends StatelessWidget {
  const PendingScreen({super.key, required this.backend, required this.user});
  final CaveBackend backend;
  final CaveUser user;

  @override
  Widget build(BuildContext context) {
    final rejected = user.status == 'rejected';
    return Scaffold(
      body: AnimatedCaveBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.asset(
                    'assets/branding/logo.png',
                    width: 96,
                    height: 96,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  rejected ? 'لم تُقبل عضويتك' : 'طلبك عند باب الكهف',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  rejected
                      ? 'تواصل مع منيب إن ظننت أن هذا خطأ.'
                      : 'أهلًا ${user.name}. حسابك بانتظار موافقة منيب، وستدخل تلقائيًا فور قبوله دون أي خطوة منك.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFCFE6E2),
                    fontSize: 15,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 26),
                OutlinedButton.icon(
                  onPressed: () => backend.signOut(),
                  icon: const Icon(LucideIcons.logOut, color: Colors.white),
                  label: const Text(
                    'تسجيل الخروج',
                    style: TextStyle(color: Colors.white),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    side: const BorderSide(color: Colors.white54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
