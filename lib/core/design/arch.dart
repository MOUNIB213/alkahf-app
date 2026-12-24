import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'tokens.dart';

/// فتحة الكهف: قوس كامل من فوق، وقدمان بزاوية صغيرة من تحت.
/// كل ما «تنظر إلى داخله» في التطبيق بهذا الشكل: الأشخاص والقصص والدخول.
Path archPath(Rect r, {double foot = 0, double? rise}) {
  final h = math.min(rise ?? r.width / 2, r.height - foot);
  final f = math.min(foot, r.width / 2);
  return Path()
    ..moveTo(r.left, r.bottom - f)
    ..lineTo(r.left, r.top + h)
    ..arcToPoint(
      Offset(r.center.dx, r.top),
      radius: Radius.elliptical(r.width / 2, h),
    )
    ..arcToPoint(
      Offset(r.right, r.top + h),
      radius: Radius.elliptical(r.width / 2, h),
    )
    ..lineTo(r.right, r.bottom - f)
    ..arcToPoint(Offset(r.right - f, r.bottom), radius: Radius.circular(f))
    ..lineTo(r.left + f, r.bottom)
    ..arcToPoint(Offset(r.left, r.bottom - f), radius: Radius.circular(f))
    ..close();
}

/// الشكل نفسه حدًّا لأي ودجت (قص، ظل، إطار).
class ArchBorder extends ShapeBorder {
  const ArchBorder({this.foot = 0, this.side = BorderSide.none});
  final double foot;
  final BorderSide side;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);
  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      archPath(rect.deflate(side.width), foot: math.max(0, foot - side.width));
  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      archPath(rect, foot: foot);
  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawPath(
      archPath(rect.deflate(side.width / 2), foot: foot),
      side.toPaint()..style = PaintingStyle.stroke,
    );
  }

  @override
  ShapeBorder scale(double t) =>
      ArchBorder(foot: foot * t, side: side.scale(t));
}

/// حافة صخر منحوتة باليد حول الفتحة: ثابتة الشكل لكل طبقة، لا عشوائية.
Path _hewn(Rect open, double grow, int layer) {
  final r = open.inflate(grow);
  final rise = r.width / 2;
  final cx = r.center.dx;
  final spring = r.top + rise;
  double wobble(double a) =>
      math.sin(a * 3 + layer * 1.7) * grow * .055 +
      math.sin(a * 7 + layer * 2.9) * grow * .03;
  final p = Path()..moveTo(r.left + wobble(0), open.bottom);
  const steps = 40;
  for (var i = 0; i <= steps; i++) {
    final a = math.pi * i / steps;
    final rr = rise + wobble(a);
    p.lineTo(cx - math.cos(a) * rr, spring - math.sin(a) * rr);
  }
  return p
    ..lineTo(r.right - wobble(math.pi), open.bottom)
    ..close();
}

/// مشهد الكهف: طبقات حجر، ثم الفتحة المضاءة، ثم فانوس يتدلى من قمتها.
/// المقدمة وشاشة الدخول هما المشهد نفسه بقيم مختلفة.
class CavePainter extends CustomPainter {
  CavePainter({
    required this.tokens,
    required this.opening,
    this.draw = 1,
    this.strata = 1,
    this.light = 1,
    this.sway = 0,
    this.lantern = 26,
    this.depth = 26,
  });

  final CaveTokens tokens;
  final Rect opening;

  /// رسم حافة القوس، ثم ظهور الطبقات، ثم اجتماع الضوء (0–1 لكل منها).
  final double draw, strata, light;

  /// ميل الفانوس بالراديان، وعرضه، وسُمك طبقة الصخر.
  final double sway, lantern, depth;

  @override
  void paint(Canvas canvas, Size size) {
    final t = tokens;
    canvas.drawRect(Offset.zero & size, Paint()..color = t.rock.first);
    final n = t.rock.length;
    for (var i = 1; i < n; i++) {
      // من الداخل إلى الخارج: الطبقة الأقرب للفتحة تظهر أولًا.
      final order = n - 1 - i;
      final v = CaveMotion.part(strata, order * .16, order * .16 + .5);
      if (v == 0) continue;
      final grow = depth * (n - i) * (.55 + .45 * v);
      canvas.drawPath(
        _hewn(opening, grow, i),
        Paint()..color = t.rock[i].withValues(alpha: v),
      );
    }

    final arch = archPath(opening);
    if (opening.bottom < size.height && strata > 0) {
      // الأرض أمام الباب، وضوء الداخل ممدود عليها.
      final floor = Rect.fromLTRB(0, opening.bottom, size.width, size.height);
      canvas.drawRect(
        floor,
        Paint()..color = t.rock[1].withValues(alpha: strata),
      );
      final reach = opening.width * .8;
      canvas.drawPath(
        Path()..addPolygon([
          opening.bottomLeft,
          opening.bottomRight,
          opening.bottomRight.translate(reach * .55, reach),
          opening.bottomLeft.translate(-reach * .55, reach),
        ], true),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              t.surface.withValues(alpha: light * .85),
              t.surface.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTWH(0, opening.bottom, size.width, reach)),
      );
    }
    if (strata > 0) {
      canvas.drawPath(
        arch,
        Paint()..color = t.surface.withValues(alpha: strata.clamp(0, 1)),
      );
    }
    if (light > 0) {
      canvas
        ..save()
        ..clipPath(arch);
      final c = Offset(opening.center.dx, opening.top + lantern * 2.3);
      final radius = opening.width * (.35 + .4 * light);
      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              t.glow.withValues(alpha: t.glow.a * light),
              t.glow.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: radius)),
      );
      canvas.restore();
    }
    if (draw > 0 && draw < 1 || strata < 1) {
      final m = arch.computeMetrics().first;
      // القوس يُرسم من القدمين معًا ويلتقي عند القمة.
      final stroke = Paint()
        ..color = t.ink.withValues(alpha: 1 - strata)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3;
      final side = (m.length - opening.width) / 2;
      canvas.drawPath(m.extractPath(0, side * draw), stroke);
      canvas.drawPath(m.extractPath(side * (2 - draw), side * 2), stroke);
    }
    if (light > 0) {
      canvas
        ..save()
        ..translate(opening.center.dx, opening.top)
        ..rotate(sway);
      paintLantern(canvas, t, lantern, light);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(CavePainter o) =>
      o.opening != opening ||
      o.draw != draw ||
      o.strata != strata ||
      o.light != light ||
      o.sway != sway ||
      o.tokens != tokens;
}

/// فانوس معلّق من نقطة الأصل. لا نص عليه، ولونه الكهرماني الوحيد في المشهد.
void paintLantern(Canvas canvas, CaveTokens t, double w, double light) {
  final metal = Paint()..color = t.isDark ? t.inkSoft : t.ink;
  final wire = Paint()
    ..color = metal.color
    ..style = PaintingStyle.stroke
    ..strokeWidth = w * .07;
  final top = w * .95;
  canvas.drawLine(Offset.zero, Offset(0, top - w * .2), wire);
  canvas.drawCircle(Offset(0, top - w * .1), w * .11, wire);
  // القبة ثم الزجاج ثم القاعدة.
  canvas.drawPath(
    Path()
      ..moveTo(-w * .36, top + w * .32)
      ..quadraticBezierTo(-w * .26, top + w * .02, 0, top)
      ..quadraticBezierTo(w * .26, top + w * .02, w * .36, top + w * .32)
      ..close(),
    metal,
  );
  final glass = Path()
    ..moveTo(-w * .32, top + w * .36)
    ..lineTo(w * .32, top + w * .36)
    ..quadraticBezierTo(w * .5, top + w * .8, w * .26, top + w * 1.16)
    ..lineTo(-w * .26, top + w * 1.16)
    ..quadraticBezierTo(-w * .5, top + w * .8, -w * .32, top + w * .36)
    ..close();
  canvas.drawPath(
    glass,
    Paint()..color = Color.lerp(t.sunken, t.amber, light)!,
  );
  canvas.drawPath(
    Path()
      ..moveTo(0, top + w * .5)
      ..quadraticBezierTo(w * .22, top + w * .82, 0, top + w * 1.04)
      ..quadraticBezierTo(-w * .22, top + w * .82, 0, top + w * .5)
      ..close(),
    Paint()..color = t.amberTint.withValues(alpha: t.isDark ? 0 : light),
  );
  if (t.isDark) {
    canvas.drawCircle(
      Offset(0, top + w * .82),
      w * .13,
      Paint()..color = t.primaryHover.withValues(alpha: light),
    );
  }
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(-w * .34, top + w * 1.18, w * .68, w * .17),
      Radius.circular(w * .06),
    ),
    metal,
  );
}

/// الشعار: الفتحة، وضوؤها، وصديقان (فقاعتا حديث) حوله.
class CaveMark extends StatelessWidget {
  const CaveMark({super.key, this.size = 48, this.mono = false});
  final double size;
  final bool mono;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: CaveMarkPainter(mono: mono ? context.cave.ink : null),
  );
}

class CaveMarkPainter extends CustomPainter {
  const CaveMarkPainter({this.mono, this.background = true});
  final Color? mono;
  final bool background;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.scale(s);
    // ألوان الشعار ثابتة في المظهرين لأنه يظهر أيضًا على شاشة الهاتف.
    const t = CaveTokens.light;
    Paint fill(Color c) => Paint()..color = c;
    if (mono == null && background) {
      canvas.drawRRect(
        RRect.fromLTRBR(0, 0, 100, 100, const Radius.circular(24)),
        fill(t.primary),
      );
    }
    final outer = archPath(const Rect.fromLTWH(18, 15, 64, 70), foot: 5);
    final inner = archPath(const Rect.fromLTWH(26, 23, 48, 62), foot: 1);
    if (mono != null) {
      canvas.drawPath(
        Path.combine(PathOperation.difference, outer, inner),
        fill(mono!),
      );
    } else {
      canvas.drawPath(outer, fill(t.surface));
      canvas.drawPath(inner, fill(t.amber));
    }
    canvas
      ..saveLayer(null, Paint())
      ..clipPath(inner);
    // فقاعة خلفية وأمامية، ذيلاهما نحو الأرض كأنهما جالسان.
    Path bubble(double x, double y, double w, double h, double tail) => Path()
      ..addRRect(RRect.fromLTRBR(x, y, x + w, y + h, Radius.circular(h * .46)))
      ..addPolygon([
        Offset(tail - 4, y + h - 5),
        Offset(tail + 4, y + h - 5),
        Offset(tail, y + h + 6),
      ], true);
    canvas.drawPath(bubble(46, 43, 25, 18, 62), fill(mono ?? t.mint));
    final front = bubble(29, 55, 31, 21, 40);
    // فراغ بين الصديقين: يُمحى من الطبقة فيظهر ما خلفها في كل النسخ.
    canvas.drawPath(
      front,
      Paint()
        ..blendMode = BlendMode.clear
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    canvas.drawPath(front, fill(mono ?? t.primary));
    canvas.restore();
  }

  @override
  bool shouldRepaint(CaveMarkPainter o) => o.mono != mono;
}
