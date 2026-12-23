import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  bool _showOnboarding = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (mounted && !(prefs.getBool('onboarding_done') ?? false)) {
        setState(() => _showOnboarding = true);
      }
    });
  }

  Future<void> _finishOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_done', true);
    if (mounted) setState(() => _showOnboarding = false);
  }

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
    if (_showOnboarding) {
      return _OnboardingScreen(onDone: _finishOnboarding);
    }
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
                      padding: EdgeInsets.zero,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(36),
                        gradient: const LinearGradient(
                          colors: [CaveColors.mint, CaveColors.primary],
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x552EC4A6),
                            blurRadius: 34,
                            offset: Offset(0, 12),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(31),
                        child: Image.asset(
                          'assets/branding/logo.png',
                          width: 96,
                          height: 96,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                        'الكهف منيب',
                        style: TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      )
                      .animate()
                      .fadeIn(duration: 600.ms)
                      .slideY(begin: 0.3, end: 0),
                  const Text(
                    'تواصل .. شارك .. كن أقرب',
                    style: TextStyle(color: Color(0xFFCFE0F5), fontSize: 15),
                  ),
                  const SizedBox(height: 24),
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
                            color: Colors.white,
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
                            color: Color(0xFFCFE0F5),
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

/// شاشة انتظار الموافقة.
class PendingScreen extends StatefulWidget {
  const PendingScreen({super.key, required this.backend, required this.user});
  final CaveBackend backend;
  final CaveUser user;
  @override
  State<PendingScreen> createState() => _PendingScreenState();
}

class _PendingScreenState extends State<PendingScreen> {
  final _invite = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _invite.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, {String? done}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (done != null && mounted) showCaveOk(context, done);
    } catch (e) {
      if (mounted) showCaveError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _outlined(IconData icon, String label, VoidCallback onPressed) =>
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: OutlinedButton.icon(
          onPressed: _busy ? null : onPressed,
          icon: Icon(icon, color: Colors.white),
          label: Text(label, style: const TextStyle(color: Colors.white)),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 52),
            side: const BorderSide(color: Colors.white54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final pending = widget.user.status == 'pending';
    final (title, body) = switch (widget.user.status) {
      'rejected' => ('لم تُقبل عضويتك', 'تواصل مع منيب إن ظننت أن هذا خطأ.'),
      'suspended' => (
        'عضويتك معلّقة مؤقتًا',
        'لا يمكنك استعمال الكهف الآن. ستعود تلقائيًا إن أُلغي التعليق.',
      ),
      'banned' => ('حُظر هذا الحساب', 'لم يعد هذا الحساب عضوًا في الكهف.'),
      _ => (
        'طلبك عند باب الكهف',
        'أهلًا ${widget.user.name}. حسابك بانتظار موافقة منيب، وستدخل تلقائيًا فور قبوله دون أي خطوة منك.',
      ),
    };
    return Scaffold(
      body: AnimatedCaveBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Image.asset(
                        'assets/branding/logo.png',
                        width: 96,
                        height: 96,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    body,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFCFE0F5),
                      fontSize: 15,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 22),
                  if (pending) ...[
                    TextField(
                      controller: _invite,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        hintText: 'لديك رمز دعوة؟ اكتبه هنا',
                        prefixIcon: Icon(LucideIcons.keyRound),
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton(
                      onPressed: _busy
                          ? null
                          : () => _run(
                              () => widget.backend.redeemInvite(_invite.text),
                            ),
                      child: const Text('ادخل بالدعوة'),
                    ),
                    _outlined(
                      LucideIcons.mailCheck,
                      'أكّدت بريدي، تحقّق الآن',
                      () => _run(
                        widget.backend.refreshAccount,
                        done: 'حُدّثت حالة الحساب',
                      ),
                    ),
                    _outlined(
                      LucideIcons.mail,
                      'أعد إرسال رابط تأكيد البريد',
                      () => _run(
                        widget.backend.resendEmailVerification,
                        done: 'أُرسل الرابط إلى بريدك إن لم يكن مؤكدًا',
                      ),
                    ),
                  ],
                  _outlined(
                    LucideIcons.logOut,
                    'تسجيل الخروج',
                    () => _run(widget.backend.signOut),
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

/// تعريف سريع من 3 صفحات يظهر أول مرة فقط.
class _OnboardingScreen extends StatefulWidget {
  const _OnboardingScreen({required this.onDone});
  final VoidCallback onDone;
  @override
  State<_OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<_OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;
  static const _pages = [
    (
      LucideIcons.users,
      'دائرتك الخاصة',
      'منصة مغلقة لك ولأصدقائك فقط، بدعوة أو موافقة منيب.',
    ),
    (
      LucideIcons.messagesSquare,
      'رسائل ومكالمات لحظية',
      'دردشة خاصة وجماعية ومكالمات صوت وفيديو WebRTC.',
    ),
    (
      LucideIcons.circlePlay,
      'منشورات وقصص 24 ساعة',
      'شارك لحظاتك صورة وفيديو، وقصصك تختفي بعد يوم.',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedCaveBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26, 18, 26, 30),
            child: Column(
              children: [
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: widget.onDone,
                    child: const Text(
                      'تخطي',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    onPageChanged: (i) => setState(() => _page = i),
                    itemCount: _pages.length,
                    itemBuilder: (context, i) {
                      final (icon, title, body) = _pages[i];
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(30),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.10),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: CaveColors.mint.withValues(alpha: 0.6),
                                width: 2,
                              ),
                            ),
                            child: Icon(icon, size: 64, color: CaveColors.mint),
                          ).animate().scale(
                            begin: const Offset(0.7, 0.7),
                            duration: 450.ms,
                            curve: Curves.easeOutBack,
                          ),
                          const SizedBox(height: 30),
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            body,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFFCFE0F5),
                              fontSize: 16,
                              height: 1.6,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _pages.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _page == i ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _page == i
                              ? CaveColors.mint
                              : Colors.white.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: CaveColors.navy,
                      minimumSize: const Size(0, 56),
                    ),
                    onPressed: () {
                      if (_page == _pages.length - 1) {
                        widget.onDone();
                      } else {
                        _controller.nextPage(
                          duration: const Duration(milliseconds: 380),
                          curve: Curves.easeOutCubic,
                        );
                      }
                    },
                    child: Text(
                      _page == _pages.length - 1 ? 'بدء الاستخدام' : 'التالي',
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
