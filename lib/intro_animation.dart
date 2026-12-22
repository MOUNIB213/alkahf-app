import 'dart:math';

import 'package:flutter/material.dart';

/// أنيميشن بداية «الكهف» مثل فيديو منيب: كحلي داكن، جزيئات ذهبية
/// تتجمع لتشكّل قوس الكهف المنسوج، ثم «الكهف» الذهبية و«مرحبًا بك»،
/// ثم تذوب الطبقة لتظهر حقول الدخول تحتها.
class CaveIntro extends StatefulWidget {
  const CaveIntro({super.key, required this.child});
  final Widget child;
  @override
  State<CaveIntro> createState() => _CaveIntroState();
}

class _CaveIntroState extends State<CaveIntro>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 3400),
          )
          ..forward().whenComplete(() {
            if (mounted) setState(() => _done = true);
          });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    if (reduce || _done) return widget.child;
    return Stack(
      fit: StackFit.expand,
      children: [
        // حقول الدخول تظهر تدريجيًا في آخر الأنيميشن
        AnimatedBuilder(
          animation: _c,
          builder: (context, child) => Opacity(
            opacity: ((_c.value - 0.72) / 0.28).clamp(0.0, 1.0),
            child: child,
          ),
          child: widget.child,
        ),
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = _c.value;
              final fadeOut = 1 - ((t - 0.82) / 0.18).clamp(0.0, 1.0);
              return Opacity(
                opacity: fadeOut,
                child: Container(
                  color: const Color(0xFF050D1A),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(painter: _IntroPainter(t)),
                      Align(
                        alignment: const Alignment(0, 0.28),
                        child: Opacity(
                          opacity: ((t - 0.45) / 0.2).clamp(0.0, 1.0),
                          child: Transform.translate(
                            offset: Offset(
                              0,
                              18 * (1 - ((t - 0.45) / 0.2).clamp(0.0, 1.0)),
                            ),
                            child: const Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'الكهف',
                                  style: TextStyle(
                                    fontSize: 58,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFFF5B731),
                                    shadows: [
                                      Shadow(
                                        color: Color(0x99F5B731),
                                        blurRadius: 26,
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'مرحبًا بك',
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFFFD98A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _IntroPainter extends CustomPainter {
  _IntroPainter(this.t);
  final double t;

  static final _rnd = Random(7);
  // نقاط بداية الجزيئات متناثرة
  static final _starts = [
    for (var i = 0; i < 260; i++) Offset(_rnd.nextDouble(), _rnd.nextDouble()),
  ];

  /// نقاط على محيط قوس الكهف (قوس + جانبان) بإحداثيات نسبية.
  static List<Offset> _archPoints() {
    final pts = <Offset>[];
    // القوس العلوي: نصف دائرة ممدودة
    for (var i = 0; i < 150; i++) {
      final a = pi * (i / 149); // من اليمين لليسار فوق
      final r = 0.155 + 0.028 * ((i ~/ 15) % 3); // ثلاث طبقات نسيج
      pts.add(Offset(0.5 + r * 1.25 * cos(a), 0.34 - r * 1.05 * sin(a)));
    }
    // الجانبان النازلان
    for (var i = 0; i < 55; i++) {
      final y = 0.34 + (i / 54) * 0.16;
      final layer = 0.028 * ((i ~/ 8) % 3);
      pts.add(Offset(0.5 - 0.194 - layer, y));
      pts.add(Offset(0.5 + 0.194 + layer, y));
    }
    return pts;
  }

  static final _targets = _archPoints();
  static const _stitchColors = [
    Color(0xFFF5B731), // ذهبي
    Color(0xFF1565D8), // مرجاني
    Color(0xFF2EC4A6), // نعناعي
    Color(0xFFFFD98A),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // توهج خلفي دافئ
    canvas.drawCircle(
      Offset(w / 2, h * 0.32),
      w * 0.42,
      Paint()
        ..color = const Color(0xFFF5B731).withValues(alpha: 0.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 60),
    );
    final n = min(_starts.length, _targets.length);
    for (var i = 0; i < n; i++) {
      final stagger = (i % 40) / 40 * 0.25;
      final p = ((t - stagger) / 0.45).clamp(0.0, 1.0);
      final e = Curves.easeOutCubic.transform(p);
      final start = Offset(_starts[i].dx * w, _starts[i].dy * h);
      final target = Offset(_targets[i].dx * w, _targets[i].dy * h);
      // مسار منحني دوّار نحو الهدف
      final mid = Offset.lerp(start, target, e)!;
      final swirl = sin(e * pi) * 26;
      final pos = mid + Offset(swirl * cos(i * 1.3), swirl * sin(i * 1.3));
      final color = _stitchColors[i % _stitchColors.length];
      if (p < 1) {
        // جزيء ذهبي متوهج أثناء الطيران
        canvas.drawCircle(
          pos,
          1.6 + 1.4 * sin(e * pi),
          Paint()
            ..color = const Color(0xFFFFD98A).withValues(alpha: 0.9)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
        );
      } else {
        // غرزة نسيج على شكل V عند الوصول
        final paint = Paint()
          ..color = color
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          pos + const Offset(-4, -4),
          pos + const Offset(0, 3),
          paint,
        );
        canvas.drawLine(
          pos + const Offset(0, 3),
          pos + const Offset(4, -4),
          paint,
        );
      }
    }
    // فقاعتا دردشة ذهبيتان داخل القوس تظهران بعد اكتماله
    final bubbleP = ((t - 0.5) / 0.2).clamp(0.0, 1.0);
    if (bubbleP > 0) {
      final paint = Paint()
        ..color = const Color(0xFFF5B731).withValues(alpha: bubbleP)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6;
      final c = Offset(w / 2, h * 0.36);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: c + const Offset(-26, -8),
            width: 52,
            height: 36,
          ),
          const Radius.circular(12),
        ),
        paint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: c + const Offset(28, 22),
            width: 52,
            height: 36,
          ),
          const Radius.circular(12),
        ),
        paint,
      );
      final dot = Paint()
        ..color = const Color(0xFFFFD98A).withValues(alpha: bubbleP);
      for (var i = -1; i <= 1; i++) {
        canvas.drawCircle(c + Offset(-26 + i * 13.0, -8), 3, dot);
        canvas.drawCircle(c + Offset(28 + i * 13.0, 22), 3, dot);
      }
    }
    // غبار ذهبي متناثر دائم
    for (var i = 0; i < 70; i++) {
      final x = ((i * 137.5) % 100) / 100 * w;
      final y = ((i * 89.3 + t * 40) % 100) / 100 * h;
      canvas.drawCircle(
        Offset(x, y),
        1.1,
        Paint()..color = const Color(0xFFFFD98A).withValues(alpha: 0.35),
      );
    }
  }

  @override
  bool shouldRepaint(_IntroPainter old) => old.t != t;
}
