import 'dart:math';

import 'package:flutter/material.dart';

import 'motion.dart';
import 'three_d.dart';

/// شعار التطبيق: حرف «ك» مجسّم.
class CaveLogo extends StatelessWidget {
  const CaveLogo({super.key, this.size = 96});
  final double size;
  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/branding/logo.png',
    width: size,
    height: size,
    filterQuality: FilterQuality.medium,
    semanticLabel: 'شعار الكهف',
  );
}

const _orbit = [Ico.chat, Ico.heart, Ico.camera, Ico.phone, Ico.like, Ico.bell];

/// موشن البداية: الأيقونات تنطلق من المركز، والشعار يدور ويستقر، ثم تنفتح
/// دائرة تكشف ما تحتها.
class CaveIntro extends StatefulWidget {
  const CaveIntro({super.key, required this.child});
  final Widget child;
  @override
  State<CaveIntro> createState() => _CaveIntroState();
}

class _CaveIntroState extends State<CaveIntro>
    with SingleTickerProviderStateMixin {
  late final _c =
      AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 2600),
        )
        ..forward().whenComplete(() {
          if (mounted) setState(() => _done = true);
        });
  bool _done = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _part(double from, double to, Curve curve) =>
      curve.transform(((_c.value - from) / (to - from)).clamp(0, 1));

  @override
  Widget build(BuildContext context) {
    if (_done || motionOff(context)) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final open = _part(.80, 1, Curves.easeInCubic);
        return Stack(
          fit: StackFit.expand,
          children: [
            if (open > 0) child!,
            // فوق أي Scaffold: بلا Material يظهر النص بخط النظام مسطّرًا.
            ClipPath(
              clipper: _Hole(open),
              child: Material(child: _scene()),
            ),
          ],
        );
      },
    );
  }

  Widget _scene() {
    final out = _part(.05, .5, Curves.easeOutBack);
    final back = _part(.62, .80, Curves.easeInBack);
    final logo = _part(.12, .52, Curves.elasticOut);
    final name = _part(.34, .56, Curves.easeOutCubic);
    return LiquidBackground(
      child: Center(
        child: SizedBox(
          width: 320,
          height: 480,
          child: Stack(
            alignment: Alignment.center,
            children: [
              for (final (i, ico) in _orbit.indexed)
                Transform.translate(
                  offset: Offset.fromDirection(
                    i * 2 * pi / _orbit.length + _c.value * 1.6,
                    138 * (out - back),
                  ),
                  child: Transform.scale(
                    scale: (out - back).clamp(0, 1.2),
                    child: Icon3D(ico, size: 50),
                  ),
                ),
              Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, .0016)
                  ..rotateY((1 - _part(.12, .55, Curves.easeOutCubic)) * pi)
                  ..scaleByDouble(logo, logo, 1, 1),
                child: const CaveLogo(size: 124),
              ),
              Positioned(
                bottom: 0,
                child: Opacity(
                  opacity: name,
                  child: Transform.translate(
                    offset: Offset(0, 22 * (1 - name)),
                    child: const Text(
                      'الكهف',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hole extends CustomClipper<Path> {
  _Hole(this.t);
  final double t;
  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addOval(
      Rect.fromCircle(
        center: size.center(Offset.zero),
        radius: size.longestSide * .75 * t,
      ),
    );
  @override
  bool shouldReclip(_Hole old) => old.t != t;
}

/// أثناء انتظار الحساب: الشعار ينبض بلا تأخير مصطنع.
class SplashWait extends StatelessWidget {
  const SplashWait({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: LiquidBackground(
      child: Center(
        child: Semantics(
          label: 'جارٍ فتح التطبيق',
          child: Ripples(
            size: 300,
            child: Loop(
              duration: const Duration(milliseconds: 1500),
              child: const CaveLogo(size: 116),
              builder: (_, t, child) => Transform.scale(
                scale: 1 + .05 * sin(t * 2 * pi),
                child: child,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// أيقونات ثلاثية الأبعاد تسبح حول [child]، أعلى شاشة الدخول.
class OrbitScene extends StatelessWidget {
  const OrbitScene({super.key, required this.child, this.icons = _orbit});
  final Widget child;
  final List<Ico> icons;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 230,
    child: LayoutBuilder(
      builder: (context, box) => Loop(
        duration: const Duration(seconds: 18),
        still: .04,
        child: child,
        builder: (context, t, child) => Stack(
          alignment: Alignment.center,
          children: [
            // خلف الشعار ثم أمامه: مدار مائل بعمق حقيقي.
            for (final front in [false, true]) ...[
              if (front) child!,
              for (final (i, ico) in icons.indexed)
                if (_at(i, t).$2 >= 0 == front) _icon(ico, _at(i, t), box),
            ],
          ],
        ),
      ),
    ),
  );

  (double, double) _at(int i, double t) {
    final a = (t + i / icons.length) * 2 * pi;
    return (cos(a), sin(a));
  }

  Widget _icon(Ico ico, (double, double) at, BoxConstraints box) {
    final (x, z) = at;
    final near = (z + 1) / 2;
    return Transform.translate(
      offset: Offset(x * min(box.maxWidth * .40, 190), 68 * z),
      child: Opacity(
        opacity: .55 + .45 * near,
        child: Icon3D(ico, size: 34 + 24 * near),
      ),
    );
  }
}
