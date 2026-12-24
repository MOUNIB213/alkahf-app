import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'tokens.dart';

/// كل ما يُلمس في التطبيق: قطرة من موضع الإصبع، وضوء يتبعه، وميل خفيف نحوه.
///
/// الحركة تحويل وشفافية فقط، وتُقاطَع في أي لحظة. عند تقليل الحركة يبقى
/// تغيّر اللون وحده حتى يعرف المستخدم أن ضغطته وصلت.
class CavePressable extends StatefulWidget {
  const CavePressable({
    super.key,
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.label,
    this.selected,
    this.shape = const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(CaveSpace.rControl)),
    ),
    this.ink,
    this.tilt = .05,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// وصف لقارئ الشاشة حين لا يكفي النص الظاهر.
  final String? label;
  final bool? selected;
  final ShapeBorder shape;

  /// لون القطرة والضوء؛ الافتراضي حبر المظهر.
  final Color? ink;

  /// أقصى ميل بالراديان. صفر للصفوف العريضة.
  final double tilt;

  @override
  State<CavePressable> createState() => _CavePressableState();
}

class _CavePressableState extends State<CavePressable>
    with TickerProviderStateMixin {
  late final _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 90),
    reverseDuration: CaveMotion.press,
  );
  late final _drop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );
  final _at = ValueNotifier<Offset>(Offset.zero);
  bool _focused = false;

  bool get _enabled => widget.onTap != null || widget.onLongPress != null;

  @override
  void dispose() {
    _press.dispose();
    _drop.dispose();
    _at.dispose();
    super.dispose();
  }

  void _down(PointerDownEvent e) {
    if (!_enabled) return;
    _at.value = e.localPosition;
    _press.forward();
    if (!CaveMotion.off(context)) _drop.forward(from: 0);
  }

  void _up([_]) => _press.reverse();

  @override
  Widget build(BuildContext context) {
    final ink = widget.ink ?? context.cave.ink;
    final off = CaveMotion.off(context);
    return Semantics(
      button: true,
      enabled: _enabled,
      selected: widget.selected,
      label: widget.label,
      excludeSemantics: widget.label != null,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: FocusableActionDetector(
        enabled: _enabled,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => widget.onTap?.call(),
          ),
        },
        child: Listener(
          onPointerDown: _down,
          onPointerMove: (e) => _at.value = e.localPosition,
          onPointerUp: _up,
          onPointerCancel: _up,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: widget.onTap,
            onLongPress: widget.onLongPress == null
                ? null
                : () {
                    HapticFeedback.mediumImpact();
                    widget.onLongPress!();
                  },
            child: AnimatedBuilder(
              animation: Listenable.merge([_press, _drop, _at]),
              child: widget.child,
              builder: (context, child) {
                final v = _press.value;
                return Transform(
                  alignment: Alignment.center,
                  transform: off || v == 0
                      ? Matrix4.identity()
                      : _tilted(context.size ?? Size.zero, v),
                  child: CustomPaint(
                    foregroundPainter: _TouchPainter(
                      at: _at.value,
                      press: v,
                      drop: off ? 0 : _drop.value,
                      ink: ink,
                      shape: widget.shape,
                      ring: _focused ? context.cave.ring : null,
                    ),
                    child: child,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Matrix4 _tilted(Size s, double v) {
    if (s.isEmpty) return Matrix4.identity();
    final dx = (_at.value.dx / s.width - .5).clamp(-.5, .5) * 2;
    final dy = (_at.value.dy / s.height - .5).clamp(-.5, .5) * 2;
    final scale = 1 - .02 * v;
    return Matrix4.identity()
      ..setEntry(3, 2, .0012)
      ..rotateX(-dy * widget.tilt * v)
      ..rotateY(dx * widget.tilt * v)
      ..scaleByDouble(scale, scale, 1, 1);
  }
}

class _TouchPainter extends CustomPainter {
  _TouchPainter({
    required this.at,
    required this.press,
    required this.drop,
    required this.ink,
    required this.shape,
    this.ring,
  });
  final Offset at;
  final double press, drop;
  final Color ink;
  final ShapeBorder shape;
  final Color? ring;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = shape.getOuterPath(rect, textDirection: TextDirection.rtl);
    if (ring != null) {
      canvas.drawPath(
        path,
        Paint()
          ..color = ring!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
    if (press == 0 && (drop == 0 || drop == 1)) return;
    canvas
      ..save()
      ..clipPath(path);
    final reach = math.max(size.width, size.height);
    if (press > 0) {
      final r = reach * .7;
      canvas.drawCircle(
        at,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              ink.withValues(alpha: .13 * press),
              ink.withValues(alpha: .03 * press),
            ],
          ).createShader(Rect.fromCircle(center: at, radius: r)),
      );
    }
    if (drop > 0 && drop < 1) {
      final v = CaveMotion.curve.transform(drop);
      canvas.drawCircle(
        at,
        8 + reach * v,
        Paint()..color = ink.withValues(alpha: .1 * (1 - drop)),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TouchPainter o) =>
      o.press != press || o.drop != drop || o.at != at || o.ring != ring;
}
