import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'call_service.dart';
import 'models.dart';
import 'ui.dart';

void startCall(
  BuildContext context,
  CaveBackend backend,
  CaveUser other, {
  required bool video,
}) => go<void>(
  context,
  CallScreen(backend: backend, other: other, video: video, outgoing: true),
  up: true,
);

/// زرّا المكالمة: أيقونتان في رأس المحادثة ([compact])، أو زران باسميهما.
class CallActionBar extends StatelessWidget {
  const CallActionBar({
    super.key,
    required this.backend,
    required this.other,
    this.compact = false,
  });
  final CaveBackend backend;
  final CaveUser other;
  final bool compact;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: compact ? 8 : 18,
    children: [
      for (final (video, ico, label) in const [
        (false, Ico.phone, 'مكالمة صوتية'),
        (true, Ico.video, 'مكالمة فيديو'),
      ])
        Round3D(
          tooltip: label,
          ico: ico,
          size: compact ? 40 : 58,
          caption: compact ? null : (video ? 'فيديو' : 'صوتية'),
          onPressed: () => startCall(context, backend, other, video: video),
        ),
    ],
  );
}

class CallScreen extends StatefulWidget {
  const CallScreen({
    super.key,
    required this.backend,
    required this.other,
    required this.video,
    required this.outgoing,
    this.incomingCall,
  });
  final CaveBackend backend;
  final CaveUser other;
  final bool video;
  final bool outgoing;
  final CallDoc? incomingCall;

  static int _open = 0;
  static bool get isOpen => _open > 0;
  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  late final CallSession _session;
  String? _callId;
  String _status = 'جارٍ الاتصال…';
  bool _muted = false;
  bool _cameraOn = true;
  bool _ended = false;
  StreamSubscription<CallDoc?>? _callSub;

  /// مدة الرنين قبل اعتبار المكالمة فائتة.
  static const ringTimeout = Duration(seconds: 45);
  bool _accepted = false;
  bool _wasConnected = false;
  Timer? _ringTimer, _clock, _dropTimer;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    CallScreen._open++;
    _session = CallSession(widget.backend)..onConnection = _onConnection;
    _cameraOn = widget.video;
    if (widget.outgoing) {
      _startOutgoing();
    } else {
      _status = widget.video ? 'مكالمة فيديو واردة' : 'مكالمة صوتية واردة';
      _callId = widget.incomingCall?.id;
      // منذ الرنين: إن أغلق المتصل قبل الرد تُغلق هذه الشاشة أيضًا.
      _watchStatus();
    }
    _ringTimer = Timer(ringTimeout, () {
      if (!mounted || _accepted) return;
      widget.outgoing ? _hangUp(status: 'missed') : Navigator.pop(context);
    });
  }

  void _onConnection(RTCPeerConnectionState state) {
    if (!mounted || _ended) return;
    switch (state) {
      case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
        _dropTimer?.cancel();
        _dropTimer = null;
        _wasConnected = true;
        _clock ??= Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() => _seconds++);
        });
        setState(() => _status = 'متصل');
      case RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
        // انقطاع مؤقت: ICE قد يستعيد المسار وحده.
        setState(() => _status = 'انقطع الاتصال، جارٍ الاستعادة…');
        _dropTimer ??= Timer(const Duration(seconds: 20), () {
          if (mounted) _hangUp();
        });
      case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
        showCaveError(
          context,
          _wasConnected
              ? 'انقطع الاتصال'
              : 'تعذّر الاتصال المباشر بين الشبكتين',
        );
        _hangUp();
      default:
        break;
    }
  }

  String get _statusLine => _clock == null || _status != 'متصل'
      ? _status
      : '${(_seconds ~/ 60).toString().padLeft(2, '0')}:'
            '${(_seconds % 60).toString().padLeft(2, '0')}';

  Future<void> _startOutgoing() async {
    try {
      _callId = await _session.call(widget.other.id, video: widget.video);
      if (!mounted) return;
      _watchStatus();
      setState(() => _status = 'يرن عند ${widget.other.name}…');
    } catch (e) {
      if (mounted) {
        showCaveError(context, e);
        Navigator.pop(context);
      }
    }
  }

  void _watchStatus() {
    final id = _callId;
    if (id == null) return;
    _callSub = widget.backend.callStream(id).listen((doc) {
      if (!mounted || doc == null || _ended) return;
      if (doc.status == 'accepted' && !_accepted) {
        _accepted = true;
        setState(() => _status = 'جارٍ الاتصال…');
      }
      final done = switch (doc.status) {
        'rejected' => 'رُفضت المكالمة',
        'ended' => 'انتهت المكالمة',
        'missed' => 'لم يُرد على المكالمة',
        _ => null,
      };
      if (done == null) return;
      _ended = true;
      setState(() => _status = done);
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) Navigator.pop(context);
      });
    }, onError: (Object _) {});
  }

  Future<void> _accept() async {
    final call = widget.incomingCall;
    if (call == null || _accepted) return;
    _accepted = true;
    setState(() => _status = 'جارٍ الاتصال…');
    try {
      await _session.answer(call);
    } catch (e) {
      if (!mounted || _ended) return;
      showCaveError(context, e);
      await _hangUp();
    }
  }

  Future<void> _hangUp({String status = 'ended'}) async {
    if (_ended) return;
    _ended = true;
    _finishCall(status);
    if (mounted) Navigator.pop(context);
  }

  void _finishCall(String status) {
    final id = _callId;
    if (id == null) return;
    // الطرف الآخر قد يكون أنهاها قبلنا؛ القواعد ترفض التعديل عندها ولا ضرر.
    widget.backend
        .updateCall(id, {'status': status, 'endedAt': nowMs()})
        .catchError((Object _) {});
  }

  @override
  void dispose() {
    // زر الرجوع ينهي المكالمة بدل أن تبقى مفتوحة عند الطرف الآخر.
    if (!_ended && (widget.outgoing || _accepted)) _finishCall('ended');
    _ringTimer?.cancel();
    _clock?.cancel();
    _dropTimer?.cancel();
    _callSub?.cancel();
    _session.dispose();
    CallScreen._open--;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ringingIncoming = !widget.outgoing && !_accepted && !_ended;
    final waiting = _clock == null && !_ended;
    return Scaffold(
      body: LiquidBackground(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (widget.video)
              RTCVideoView(
                _session.remoteRenderer,
                objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
              ),
            if (widget.video)
              PositionedDirectional(
                top: 56,
                end: 16,
                width: 108,
                height: 152,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: RTCVideoView(_session.localRenderer, mirror: true),
                ),
              ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _who(ringingIncoming, waiting),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 24, 12, 34),
                          child: ringingIncoming ? _answer() : _controls(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _who(bool ringingIncoming, bool waiting) => Column(
    children: [
      const SizedBox(height: 44),
      if (!widget.video || ringingIncoming)
        Ripples(
          active: waiting,
          child: CaveAvatar(
            name: widget.other.name,
            avatarB64: widget.other.avatarB64,
            radius: 62,
          ),
        ),
      Text(
        widget.other.name,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 31,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 4),
      Semantics(
        liveRegion: _clock == null,
        child: Text(
          _statusLine,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 17),
        ),
      ),
    ],
  );

  Widget _answer() => Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [
      _CallButton(
        icon: LucideIcons.phoneOff,
        tone: Tone.danger,
        label: 'رفض',
        size: 76,
        onTap: () => _hangUp(status: 'rejected'),
      ),
      Loop(
        duration: const Duration(milliseconds: 1100),
        builder: (_, t, child) => Transform.rotate(
          angle: t < .5 ? .16 * sin(t * 8 * pi) : 0,
          child: child,
        ),
        child: _CallButton(
          icon: widget.video ? LucideIcons.video : LucideIcons.phone,
          tone: Tone.confirm,
          label: 'قبول',
          size: 76,
          onTap: _accept,
        ),
      ),
    ],
  );

  Widget _controls() => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.end,
    spacing: 16,
    runSpacing: 18,
    children: [
      _CallButton(
        icon: _muted ? LucideIcons.micOff : LucideIcons.mic,
        tone: _muted ? Tone.plain : Tone.glass,
        label: _muted ? 'إلغاء الكتم' : 'كتم',
        onTap: () {
          setState(() => _muted = !_muted);
          _session.toggleMute(_muted);
        },
      ),
      _CallButton(
        icon: LucideIcons.volume2,
        label: 'مكبر',
        onTap: () => _session.toggleSpeaker(),
      ),
      _CallButton(
        icon: LucideIcons.phoneOff,
        tone: Tone.danger,
        label: 'إنهاء',
        size: 74,
        onTap: () => _hangUp(),
      ),
      if (widget.video) ...[
        _CallButton(
          icon: _cameraOn ? LucideIcons.video : LucideIcons.videoOff,
          tone: _cameraOn ? Tone.glass : Tone.plain,
          label: 'الكاميرا',
          onTap: () {
            setState(() => _cameraOn = !_cameraOn);
            _session.toggleCamera(_cameraOn);
          },
        ),
        _CallButton(
          icon: LucideIcons.switchCamera,
          label: 'قلب',
          onTap: () => _session.switchCamera(),
        ),
        _CallButton(
          icon: LucideIcons.monitorUp,
          label: 'شاشة',
          onTap: () async {
            final ok = await _session.shareScreen();
            if (!ok && mounted) {
              showCaveError(context, 'تعذّرت مشاركة الشاشة');
            }
          },
        ),
      ],
    ],
  );
}

class _CallButton extends StatelessWidget {
  const _CallButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.tone = Tone.glass,
    this.size = 58,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Tone tone;
  final double size;
  @override
  Widget build(BuildContext context) => DefaultTextStyle.merge(
    style: const TextStyle(color: Colors.white),
    child: Round3D(
      tooltip: label,
      caption: label,
      icon: icon,
      tone: tone,
      size: size,
      onPressed: onTap,
    ),
  );
}
