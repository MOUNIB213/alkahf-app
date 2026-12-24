import 'package:material_ui/material_ui.dart';

/// منحنى واحد ومدد قصيرة لكل التطبيق.
abstract final class CaveMotion {
  static const curve = Cubic(.23, 1, .32, 1);
  static const press = Duration(milliseconds: 180);
  static const move = Duration(milliseconds: 260);
  static const sheet = Duration(milliseconds: 380);
  static const intro = Duration(milliseconds: 2600);

  /// إيقاف الحركة من داخل التطبيق، إضافةً إلى إعداد النظام.
  static final reduce = ValueNotifier<bool>(false);

  static bool off(BuildContext context) =>
      reduce.value || MediaQuery.disableAnimationsOf(context);

  /// جزء من خط زمني واحد: يبدأ عند [from] وينتهي عند [to] بالمنحنى الموحد.
  static double part(double t, double from, double to) =>
      curve.transform(((t - from) / (to - from)).clamp(0.0, 1.0));
}

/// عنوان يصعد كلمة كلمة، مرة واحدة. يقرؤه قارئ الشاشة جملة واحدة.
class RisingText extends StatefulWidget {
  const RisingText(this.text, {super.key, required this.style, this.align});
  final String text;
  final TextStyle style;
  final TextAlign? align;

  @override
  State<RisingText> createState() => _RisingTextState();
}

class _RisingTextState extends State<RisingText>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );

  List<String> get _words => widget.text.split(' ');

  @override
  void didUpdateWidget(RisingText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text && !CaveMotion.off(context)) {
      _c.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (CaveMotion.off(context)) {
      _c.value = 1;
    } else if (_c.value == 0) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: widget.text,
    excludeSemantics: true,
    child: AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Wrap(
        spacing: widget.style.fontSize! * .26,
        alignment: widget.align == TextAlign.center
            ? WrapAlignment.center
            : WrapAlignment.start,
        children: [
          for (final (i, w) in _words.indexed) _word(w, i / _words.length * .5),
        ],
      ),
    ),
  );

  Widget _word(String w, double from) {
    final v = CaveMotion.part(_c.value, from, from + .5);
    return Opacity(
      opacity: v,
      child: Transform.translate(
        offset: Offset(0, (1 - v) * widget.style.fontSize! * .55),
        child: Text(w, style: widget.style),
      ),
    );
  }
}

/// نص متوازن الأسطر: لا كلمة يتيمة في السطر الأخير.
class BalancedText extends StatelessWidget {
  const BalancedText(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final p = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: box.maxWidth);
      final height = p.height;
      var lo = box.maxWidth / 2, hi = box.maxWidth;
      while (hi - lo > 2) {
        final mid = (lo + hi) / 2;
        p.layout(maxWidth: mid);
        p.height > height ? lo = mid : hi = mid;
      }
      p.dispose();
      return Center(
        heightFactor: 1,
        child: SizedBox(
          width: hi.ceilToDouble(),
          child: Text(text, textAlign: TextAlign.center, style: style),
        ),
      );
    },
  );
}

/// عدّاد يدور فيه الرقم المتغيّر وحده.
class RollingNumber extends StatelessWidget {
  const RollingNumber(this.value, {super.key, required this.style});
  final int value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final digits = '$value'.split('');
    final off = CaveMotion.off(context);
    return Semantics(
      label: '$value',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        textDirection: TextDirection.ltr,
        children: [
          for (final (i, d) in digits.indexed)
            ClipRect(
              // المفتاح من اليمين: تبقى الآحاد آحادًا حين يزيد عدد الأرقام.
              key: ValueKey(digits.length - i),
              child: AnimatedSwitcher(
                duration: off ? Duration.zero : CaveMotion.move,
                switchInCurve: CaveMotion.curve,
                switchOutCurve: CaveMotion.curve,
                transitionBuilder: (child, a) => SlideTransition(
                  position: Tween(
                    begin: Offset(0, child.key == ValueKey(d) ? .7 : -.7),
                    end: Offset.zero,
                  ).animate(a),
                  child: FadeTransition(opacity: a, child: child),
                ),
                child: Text(d, key: ValueKey(d), style: style),
              ),
            ),
        ],
      ),
    );
  }
}
