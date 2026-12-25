import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design/components.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../core/media.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/format.dart';
import '../../../data/backend.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import '../data/call_session.dart';

/// مكالمة أبدؤها، أو واردة أحملها في [incoming].
class CallRequest {
  const CallRequest({
    required this.otherId,
    required this.name,
    required this.video,
    this.incoming,
  });
  final String otherId, name;
  final bool video;
  final CallDoc? incoming;
}

void startCall(
  BuildContext context,
  WidgetRef ref,
  String userId, {
  required bool video,
}) {
  if (CallScreen.isOpen) return;
  context.push(
    Routes.call,
    extra: CallRequest(
      otherId: userId,
      name: ref.read(memberProvider(userId))?.name ?? '',
      video: video,
    ),
  );
}

enum CallPhase {
  starting,
  ringing,
  incoming,
  connecting,
  connected,
  restoring,
  over,
}

/// المكالمة صدى: يخرج من قوس صديقك وهو يرنّ، ويسكن حين يردّ.
class CallScreen extends ConsumerStatefulWidget {
  const CallScreen({super.key, required this.request});
  final CallRequest request;

  static int _open = 0;

  /// شاشة مكالمة مفتوحة: الواردة الجديدة تُرفض بدل أن تغطيها.
  static bool get isOpen => _open > 0;

  @override
  ConsumerState<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends ConsumerState<CallScreen> {
  static const _ringTimeout = Duration(seconds: 45);

  late final CaveBackend _backend = ref.read(backendProvider);
  late final _session = CallSession(_backend)..onConnection = _onConnection;
  late CallPhase _phase = _incoming == null
      ? CallPhase.starting
      : CallPhase.incoming;
  late String? _callId = _incoming?.id;
  late bool _camera = widget.request.video, _speaker = widget.request.video;
  bool _muted = false, _accepted = false, _ended = false;
  bool _wasConnected = false;
  String _reason = '';
  int _seconds = 0;
  Timer? _ring, _clock, _drop;
  StreamSubscription<CallDoc?>? _status;

  CallDoc? get _incoming => widget.request.incoming;

  @override
  void initState() {
    super.initState();
    CallScreen._open++;
    if (_incoming == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _call());
    } else {
      // منذ الرنين: إن أغلق المتصل قبل الرد تُغلق هذه الشاشة أيضًا.
      _watchStatus();
    }
    _ring = Timer(_ringTimeout, () {
      if (!mounted || _accepted || _ended) return;
      _incoming == null
          ? _close(CaveStrings.of(context).callMissed, status: 'missed')
          : Navigator.pop(context);
    });
  }

  @override
  void dispose() {
    // زر الرجوع ينهي المكالمة بدل أن تبقى مفتوحة عند الطرف الآخر.
    if (!_ended && (_incoming == null || _accepted)) _finish('ended');
    _ring?.cancel();
    _clock?.cancel();
    _drop?.cancel();
    _status?.cancel();
    _session.dispose();
    CallScreen._open--;
    super.dispose();
  }

  void _onConnection(RTCPeerConnectionState state) {
    if (!mounted || _ended) return;
    final s = CaveStrings.of(context);
    switch (state) {
      case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
        _drop?.cancel();
        _drop = null;
        _wasConnected = true;
        unawaited(_session.setSpeaker(_speaker).catchError((Object _) {}));
        _clock ??= Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() => _seconds++);
        });
        setState(() => _phase = CallPhase.connected);
      case RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
        // انقطاع مؤقت: قد يستعيد WebRTC المسار وحده.
        setState(() => _phase = CallPhase.restoring);
        _drop ??= Timer(const Duration(seconds: 20), () {
          if (mounted) _close(s.callDropped);
        });
      case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
        _close(_wasConnected ? s.callDropped : s.callNoPath);
      default:
        break;
    }
  }

  Future<void> _call() async {
    try {
      _callId = await _session.call(
        widget.request.otherId,
        video: widget.request.video,
      );
      if (!mounted) return;
      _watchStatus();
      setState(() => _phase = CallPhase.ringing);
    } catch (e) {
      _failed(e);
    }
  }

  Future<void> _accept() async {
    if (_accepted) return;
    _accepted = true;
    setState(() => _phase = CallPhase.connecting);
    try {
      await _session.answer(_incoming!);
      if (mounted) setState(() {});
    } catch (e) {
      _failed(e);
    }
  }

  void _failed(Object e) {
    if (!mounted || _ended) return;
    showCaveError(context, e);
    _hangUp();
  }

  void _watchStatus() {
    _status = _backend.callStream(_callId!).listen((doc) {
      if (!mounted || doc == null || _ended) return;
      final s = CaveStrings.of(context);
      if (doc.status == 'accepted' && !_accepted) {
        _accepted = true;
        setState(() => _phase = CallPhase.connecting);
      }
      final reason = switch (doc.status) {
        'rejected' => s.callRejected,
        'ended' => s.callEnded,
        'missed' => s.callMissed,
        _ => null,
      };
      if (reason != null) _close(reason, status: null);
    }, onError: (Object _) {});
  }

  /// يعرض سبب الانتهاء لحظة ثم يغلق.
  void _close(String reason, {String? status = 'ended'}) {
    if (_ended) return;
    _ended = true;
    if (status != null) _finish(status);
    _clock?.cancel();
    setState(() {
      _phase = CallPhase.over;
      _reason = reason;
    });
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) Navigator.pop(context);
    });
  }

  void _hangUp({String status = 'ended'}) {
    if (_ended) return;
    _ended = true;
    _finish(status);
    if (mounted) Navigator.pop(context);
  }

  void _finish(String status) {
    final id = _callId;
    if (id == null) return;
    // الطرف الآخر قد يكون أنهاها قبلنا؛ القواعد ترفض التعديل عندها ولا ضرر.
    _backend
        .updateCall(id, {'status': status, 'endedAt': nowMs()})
        .catchError((Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final s = CaveStrings.of(context);
    final other = ref.watch(memberProvider(widget.request.otherId));
    final name = other?.name ?? widget.request.name;
    final live = _phase == CallPhase.connected || _phase == CallPhase.restoring;
    return CallStage(
      name: name,
      avatar: b64Image(other?.avatarB64),
      phase: _phase,
      status: switch (_phase) {
        CallPhase.starting => s.callStarting,
        CallPhase.ringing => s.callRinging(name),
        CallPhase.incoming =>
          widget.request.video ? s.callIncomingVideo : s.callIncomingVoice,
        CallPhase.connecting => s.callConnecting,
        CallPhase.connected =>
          '${s.callConnected}  ${durationOf(_seconds * 1000)}',
        CallPhase.restoring => s.callRestoring,
        CallPhase.over => _reason,
      },
      remote: live && widget.request.video
          ? RTCVideoView(
              _session.remoteRenderer,
              objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
            )
          : null,
      local: widget.request.video && _camera && _session.localStream != null
          ? RTCVideoView(
              _session.localRenderer,
              mirror: true,
              objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
            )
          : null,
      muted: _muted,
      speaker: _speaker,
      camera: _camera,
      video: widget.request.video,
      onMute: () {
        setState(() => _muted = !_muted);
        _session.toggleMute(_muted);
      },
      onSpeaker: () {
        setState(() => _speaker = !_speaker);
        attempt(context, () => _session.setSpeaker(_speaker));
      },
      onCamera: () {
        setState(() => _camera = !_camera);
        _session.toggleCamera(_camera);
      },
      onFlip: () => attempt(context, _session.switchCamera),
      onEnd: _hangUp,
      onAccept: _accept,
      onReject: () => _hangUp(status: 'rejected'),
    );
  }
}

/// شكل المكالمة وحده، بلا اتصال: تعرضه الشاشة والمعاينات.
class CallStage extends StatefulWidget {
  const CallStage({
    super.key,
    required this.name,
    required this.phase,
    required this.status,
    this.avatar,
    this.remote,
    this.local,
    this.muted = false,
    this.speaker = false,
    this.camera = false,
    this.video = false,
    this.onMute,
    this.onSpeaker,
    this.onCamera,
    this.onFlip,
    this.onEnd,
    this.onAccept,
    this.onReject,
  });
  final String name, status;
  final CallPhase phase;
  final ImageProvider? avatar;
  final Widget? remote, local;
  final bool muted, speaker, camera, video;
  final VoidCallback? onMute, onSpeaker, onCamera, onFlip;
  final VoidCallback? onEnd, onAccept, onReject;

  @override
  State<CallStage> createState() => _CallStageState();
}

class _CallStageState extends State<CallStage>
    with SingleTickerProviderStateMixin {
  late final _echo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  bool get _still =>
      widget.phase == CallPhase.connected || widget.phase == CallPhase.over;

  void _sync() {
    if (_still || CaveMotion.off(context)) {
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
  void didUpdateWidget(CallStage old) {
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
    final waiting =
        widget.phase == CallPhase.ringing ||
        widget.phase == CallPhase.connecting;
    return Scaffold(
      backgroundColor: t.rail,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _top(t)),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: RisingText(
                widget.name,
                align: TextAlign.center,
                style: CaveType.display.copyWith(
                  color: t.railInk,
                  fontSize: 30,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Semantics(
                // العدّاد لا يُقرأ كل ثانية.
                liveRegion: widget.phase != CallPhase.connected,
                child: Text(
                  widget.status,
                  textAlign: TextAlign.center,
                  style: CaveType.body.copyWith(color: t.railMute),
                ),
              ),
            ),
            if (waiting)
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 14, 32, 0),
                child: BalancedText(
                  s.callNetworkNote,
                  style: CaveType.caption.copyWith(color: t.railMute),
                ),
              ),
            const SizedBox(height: 26),
            if (widget.phase == CallPhase.incoming)
              _answer(s)
            else
              _controls(s),
          ],
        ),
      ),
    );
  }

  Widget _top(CaveTokens t) {
    if (widget.remote == null) {
      return RepaintBoundary(
        child: CustomPaint(
          painter: _EchoPainter(
            _echo,
            t.railMute,
            _still ? t.mint : t.amber,
            _still,
          ),
          child: Center(
            child: CaveAvatar(
              name: widget.name,
              image: widget.avatar,
              size: 128,
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(CaveSpace.rSheet),
        child: Stack(
          fit: StackFit.expand,
          children: [
            widget.remote!,
            if (widget.local != null)
              PositionedDirectional(
                top: 12,
                end: 12,
                width: 100,
                height: 142,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(CaveSpace.rControl),
                  child: widget.local,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _answer(CaveStrings s) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
    child: Row(
      children: [
        Expanded(
          child: CaveButton(
            s.callReject,
            icon: LucideIcons.phoneOff,
            tone: CaveTone.stop,
            onTap: widget.onReject,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: CaveButton(
            s.callAccept,
            icon: widget.video ? LucideIcons.video : LucideIcons.phone,
            tone: CaveTone.go,
            onTap: widget.onAccept,
          ),
        ),
      ],
    ),
  );

  Widget _controls(CaveStrings s) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 10,
          children: [
            _control(
              widget.muted ? LucideIcons.micOff : LucideIcons.mic,
              widget.muted ? s.callUnmute : s.callMute,
              widget.muted,
              widget.onMute,
            ),
            _control(
              LucideIcons.volume2,
              s.callSpeaker,
              widget.speaker,
              widget.onSpeaker,
            ),
            if (widget.video) ...[
              _control(
                widget.camera ? LucideIcons.video : LucideIcons.videoOff,
                s.callCamera,
                widget.camera,
                widget.onCamera,
              ),
              _control(
                LucideIcons.switchCamera,
                s.callFlip,
                false,
                widget.onFlip,
              ),
            ],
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
            onTap: widget.phase == CallPhase.over ? null : widget.onEnd,
          ),
        ),
      ),
    ],
  );

  Widget _control(IconData icon, String label, bool on, VoidCallback? tap) {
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
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CaveType.caption.copyWith(color: fg),
                ),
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
