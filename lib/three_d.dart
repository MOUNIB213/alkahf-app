import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'motion.dart';
import 'theme.dart';

/// الأيقونات ثلاثية الأبعاد في assets/icons3d.
/// الأصل: Microsoft Fluent Emoji برخصة MIT (انظر assets/icons3d/LICENSE)،
/// وعُدّلت ألوان بعضها لتوافق اللوحة.
enum Ico {
  antenna,
  archive,
  ban,
  bell,
  bookmark,
  camera,
  chart,
  chat,
  check,
  clock,
  close,
  edit,
  explore,
  eye,
  file,
  flag,
  group,
  heart,
  hidden,
  home,
  key,
  laugh,
  like,
  link,
  location,
  lock,
  logout,
  mail,
  megaphone,
  mic,
  mute,
  phone,
  picture,
  pin,
  rocket,
  sad,
  search,
  settings,
  shield,
  sparkles,
  star,
  stories,
  trash,
  user,
  users,
  video,
  warning,
  wave,
  wow;

  String get asset => 'assets/icons3d/$name.webp';
}

class Icon3D extends StatelessWidget {
  const Icon3D(this.ico, {super.key, this.size = 28, this.dim = false});
  final Ico ico;
  final double size;

  /// رمادية هادئة للحالة غير المختارة.
  final bool dim;

  static const _grey = ColorFilter.matrix([
    .30, .50, .10, 0, 28, //
    .30, .50, .10, 0, 32, //
    .30, .50, .10, 0, 40, //
    0, 0, 0, .62, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      ico.asset,
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
    return dim ? ColorFiltered(colorFilter: _grey, child: image) : image;
  }
}

/// أيقونة كبيرة تطفو ثلاث مرات فوق ظلها ثم تستقر.
class FloatingIcon3D extends StatelessWidget {
  const FloatingIcon3D(this.ico, {super.key, this.size = 104, this.cycles = 3});
  final Ico ico;
  final double size;
  final int? cycles;
  @override
  Widget build(BuildContext context) => Loop(
    cycles: cycles,
    duration: const Duration(milliseconds: 2600),
    child: Icon3D(ico, size: size),
    builder: (context, t, child) {
      final lift = sin(t * 2 * pi);
      return SizedBox(
        width: size * 1.3,
        height: size * 1.32,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            Container(
              width: size * (.62 - .08 * lift),
              height: size * .11,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size),
                color: Colors.black.withValues(alpha: .10 - .03 * lift),
              ),
            ),
            Positioned(
              bottom: size * (.15 + .05 * lift),
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, .0014)
                  ..rotateY(.30 * lift),
                child: child,
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// رموز التفاعل المحفوظة في قاعدة البيانات وأيقوناتها.
const caveReactions = {
  '❤️': Ico.heart,
  '😂': Ico.laugh,
  '👍': Ico.like,
  '😮': Ico.wow,
  '😢': Ico.sad,
};

class ReactionIcon extends StatelessWidget {
  const ReactionIcon(this.emoji, {super.key, this.size = 22});
  final String emoji;
  final double size;
  @override
  Widget build(BuildContext context) {
    final ico = caveReactions[emoji];
    return Semantics(
      label: emoji,
      child: ico == null
          ? ExcludeSemantics(
              child: Text(emoji, style: TextStyle(fontSize: size * .8)),
            )
          : Icon3D(ico, size: size),
    );
  }
}

enum Tone { primary, mint, danger, confirm, plain, glass }

(Color top, Color bottom, Color edge, Color ink) _tone(
  BuildContext context,
  Tone tone,
) => switch (tone) {
  Tone.primary => (
    const Color(0xFF3A88F4),
    const Color(0xFF1660D2),
    const Color(0xFF0E479E),
    Colors.white,
  ),
  Tone.mint => (
    const Color(0xFF63E3C9),
    const Color(0xFF2EC4A6),
    const Color(0xFF178570),
    CaveColors.navy,
  ),
  Tone.danger => (
    const Color(0xFFE94F44),
    const Color(0xFFC4221A),
    const Color(0xFF93170F),
    Colors.white,
  ),
  Tone.confirm => (
    const Color(0xFF1F9A70),
    const Color(0xFF0E7350),
    const Color(0xFF07553B),
    Colors.white,
  ),
  Tone.plain =>
    context.isDark
        ? (
            const Color(0xFF364B72),
            const Color(0xFF2A3C5C),
            const Color(0xFF1B2B47),
            Colors.white,
          )
        : (
            Colors.white,
            const Color(0xFFEDF2F9),
            const Color(0xFFC3CFDF),
            CaveColors.navy,
          ),
  Tone.glass => (
    const Color(0x66FFFFFF),
    const Color(0x33FFFFFF),
    const Color(0x40000F2E),
    Colors.white,
  ),
};

/// سطح مجسّم له سُمك: يهبط فعليًا تحت الإصبع مع اهتزازة خفيفة.
class Press3D extends StatefulWidget {
  const Press3D({
    super.key,
    required this.child,
    required this.onPressed,
    this.tone = Tone.primary,
    this.radius = 18,
    this.depth = 5,
    this.semanticLabel,
  });
  final Widget child;
  final VoidCallback? onPressed;
  final Tone tone;
  final double radius, depth;
  final String? semanticLabel;
  @override
  State<Press3D> createState() => _Press3DState();
}

class _Press3DState extends State<Press3D> {
  bool _down = false, _focused = false;
  bool get _enabled => widget.onPressed != null;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  void _tap() {
    if (!_enabled) return;
    HapticFeedback.lightImpact();
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final (top, bottom, edge, ink) = _tone(context, widget.tone);
    final radius = BorderRadius.circular(widget.radius);
    final sink = _down && _enabled ? widget.depth - 1 : 0.0;
    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        enabled: _enabled,
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _tap();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _enabled ? (_) => _set(true) : null,
          onTapUp: _enabled ? (_) => _set(false) : null,
          onTapCancel: _enabled ? () => _set(false) : null,
          onTap: _enabled ? _tap : null,
          child: Opacity(
            opacity: _enabled ? 1 : .5,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 90),
              curve: Curves.easeOut,
              margin: EdgeInsets.only(top: sink),
              padding: EdgeInsets.only(bottom: widget.depth - sink),
              decoration: BoxDecoration(
                color: edge,
                borderRadius: radius,
                border: _focused
                    ? Border.all(color: context.ink, width: 2)
                    : null,
                boxShadow: widget.tone == Tone.glass
                    ? null
                    : [
                        BoxShadow(
                          color: edge.withValues(alpha: .28),
                          blurRadius: _down ? 4 : 12,
                          offset: Offset(0, _down ? 2 : 6),
                        ),
                      ],
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [top, bottom],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(
                      alpha: widget.tone == Tone.plain && context.isDark
                          ? .08
                          : .38,
                    ),
                  ),
                ),
                child: DefaultTextStyle.merge(
                  style: TextStyle(color: ink, fontWeight: FontWeight.w800),
                  child: IconTheme.merge(
                    data: IconThemeData(color: ink),
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// زر نصي ثلاثي الأبعاد.
class Button3D extends StatelessWidget {
  const Button3D(
    this.label, {
    super.key,
    required this.onPressed,
    this.ico,
    this.icon,
    this.tone = Tone.primary,
    this.small = false,
    this.busy = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final Ico? ico;
  final IconData? icon;
  final Tone tone;
  final bool small, busy;
  @override
  Widget build(BuildContext context) => Press3D(
    onPressed: busy ? null : onPressed,
    tone: tone,
    radius: small ? 15 : 19,
    depth: small ? 4 : 5,
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: small ? 42 : 52),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: small ? 15 : 18, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (busy)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 10),
                child: SizedBox.square(
                  dimension: 18,
                  // لون نص الزر نفسه: أبيض على الأزرق، وكحلي على الأبيض.
                  child: Builder(
                    builder: (context) => CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: DefaultTextStyle.of(context).style.color,
                    ),
                  ),
                ),
              )
            else if (ico != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: Icon3D(ico!, size: small ? 21 : 26),
              )
            else if (icon != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: Icon(icon, size: small ? 18 : 21),
              ),
            Flexible(
              child: Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: small ? 14.5 : 17, height: 1.3),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// زر دائري ثلاثي الأبعاد؛ [caption] اسم ظاهر تحته.
class Round3D extends StatelessWidget {
  const Round3D({
    super.key,
    required this.tooltip,
    required this.onPressed,
    this.ico,
    this.icon,
    this.tone = Tone.plain,
    this.size = 46,
    this.caption,
    this.badge = 0,
  });
  final String tooltip;
  final VoidCallback? onPressed;
  final Ico? ico;
  final IconData? icon;
  final Tone tone;
  final double size;
  final String? caption;
  final int badge;
  @override
  Widget build(BuildContext context) {
    final button = Tooltip(
      message: tooltip,
      child: Badge(
        isLabelVisible: badge > 0,
        label: Text('$badge', textScaler: TextScaler.noScaling),
        backgroundColor: CaveColors.danger,
        textColor: Colors.white,
        child: Press3D(
          onPressed: onPressed,
          tone: tone,
          radius: size,
          depth: size > 56 ? 6 : 4,
          child: SizedBox.square(
            dimension: size,
            child: Center(
              child: ico != null
                  ? Icon3D(ico!, size: size * .58)
                  : Icon(icon, size: size * .44),
            ),
          ),
        ),
      ),
    );
    if (caption == null) return button;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        button,
        const SizedBox(height: 8),
        ExcludeSemantics(
          child: Text(
            caption!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// أيقونة تطير وتتلاشى مع نثار: إعجاب بلمستين أو تفاعل على قصة.
/// غيّر [trigger] لإطلاقها.
class ReactionBurst extends StatefulWidget {
  const ReactionBurst({super.key, required this.trigger, this.ico = Ico.heart});
  final int trigger;
  final Ico ico;
  @override
  State<ReactionBurst> createState() => _ReactionBurstState();
}

class _ReactionBurstState extends State<ReactionBurst>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );

  @override
  void didUpdateWidget(ReactionBurst old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger && !motionOff(context)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        if (t == 0 || t == 1) return const SizedBox.shrink();
        final pop = Curves.elasticOut.transform((t / .6).clamp(0, 1));
        final fade = 1 - ((t - .65) / .35).clamp(0.0, 1.0);
        final spread = Curves.easeOutCubic.transform(t);
        return Opacity(
          opacity: fade,
          child: Stack(
            alignment: Alignment.center,
            children: [
              for (var i = 0; i < 8; i++)
                Transform.translate(
                  offset: Offset.fromDirection(
                    i * pi / 4 + .3,
                    40 + 80 * spread,
                  ),
                  child: Icon3D(widget.ico, size: 22 * (1 - .5 * t)),
                ),
              Transform.translate(
                offset: Offset(0, -30 * t),
                child: Transform.scale(
                  scale: pop,
                  child: Icon3D(widget.ico, size: 116),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
