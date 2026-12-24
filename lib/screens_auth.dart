import 'dart:math';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backend.dart';
import 'intro_animation.dart';
import 'models.dart';
import 'ui.dart';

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
  if (s.contains('weak-password')) return 'كلمة المرور قصيرة، 6 أحرف على الأقل';
  if (s.contains('invalid-email')) return 'صيغة البريد غير صحيحة';
  if (s.contains('network')) return 'لا اتصال بالإنترنت';
  return s.replaceFirst('Exception: ', '');
}

/// مشهد متحرك في الأعلى، ولوح أبيض يصعد من الأسفل فيه الحقول.
class _SceneSheet extends StatelessWidget {
  const _SceneSheet({
    required this.scene,
    required this.children,
    this.title,
    this.subtitle,
  });
  final Widget scene;
  final String? title, subtitle;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: LiquidBackground(
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              // المشهد في الأعلى واللوح ملتصق بالأسفل مهما كان طول الشاشة.
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    children: [
                      const SizedBox(height: 14),
                      scene,
                      if (title != null)
                        Text(
                          title!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                          ),
                        ),
                      const SizedBox(height: 22),
                    ],
                  ),
                  Appear(
                    dy: 90,
                    scale: 1,
                    child: Material(
                      color: context.c.surface,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(34),
                      ),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          22,
                          26,
                          22,
                          24 + MediaQuery.paddingOf(context).bottom,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 460),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: children,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// دخول بأقل خطوات: بريد وكلمة مرور وزر واحد، أو Google بضغطة.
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
  bool _onboarding = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (mounted && !(prefs.getBool('onboarding_done') ?? false)) {
        setState(() => _onboarding = true);
      }
    });
  }

  Future<void> _finishOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_done', true);
    if (mounted) setState(() => _onboarding = false);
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
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) showCaveError(context, _friendly(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() => _run(() async {
    if (!_signUp) {
      return widget.backend.signIn(_email.text, _password.text);
    }
    if (_name.text.trim().isEmpty) throw 'اكتب اسمك';
    await widget.backend.signUp(
      _name.text,
      _email.text,
      _password.text,
      inviteCode: _invite.text,
    );
  });

  Future<void> _forgot() => _run(() async {
    if (_email.text.trim().isEmpty) throw 'اكتب بريدك أولًا';
    await widget.backend.resetPassword(_email.text);
    if (mounted) showCaveOk(context, 'أُرسل رابط استعادة الحساب إلى بريدك');
  });

  @override
  Widget build(BuildContext context) => CaveIntro(
    child: _onboarding ? _Onboarding(onDone: _finishOnboarding) : _form(),
  );

  Widget _form() => _SceneSheet(
    scene: const OrbitScene(child: CaveLogo(size: 104)),
    title: 'الكهف منيب',
    subtitle: 'تواصل .. شارك .. كن أقرب',
    children: [
      _ModeSwitch(
        signUp: _signUp,
        onChanged: (v) => setState(() => _signUp = v),
      ),
      const SizedBox(height: 18),
      AutofillGroup(
        child: AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_signUp) ...[
                TextField(
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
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
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  labelText: 'البريد الإلكتروني',
                  prefixIcon: Icon(LucideIcons.mail),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _password,
                obscureText: !_showPassword,
                autofillHints: [
                  _signUp ? AutofillHints.newPassword : AutofillHints.password,
                ],
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'كلمة المرور',
                  prefixIcon: const Icon(LucideIcons.lock),
                  suffixIcon: IconButton(
                    tooltip: _showPassword
                        ? 'إخفاء كلمة المرور'
                        : 'إظهار كلمة المرور',
                    icon: Icon(
                      _showPassword ? LucideIcons.eyeOff : LucideIcons.eye,
                    ),
                    onPressed: () =>
                        setState(() => _showPassword = !_showPassword),
                  ),
                ),
              ),
              if (_signUp && !widget.backend.isLocal) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _invite,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'رمز الدعوة (إن وجد)',
                    helperText: 'بدون رمز ينتظر حسابك موافقة منيب',
                    prefixIcon: Icon(LucideIcons.keyRound),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      const SizedBox(height: 20),
      Button3D(
        _signUp ? 'إنشاء الحساب' : 'دخول',
        busy: _busy,
        onPressed: _submit,
      ),
      if (!widget.backend.isLocal) ...[
        const SizedBox(height: 12),
        Button3D(
          'المتابعة بحساب Google',
          tone: Tone.plain,
          icon: LucideIcons.badgeCheck,
          onPressed: _busy
              ? null
              : () => _run(
                  () => widget.backend.signInGoogle(inviteCode: _invite.text),
                ),
        ),
      ],
      if (!_signUp)
        TextButton(
          onPressed: _busy ? null : _forgot,
          child: const Text('نسيت كلمة المرور؟'),
        ),
      const SizedBox(height: 12),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon3D(Ico.shield, size: 24),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'لا يدخل إلا من يوافق عليه منيب أو يحمل رمز دعوة',
              style: TextStyle(color: context.muted, fontSize: 13.5),
            ),
          ),
        ],
      ),
    ],
  );
}

/// مبدّل «تسجيل الدخول / حساب جديد» بقرص مجسّم ينزلق.
class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.signUp, required this.onChanged});
  final bool signUp;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => Container(
    height: 54,
    padding: const EdgeInsets.all(5),
    decoration: BoxDecoration(
      color: context.soft,
      borderRadius: BorderRadius.circular(19),
    ),
    child: Stack(
      children: [
        AnimatedAlign(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutBack,
          alignment: signUp
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: .5,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                color: context.isDark ? const Color(0xFF33486E) : Colors.white,
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x2E0A1F44),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
            ),
          ),
        ),
        Row(
          children: [
            for (final (value, label) in const [
              (false, 'تسجيل الدخول'),
              (true, 'حساب جديد'),
            ])
              Expanded(
                child: Semantics(
                  button: true,
                  selected: value == signUp,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(value),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: value == signUp
                                ? context.ink
                                : context.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

/// حساب لم يُقبل بعد، أو أوقفه المدير.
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
    await attempt(context, action, done: done);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final pending = widget.user.status == 'pending';
    final (ico, title, body) = switch (widget.user.status) {
      'rejected' => (
        Ico.close,
        'لم تُقبل عضويتك',
        'تواصل مع منيب إن ظننت أن هذا خطأ.',
      ),
      'suspended' => (
        Ico.lock,
        'عضويتك معلّقة مؤقتًا',
        'لا يمكنك استعمال التطبيق الآن. ستعود تلقائيًا إن أُلغي التعليق.',
      ),
      'banned' => (
        Ico.ban,
        'حُظر هذا الحساب',
        'لم يعد هذا الحساب عضوًا في الكهف.',
      ),
      _ => (
        Ico.clock,
        'طلبك قيد المراجعة',
        'أهلًا ${widget.user.name}. حسابك بانتظار موافقة منيب، '
            'وستدخل تلقائيًا فور قبوله دون أي خطوة منك.',
      ),
    };
    return _SceneSheet(
      scene: SizedBox(
        height: 210,
        child: Center(
          child: FloatingIcon3D(ico, size: 132, cycles: pending ? null : 3),
        ),
      ),
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          body,
          textAlign: TextAlign.center,
          style: TextStyle(color: context.muted, fontSize: 16, height: 1.6),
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
          const SizedBox(height: 12),
          Button3D(
            'ادخل بالدعوة',
            busy: _busy,
            onPressed: () =>
                _run(() => widget.backend.redeemInvite(_invite.text)),
          ),
          const SizedBox(height: 14),
          Row3D(
            ico: Ico.check,
            title: 'أكّدت بريدي، تحقّق الآن',
            onTap: _busy
                ? null
                : () => _run(
                    widget.backend.refreshAccount,
                    done: 'حُدّثت حالة الحساب',
                  ),
          ),
          Row3D(
            ico: Ico.mail,
            title: 'أعد إرسال رابط تأكيد البريد',
            onTap: _busy
                ? null
                : () => _run(
                    widget.backend.resendEmailVerification,
                    done: 'أُرسل الرابط إلى بريدك إن لم يكن مؤكدًا',
                  ),
          ),
        ],
        const SizedBox(height: 12),
        Button3D(
          'تسجيل الخروج',
          tone: Tone.plain,
          icon: LucideIcons.logOut,
          onPressed: _busy ? null : () => _run(widget.backend.signOut),
        ),
      ],
    );
  }
}

/// تعريف من ثلاث صفحات يظهر أول مرة فقط.
class _Onboarding extends StatefulWidget {
  const _Onboarding({required this.onDone});
  final VoidCallback onDone;
  @override
  State<_Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<_Onboarding> {
  final _pages = PageController();
  int _page = 0;
  static const _content = [
    (
      Ico.group,
      [Ico.shield, Ico.key, Ico.heart],
      'دائرتك الخاصة',
      'مساحة مغلقة لك ولأصدقائك فقط، بدعوة أو بموافقة منيب.',
    ),
    (
      Ico.chat,
      [Ico.phone, Ico.video, Ico.mic],
      'رسائل ومكالمات',
      'دردشة خاصة وجماعية، ومكالمات صوت وفيديو مباشرة.',
    ),
    (
      Ico.camera,
      [Ico.picture, Ico.stories, Ico.like],
      'منشورات وقصص',
      'شارك صورك ولحظاتك، وقصصك تختفي بعد 24 ساعة.',
    ),
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  bool get _last => _page == _content.length - 1;

  /// المشهد يتحرك أسرع من النص أثناء السحب، فيبدو أقرب إلى العين.
  Widget _scene(int i, double width) => AnimatedBuilder(
    animation: _pages,
    builder: (context, _) {
      final at = _pages.hasClients && _pages.position.haveDimensions
          ? _pages.page ?? _page.toDouble()
          : _page.toDouble();
      final d = motionOff(context) ? 0.0 : i - at;
      final (hero, around, _, _) = _content[i];
      return Transform.translate(
        offset: Offset(-d * width * .35, 0),
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .001)
            ..rotateY(d * .8),
          child: OrbitScene(icons: around, child: Icon3D(hero, size: 150)),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LiquidBackground(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 22),
          child: Column(
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: widget.onDone,
                  child: const Text(
                    'تخطي',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => PageView.builder(
                    controller: _pages,
                    onPageChanged: (i) => setState(() => _page = i),
                    itemCount: _content.length,
                    itemBuilder: (context, i) {
                      final (_, _, title, body) = _content[i];
                      return Center(
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              _scene(i, min(box.maxWidth, 460)),
                              const SizedBox(height: 34),
                              Text(
                                title,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 31,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                body,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  height: 1.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _content.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: _page == i ? 28 : 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(
                          alpha: _page == i ? 1 : .4,
                        ),
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: min(MediaQuery.sizeOf(context).width, 460),
                child: Button3D(
                  _last ? 'ابدأ الآن' : 'التالي',
                  tone: _last ? Tone.mint : Tone.plain,
                  onPressed: _last
                      ? widget.onDone
                      : () => _pages.nextPage(
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.easeOutCubic,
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
