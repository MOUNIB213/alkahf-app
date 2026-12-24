import 'dart:math';

import 'package:flutter/material.dart';

import 'theme.dart';

/// كل حركة زخرفية تسأل هنا: إعداد النظام أو «تقليل الحركة» في التطبيق.
bool motionOff(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) || caveReduceMotion.value;

/// حركة متكررة تعطي [t] من 0 إلى 1. [cycles] تحدّ التكرار ثم تستقر الحركة،
/// فلا يبقى الهاتف يرسم 60 إطارًا في الثانية لشاشة ساكنة.
class Loop extends StatefulWidget {
  const Loop({
    super.key,
    required this.builder,
    this.duration = const Duration(seconds: 3),
    this.cycles,
    this.still = 0,
    this.child,
  });
  final Widget Function(BuildContext context, double t, Widget? child) builder;
  final Duration duration;
  final int? cycles;

  /// القيمة الثابتة عند إيقاف الحركة.
  final double still;
  final Widget? child;
  @override
  State<Loop> createState() => _LoopState();
}

class _LoopState extends State<Loop> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: widget.duration);

  @override
  void initState() {
    super.initState();
    caveReduceMotion.addListener(_toggled);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  void _sync() {
    if (motionOff(context)) {
      _c.stop();
    } else if (!_c.isAnimating && !_c.isCompleted) {
      _c.repeat(count: widget.cycles);
    }
  }

  void _toggled() => setState(_sync);

  @override
  void dispose() {
    caveReduceMotion.removeListener(_toggled);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => motionOff(context)
      ? widget.builder(context, widget.still, widget.child)
      : AnimatedBuilder(
          animation: _c,
          child: widget.child,
          builder: (context, child) => widget.builder(context, _c.value, child),
        );
}

/// دخول مرة واحدة: ظهور وصعود وتكبير خفيف. [order] يؤخر العناصر المتتابعة.
class Appear extends StatefulWidget {
  const Appear({
    super.key,
    required this.child,
    this.order = 0,
    this.dy = 18,
    this.scale = .96,
    this.curve = Curves.easeOutCubic,
  });
  final Widget child;
  final int order;
  final double dy, scale;
  final Curve curve;
  @override
  State<Appear> createState() => _AppearState();
}

class _AppearState extends State<Appear> with SingleTickerProviderStateMixin {
  late final int _delay = min(widget.order, 8) * 55;
  late final _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 420 + _delay),
  )..forward();
  late final _a = CurvedAnimation(
    parent: _c,
    curve: Interval(_delay / (420 + _delay), 1, curve: widget.curve),
  );

  @override
  void dispose() {
    _a.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => motionOff(context)
      ? widget.child
      : AnimatedBuilder(
          animation: _a,
          child: widget.child,
          builder: (context, child) => Opacity(
            opacity: _a.value.clamp(0, 1),
            child: Transform.translate(
              offset: Offset(0, widget.dy * (1 - _a.value)),
              child: Transform.scale(
                scale: widget.scale + (1 - widget.scale) * _a.value,
                child: child,
              ),
            ),
          ),
        );
}

/// انتقال الشاشات: الجديدة تنزلق فوق السابقة، والسابقة تتراجع قليلًا.
class CaveTransitions extends PageTransitionsBuilder {
  const CaveTransitions();
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (motionOff(context)) return child;
    final dir = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    final enter = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final leave = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return SlideTransition(
      position: Tween(
        begin: route.fullscreenDialog ? const Offset(0, 1) : Offset(dir, 0),
        end: Offset.zero,
      ).animate(enter),
      child: SlideTransition(
        position: Tween(
          begin: Offset.zero,
          end: Offset(-dir * .22, 0),
        ).animate(leave),
        child: child,
      ),
    );
  }
}

/// خلفية لونية حية: مساحات ضوء زرقاء ونعناعية تتحرك ببطء.
class LiquidBackground extends StatelessWidget {
  const LiquidBackground({super.key, this.child});
  final Widget? child;
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      RepaintBoundary(
        child: Loop(
          duration: const Duration(seconds: 16),
          still: .2,
          builder: (_, t, _) => CustomPaint(painter: _LiquidPainter(t)),
        ),
      ),
      ?child,
    ],
  );
}

class _LiquidPainter extends CustomPainter {
  _LiquidPainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.clipRect(rect);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF2B86F5), Color(0xFF1558C9), Color(0xFF0D3E94)],
        ).createShader(rect),
    );
    void blob(Color color, double x, double y, double r, double phase) {
      final a = (t + phase) * 2 * pi;
      final center = Offset(
        size.width * (x + .16 * cos(a)),
        size.height * (y + .10 * sin(a)),
      );
      final radius = size.longestSide * r;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    blob(const Color(0xB35CC8FF), .15, .10, .38, 0);
    blob(const Color(0x992EC4A6), .92, .78, .42, .35);
    blob(const Color(0x8038A8F8), .60, .40, .30, .7);
  }

  @override
  bool shouldRepaint(_LiquidPainter old) => old.t != t;
}

/// لمعة تمر فوق هياكل التحميل.
class Shimmer extends StatelessWidget {
  const Shimmer({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Loop(
    duration: const Duration(milliseconds: 1500),
    still: -1,
    child: child,
    builder: (context, t, child) => ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (r) => LinearGradient(
        colors: [
          Colors.white.withValues(alpha: 0),
          Colors.white.withValues(alpha: context.isDark ? .10 : .65),
          Colors.white.withValues(alpha: 0),
        ],
        stops: const [.35, .5, .65],
        transform: _Slide(1 - 2 * t),
      ).createShader(r),
      child: child,
    ),
  );
}

class _Slide extends GradientTransform {
  const _Slide(this.x);
  final double x;
  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * x, 0, 0);
}

/// نقاط «يكتب الآن».
class TypingDots extends StatelessWidget {
  const TypingDots({super.key});
  @override
  Widget build(BuildContext context) => Loop(
    duration: const Duration(milliseconds: 1100),
    still: .25,
    builder: (context, t, _) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Transform.translate(
            offset: Offset(0, -4 * max(0, sin((t - i * .16) * 2 * pi))),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: context.muted,
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    ),
  );
}

/// دوائر تتسع من المركز: رنين المكالمة والبحث القريب.
class Ripples extends StatelessWidget {
  const Ripples({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.size = 260,
    this.active = true,
  });
  final Widget child;
  final Color color;
  final double size;
  final bool active;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: Stack(
      alignment: Alignment.center,
      children: [
        if (active)
          Positioned.fill(
            child: RepaintBoundary(
              child: Loop(
                duration: const Duration(milliseconds: 2600),
                still: .5,
                builder: (_, t, _) =>
                    CustomPaint(painter: _RipplePainter(t, color)),
              ),
            ),
          ),
        child,
      ],
    ),
  );
}

class _RipplePainter extends CustomPainter {
  _RipplePainter(this.t, this.color);
  final double t;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1;
      canvas.drawCircle(
        size.center(Offset.zero),
        size.shortestSide / 2 * (.38 + .62 * p),
        Paint()..color = color.withValues(alpha: .26 * (1 - p)),
      );
    }
  }

  @override
  bool shouldRepaint(_RipplePainter old) => old.t != t || old.color != color;
}

/// حلقة القصة: قطاع لكل قصة، تدور دورة عند ظهورها ثم تستقر.
class StoryRing extends StatelessWidget {
  const StoryRing({super.key, required this.child, this.count = 1});
  final Widget child;
  final int count;
  @override
  Widget build(BuildContext context) => Loop(
    duration: const Duration(milliseconds: 1800),
    cycles: 1,
    builder: (_, t, child) => CustomPaint(
      painter: _RingPainter(Curves.easeOutCubic.transform(t), count),
      child: child,
    ),
    child: Padding(padding: const EdgeInsets.all(6), child: child),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.t, this.count);
  final double t;
  final int count;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.shortestSide / 2 - 2,
    );
    final n = count.clamp(1, 12);
    final gap = n == 1 ? 0.0 : .16;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: const [
          CaveColors.mint,
          CaveColors.sky,
          CaveColors.primary,
          CaveColors.mint,
        ],
        transform: GradientRotation(t * 2 * pi),
      ).createShader(rect);
    for (var i = 0; i < n; i++) {
      canvas.drawArc(
        rect,
        -pi / 2 + t * 2 * pi + i * 2 * pi / n + gap / 2,
        2 * pi / n - gap,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.t != t || old.count != count;
}
