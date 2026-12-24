import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/arch.dart';
import '../../../core/design/components.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/gen/strings.dart';

/// باب الكهف: المقدمة والدخول مشهد واحد.
///
/// القوس يرسم نفسه، فتتراكم حوله طبقات الحجر، فيُضاء الفانوس، فيصعد الاسم،
/// ثم يقترب المشهد حتى يصير داخل الكهف هو صفحة الدخول. لمسة واحدة تتخطاه.
class EntranceScreen extends StatefulWidget {
  const EntranceScreen({
    super.key,
    required this.onSignIn,
    required this.onGoogle,
    required this.onForgot,
    required this.onCreateAccount,
    this.playIntro = true,
    this.busy = false,
    this.error,
  });
  final void Function(String email, String password) onSignIn;
  final VoidCallback onGoogle, onForgot, onCreateAccount;

  /// مرة واحدة في الجلسة.
  final bool playIntro;
  final bool busy;

  /// رسالة عربية جاهزة من طبقة البيانات، لا استثناء خام.
  final String? error;

  @override
  State<EntranceScreen> createState() => _EntranceScreenState();
}

class _EntranceScreenState extends State<EntranceScreen>
    with TickerProviderStateMixin {
  late final _intro = AnimationController(
    vsync: this,
    duration: CaveMotion.intro,
  );
  // هزة الفانوس بعد أن يُضاء: تخفت ثم تسكن، ولا تدور إلى الأبد.
  late final _sway = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidden = true;

  @override
  void initState() {
    super.initState();
    _intro.addListener(() {
      if (_intro.value > .5 && _sway.value == 0 && !CaveMotion.off(context)) {
        _sway.forward();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_intro.value != 0 || _intro.isAnimating) return;
    if (!widget.playIntro || CaveMotion.off(context)) {
      _intro.value = 1;
    } else {
      _intro.forward();
    }
  }

  @override
  void dispose() {
    for (final d in [_intro, _sway]) {
      d.dispose();
    }
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _skip() =>
      _intro.animateTo(1, duration: CaveMotion.sheet, curve: CaveMotion.curve);

  void _submit() {
    if (_form.currentState!.validate()) {
      widget.onSignIn(_email.text.trim(), _password.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: t.rock.first,
      body: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final openW = (w - 28).clamp(0.0, 440.0);
          final top = pad.top + 62;
          final full = Rect.fromLTWH(
            (w - openW) / 2,
            top,
            openW,
            (box.maxHeight < 660 ? 700 : box.maxHeight) - top + 60,
          );
          final far = Rect.fromCenter(
            center: Offset(w / 2, box.maxHeight * .46),
            width: 172,
            height: 214,
          );
          return SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: AnimatedBuilder(
                animation: Listenable.merge([_intro, _sway]),
                builder: (context, _) {
                  final v = _intro.value;
                  final open = CaveMotion.part(v, .66, 1);
                  final rect = Rect.lerp(far, full, open)!;
                  final s = _sway.value;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: v < 1 ? _skip : null,
                    child: CustomPaint(
                      painter: CavePainter(
                        tokens: t,
                        opening: rect,
                        draw: CaveMotion.part(v, 0, .3),
                        strata: ((v - .2) / .35).clamp(0, 1),
                        light: CaveMotion.part(v, .4, .7),
                        sway: s == 0 || s == 1
                            ? 0
                            : .16 * (1 - s) * (1 - s) * _wave(s * 3.5),
                        lantern: 24 + 4 * open,
                        depth: 15 + 2 * open,
                      ),
                      child: Stack(
                        children: [_content(context, v, openW, rect.top, open)],
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  static double _wave(double turns) {
    // موجة جيبية دون استيراد: مثلث منعّم يكفي للعين.
    final x = (turns % 1) * 2 - 1;
    return 4 * x * (1 - x.abs());
  }

  Widget _content(
    BuildContext context,
    double v,
    double openW,
    double top,
    double open,
  ) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final name = CaveMotion.part(v, .5, .74);
    final form = CaveMotion.part(v, .84, 1);
    return Padding(
      padding: EdgeInsets.only(top: top + 76 + 6 * open),
      child: Center(
        child: SizedBox(
          width: openW - 40,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Opacity(
                opacity: name,
                child: Transform.translate(
                  offset: Offset(0, 22 * (1 - name)),
                  child: Center(
                    child: CaveWordmark(
                      s.appName,
                      size: 34 + 8 * open,
                      progress: CaveMotion.part(v, .62, .86),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              IgnorePointer(
                ignoring: v < 1,
                child: Opacity(
                  opacity: form,
                  child: ExcludeSemantics(
                    excluding: v < 1,
                    child: _fields(context, t, s),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fields(BuildContext context, CaveTokens t, CaveStrings s) => Form(
    key: _form,
    child: AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            autocorrect: false,
            style: CaveType.body.copyWith(color: t.ink, height: 1.4),
            decoration: InputDecoration(
              hintText: s.loginEmail,
              prefixIcon: const Icon(LucideIcons.mail, size: 20),
            ),
            validator: (v) =>
                RegExp(r'^\S+@\S+\.\S+$').hasMatch((v ?? '').trim())
                ? null
                : s.errEmail,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _password,
            obscureText: _hidden,
            autofillHints: const [AutofillHints.password],
            onFieldSubmitted: (_) => _submit(),
            style: CaveType.body.copyWith(color: t.ink, height: 1.4),
            decoration: InputDecoration(
              hintText: s.loginPassword,
              prefixIcon: const Icon(LucideIcons.lock, size: 20),
              suffixIcon: IconButton(
                tooltip: _hidden ? s.showPassword : s.hidePassword,
                icon: Icon(
                  _hidden ? LucideIcons.eye : LucideIcons.eyeOff,
                  size: 20,
                ),
                onPressed: () => setState(() => _hidden = !_hidden),
              ),
            ),
            validator: (v) => (v ?? '').length < 6 ? s.errPassword : null,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _TextLink(s.forgotPassword, onTap: widget.onForgot),
          ),
          if (widget.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  widget.error!,
                  style: CaveType.caption.copyWith(color: t.stopInk),
                ),
              ),
            ),
          CaveButton(s.signIn, busy: widget.busy, onTap: _submit),
          const SizedBox(height: 10),
          CaveButton(
            s.signInGoogle,
            tone: CaveTone.quiet,
            leading: const _GoogleG(),
            onTap: widget.busy ? null : widget.onGoogle,
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                s.noAccount,
                style: CaveType.body.copyWith(color: t.inkSoft, fontSize: 15),
              ),
              _TextLink(s.createAccount, onTap: widget.onCreateAccount),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    ),
  );
}

class _TextLink extends StatelessWidget {
  const _TextLink(this.text, {required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => CavePressable(
    onTap: onTap,
    tilt: 0,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Center(
          widthFactor: 1,
          child: Text(
            text,
            style: CaveType.label.copyWith(
              color: context.cave.steel,
              fontSize: 15,
            ),
          ),
        ),
      ),
    ),
  );
}

/// علامة Google بألوانها الرسمية (شرط استعمالها)، لا ألوان المظهر.
class _GoogleG extends StatelessWidget {
  const _GoogleG();
  @override
  Widget build(BuildContext context) =>
      const CustomPaint(size: Size.square(19), painter: _GooglePainter());
}

class _GooglePainter extends CustomPainter {
  const _GooglePainter();
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width * .21;
    final r = (Offset.zero & s).deflate(w / 2);
    Paint p(int c) => Paint()
      ..color = Color(c)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    canvas
      ..drawArc(r, -.12, .95, false, p(0xFF4285F4))
      ..drawArc(r, .8, 1.55, false, p(0xFF34A853))
      ..drawArc(r, 2.3, 1.1, false, p(0xFFFBBC05))
      ..drawArc(r, 3.35, 2.2, false, p(0xFFEA4335))
      ..drawRect(
        Rect.fromLTWH(s.width * .5, s.height * .5 - w / 2, s.width * .5, w),
        Paint()..color = const Color(0xFF4285F4),
      );
  }

  @override
  bool shouldRepaint(_GooglePainter o) => false;
}
