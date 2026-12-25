import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'arch.dart';
import 'motion.dart';
import 'pressable.dart';
import 'tokens.dart';

/// «الكهف» بالكوفي، وتحته خط يرسم نفسه مرة واحدة ثم يسكن.
class CaveWordmark extends StatelessWidget {
  const CaveWordmark(this.name, {super.key, this.size = 34, this.progress});
  final String name;
  final double size;

  /// تقدّم الخط من خط زمني خارجي (المقدمة)؛ وإلا يرسم نفسه.
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    Widget line(double v) => CustomPaint(
      size: Size(size * 2.1, size * .2),
      painter: _UnderlinePainter(v, t.mint),
    );
    return Semantics(
      header: true,
      label: name,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            name,
            style: CaveType.display.copyWith(
              fontSize: size,
              height: 1.2,
              color: t.ink,
            ),
          ),
          if (progress != null)
            line(progress!)
          else
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: CaveMotion.off(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 700),
              curve: CaveMotion.curve,
              builder: (_, v, _) => line(v),
            ),
        ],
      ),
    );
  }
}

class _UnderlinePainter extends CustomPainter {
  const _UnderlinePainter(this.v, this.color);
  final double v;
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    if (v == 0) return;
    // من اليمين إلى اليسار مع اتجاه القراءة، وبانحناءة القوس.
    final path = Path()
      ..moveTo(s.width, s.height * .75)
      ..quadraticBezierTo(s.width / 2, s.height * .05, 0, s.height * .75);
    final m = path.computeMetrics().first;
    canvas.drawPath(
      m.extractPath(0, m.length * v),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = s.height * .38,
    );
  }

  @override
  bool shouldRepaint(_UnderlinePainter o) => o.v != v || o.color != color;
}

/// شخص: يظهر واقفًا في قوسه. بلا صورة يظهر أول حرف من اسمه.
class CaveAvatar extends StatelessWidget {
  const CaveAvatar({
    super.key,
    required this.name,
    this.image,
    this.size = 44,
    this.online = false,
    this.rim,
  });
  final String name;
  final ImageProvider? image;
  final double size;
  final bool online;

  /// إطار حول القوس، للقصص وصفحة المكالمة.
  final Color? rim;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final pairs = [
      (t.tint, t.onTint),
      (t.sunken, t.inkSoft),
      (t.primary, t.onPrimary),
      (t.steel, t.surface),
    ];
    final (bg, fg) = pairs[name.runes.fold(0, (a, b) => a + b) % pairs.length];
    final h = size * 1.12;
    final initial = name.trim().isEmpty ? '؟' : name.trim().characters.first;
    return SizedBox(
      width: size,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: bg,
                image: image == null
                    ? null
                    : DecorationImage(image: image!, fit: BoxFit.cover),
                shape: ArchBorder(
                  foot: size * .2,
                  side: rim == null
                      ? BorderSide.none
                      : BorderSide(color: rim!, width: size * .05),
                ),
              ),
              child: image != null
                  ? null
                  : Center(
                      child: Padding(
                        padding: EdgeInsets.only(top: size * .06),
                        child: Text(
                          initial,
                          style: CaveType.title.copyWith(
                            fontSize: size * .44,
                            height: 1.2,
                            color: fg,
                          ),
                          textScaler: TextScaler.noScaling,
                        ),
                      ),
                    ),
            ),
          ),
          if (online)
            PositionedDirectional(
              end: -size * .04,
              bottom: -size * .02,
              child: Container(
                width: size * .3,
                height: size * .3,
                decoration: BoxDecoration(
                  color: t.mint,
                  shape: BoxShape.circle,
                  border: Border.all(color: t.surface, width: size * .055),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// [go] للإرسال والتأكيد فقط، و[stop] للحذف والرفض فقط.
enum CaveTone { primary, go, stop, quiet, stopQuiet }

class CaveButton extends StatelessWidget {
  const CaveButton(
    this.text, {
    super.key,
    required this.onTap,
    this.icon,
    this.tone = CaveTone.primary,
    this.busy = false,
    this.dense = false,
    this.leading,
  });
  final String text;
  final IconData? icon;
  final Widget? leading;
  final VoidCallback? onTap;
  final CaveTone tone;
  final bool busy, dense;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final (bg, fg, edge) = switch (tone) {
      CaveTone.primary => (t.primary, t.onPrimary, null),
      CaveTone.go => (t.go, t.onGo, null),
      CaveTone.stop => (t.stop, t.onStop, null),
      CaveTone.quiet => (t.surface, t.ink, t.lineStrong),
      CaveTone.stopQuiet => (t.surface, t.stopInk, t.lineStrong),
    };
    final enabled = onTap != null && !busy;
    final radius = BorderRadius.circular(
      dense ? CaveSpace.rSmall + 2 : CaveSpace.rControl,
    );
    return CavePressable(
      onTap: enabled ? onTap : null,
      ink: fg,
      shape: RoundedRectangleBorder(borderRadius: radius),
      child: Opacity(
        opacity: onTap == null ? .5 : 1,
        child: Container(
          constraints: BoxConstraints(minHeight: dense ? 48 : 54),
          padding: EdgeInsets.symmetric(horizontal: dense ? 12 : 18),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: radius,
            border: edge == null ? null : Border.all(color: edge, width: 1.2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (busy)
                SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: fg),
                )
              else if (leading != null)
                leading!
              else if (icon != null)
                Icon(icon, size: 20, color: fg),
              if (busy || leading != null || icon != null)
                const SizedBox(width: 9),
              Flexible(
                // اسم الفعل يصغر قليلًا ولا يُقطع أبدًا.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text,
                    maxLines: 1,
                    style: CaveType.title.copyWith(
                      fontSize: dense ? 15 : 16,
                      height: 1.3,
                      color: fg,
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

/// زر أيقونة واسمها تحتها. لا أيقونة بلا اسم في هذا التطبيق.
class LabeledIcon extends StatelessWidget {
  const LabeledIcon({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge = 0,
    this.color,
    this.width = 56,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final int badge;
  final Color? color;
  final double width;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final c = color ?? t.ink;
    return CavePressable(
      onTap: onTap,
      ink: c,
      label: badge > 0 ? '$label، $badge' : label,
      child: SizedBox(
        width: width,
        height: 52,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Badge(
              isLabelVisible: badge > 0,
              backgroundColor: t.stop,
              textColor: t.onStop,
              label: Text(
                badge > 99 ? '99+' : '$badge',
                // لا تكبر مع خط النظام وإلا غطت الأيقونة؛ القارئ ينطق العدد.
                textScaler: TextScaler.noScaling,
              ),
              child: Icon(icon, size: 22, color: c),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              style: CaveType.micro.copyWith(color: c),
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: 1.2),
            ),
          ],
        ),
      ),
    );
  }
}

/// فعل رئيسي كبير باسمه: رسالة، مكالمة صوتية، مكالمة فيديو.
class BigAction extends StatelessWidget {
  const BigAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final fg = primary ? t.onPrimary : t.ink;
    return CavePressable(
      onTap: onTap,
      ink: fg,
      child: Container(
        constraints: const BoxConstraints(minHeight: 82),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        decoration: BoxDecoration(
          color: primary ? t.primary : t.canvas,
          borderRadius: BorderRadius.circular(CaveSpace.rControl),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 25, color: fg),
            const SizedBox(height: 7),
            Text(
              label,
              textAlign: TextAlign.center,
              style: CaveType.label.copyWith(color: fg, height: 1.3),
            ),
          ],
        ),
      ),
    );
  }
}

/// لا شيء هنا، أو تعذّر الجلب: سبب واضح وخطوة تالية.
class CaveNotice extends StatelessWidget {
  const CaveNotice({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.actionIcon,
    this.onAction,
    this.error = false,
  });
  final IconData icon;
  final String title, body;
  final String? action;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 76,
            height: 86,
            decoration: ShapeDecoration(
              color: error
                  ? t.stopTint
                  : t.isDark
                  ? t.surface
                  : t.sunken,
              shape: const ArchBorder(foot: 14),
            ),
            child: Icon(icon, size: 30, color: error ? t.stopInk : t.inkSoft),
          ),
          const SizedBox(height: 18),
          RisingText(
            title,
            align: TextAlign.center,
            style: CaveType.heading.copyWith(color: t.ink, fontSize: 21),
          ),
          const SizedBox(height: 6),
          BalancedText(
            body,
            style: CaveType.body.copyWith(color: t.inkSoft, fontSize: 15),
          ),
          if (action != null) ...[
            const SizedBox(height: 18),
            IntrinsicWidth(
              child: CaveButton(
                action!,
                icon: actionIcon,
                tone: error ? CaveTone.quiet : CaveTone.primary,
                onTap: onAction,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// هيكل تحميل: يُبنى من [Bone] بشكل المحتوى نفسه، ويتنفس ضوؤه.
class CaveSkeleton extends StatefulWidget {
  const CaveSkeleton({super.key, required this.child, required this.label});
  final Widget child;
  final String label;

  @override
  State<CaveSkeleton> createState() => _CaveSkeletonState();
}

class _CaveSkeletonState extends State<CaveSkeleton>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (CaveMotion.off(context)) {
      _c.value = 1;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    liveRegion: true,
    excludeSemantics: true,
    child: FadeTransition(
      opacity: Tween(begin: .5, end: 1.0).animate(_c),
      child: widget.child,
    ),
  );
}

class Bone extends StatelessWidget {
  const Bone({super.key, this.width, this.height = 12, this.arch = false});
  final double? width;
  final double height;
  final bool arch;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: ShapeDecoration(
      color: context.cave.sunken,
      shape: arch
          ? ArchBorder(foot: height * .18)
          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
  );
}

/// رأس الشاشات الداخلية: رجوع، عنوان بالكوفي، ثم أفعال بأسمائها.
class CaveTopBar extends StatelessWidget implements PreferredSizeWidget {
  const CaveTopBar({
    super.key,
    required this.title,
    required this.backLabel,
    this.actions = const [],
    this.onBack,
  });
  final Widget title;
  final String backLabel;
  final List<Widget> actions;
  final VoidCallback? onBack;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: t.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Container(
        decoration: BoxDecoration(
          color: t.surface,
          border: Border(bottom: BorderSide(color: t.line)),
        ),
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                const SizedBox(width: 4),
                if (onBack != null)
                  CavePressable(
                    onTap: onBack,
                    label: backLabel,
                    child: SizedBox.square(
                      dimension: 48,
                      // السهم يشير يمينًا: الرجوع في العربية نحو البداية.
                      child: Icon(LucideIcons.arrowRight, color: t.ink),
                    ),
                  )
                else
                  const SizedBox(width: 12),
                Expanded(child: title),
                ...actions,
                const SizedBox(width: 6),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
