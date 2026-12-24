import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/gen/strings.dart';

/// المكالمة صدى: يخرج من قوس صديقك وهو يرنّ، ويسكن حين يردّ.
class CallScreen extends StatefulWidget {
  const CallScreen({
    super.key,
    required this.name,
    this.avatar,
    this.connected = false,
    this.duration = '',
    this.video = false,
    this.onEnd,
  });
  final String name, duration;
  final ImageProvider? avatar;
  final bool connected, video;
  final VoidCallback? onEnd;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen>
    with SingleTickerProviderStateMixin {
  late final _echo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  bool _muted = false, _speaker = false;

  void _sync() {
    if (widget.connected || CaveMotion.off(context)) {
      _echo
        ..stop()
        ..value = .55;
    } else if (!_echo.isAnimating) {
      _echo.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(CallScreen old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _echo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    return Scaffold(
      backgroundColor: t.rail,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _EchoPainter(
                    _echo,
                    t.railMute,
                    widget.connected ? t.mint : t.amber,
                    widget.connected,
                  ),
                  child: Center(
                    child: CaveAvatar(
                      name: widget.name,
                      image: widget.avatar,
                      size: 128,
                    ),
                  ),
                ),
              ),
            ),
            RisingText(
              widget.name,
              align: TextAlign.center,
              style: CaveType.display.copyWith(color: t.railInk, fontSize: 30),
            ),
            const SizedBox(height: 2),
            Semantics(
              liveRegion: true,
              child: Text(
                widget.connected
                    ? '${s.callConnected}  ${widget.duration}'
                    : s.callRinging(widget.name),
                style: CaveType.body.copyWith(color: t.railMute),
              ),
            ),
            if (!widget.connected)
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 14, 32, 0),
                child: BalancedText(
                  s.callNetworkNote,
                  style: CaveType.caption.copyWith(color: t.railMute),
                ),
              ),
            const SizedBox(height: 26),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _control(
                    _muted ? LucideIcons.micOff : LucideIcons.mic,
                    s.callMute,
                    _muted,
                    () => setState(() => _muted = !_muted),
                  ),
                  const SizedBox(width: 14),
                  _control(
                    LucideIcons.volume2,
                    s.callSpeaker,
                    _speaker,
                    () => setState(() => _speaker = !_speaker),
                  ),
                  const SizedBox(width: 14),
                  _control(
                    LucideIcons.video,
                    s.callCamera,
                    widget.video,
                    () {},
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: CaveButton(
                  s.callEnd,
                  icon: LucideIcons.phoneOff,
                  tone: CaveTone.stop,
                  onTap: widget.onEnd ?? () {},
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _control(IconData icon, String label, bool on, VoidCallback tap) {
    final t = context.cave;
    final fg = on ? t.rail : t.railInk;
    return Expanded(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 104),
        child: CavePressable(
          onTap: tap,
          selected: on,
          ink: fg,
          child: Container(
            height: 76,
            decoration: BoxDecoration(
              color: on ? t.railInk : t.railInk.withValues(alpha: .11),
              borderRadius: BorderRadius.circular(CaveSpace.rControl),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 25, color: fg),
                const SizedBox(height: 6),
                Text(label, style: CaveType.caption.copyWith(color: fg)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EchoPainter extends CustomPainter {
  _EchoPainter(this.echo, this.far, this.near, this.still)
    : super(repaint: echo);
  final Animation<double> echo;
  final Color far, near;
  final bool still;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    const n = 4;
    for (var i = 0; i < n; i++) {
      final v = (echo.value + i) / n;
      // عند الاتصال يبقى قوس واحد هادئ حول الصديق.
      if (still && i > 0) break;
      final grow = still ? 14.0 : 12 + 120 * v;
      final r = Rect.fromCenter(center: c, width: 128, height: 143);
      final o = Rect.fromLTRB(
        r.left - grow,
        r.top - grow,
        r.right + grow,
        r.bottom,
      );
      final rise = Radius.circular(o.width / 2);
      // قوس مفتوح يقف على أرض الصديق نفسها، فيبدو الصوت خارجًا من الباب.
      canvas.drawPath(
        Path()
          ..moveTo(o.left, o.bottom)
          ..lineTo(o.left, o.top + o.width / 2)
          ..arcToPoint(Offset(o.right, o.top + o.width / 2), radius: rise)
          ..lineTo(o.right, o.bottom),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = still ? 3 : 2.8 - 1.4 * v
          ..color = Color.lerp(
            near,
            far,
            still ? 0 : (v * 1.6).clamp(0, 1),
          )!.withValues(alpha: still ? 1 : (1 - v) * .85),
      );
    }
  }

  @override
  bool shouldRepaint(_EchoPainter o) => o.still != still || o.near != near;
}
