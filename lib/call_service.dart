import 'dart:async';

import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';

import 'backend.dart';
import 'models.dart';

/// مكالمات WebRTC مجانية: الصوت والصورة يذهبان مباشرة بين الجهازين (P2P)،
/// وFirestore يحمل الإشارة فقط (SDP + ICE). خوادم STUN العامة من Google.
/// حدّ صادق: بلا خادم TURN قد تفشل بعض الشبكات الصارمة؛ لأصدقاء على
/// شبكات عادية يعمل غالبًا، وTURN المجاني يُضاف لاحقًا عند الحاجة.
class CallSession {
  CallSession(this.backend);
  final CaveBackend backend;

  RTCPeerConnection? _pc;
  MediaStream? localStream;
  final remoteRenderer = RTCVideoRenderer();
  final localRenderer = RTCVideoRenderer();
  final _subs = <StreamSubscription>[];
  bool _remoteSet = false;
  final _pendingIce = <RTCIceCandidate>[];

  static const _config = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
    ],
    'sdpSemantics': 'unified-plan',
  };

  Future<void> _initRenderers() async {
    await remoteRenderer.initialize();
    await localRenderer.initialize();
  }

  Future<void> _openMedia(bool video) async {
    final statuses = await [
      Permission.microphone,
      if (video) Permission.camera,
    ].request();
    if (statuses.values.any((s) => !s.isGranted)) {
      throw 'اسمح بالميكروفون${video ? ' والكاميرا' : ''} للمكالمة';
    }
    final stream = await navigator.mediaDevices.getUserMedia({
      'audio': true,
      'video': video
          ? {'facingMode': 'user', 'width': 640, 'height': 480}
          : false,
    });
    if (_closed) {
      // أُغلقت الشاشة أثناء طلب الإذن: لا نترك الميكروفون أو الكاميرا مفتوحين.
      for (final t in stream.getTracks()) {
        await t.stop();
      }
      await stream.dispose();
      throw 'أُنهيت المكالمة';
    }
    localStream = stream;
    localRenderer.srcObject = stream;
  }

  String? _callId;
  bool _closed = false;
  final _localIce = <RTCIceCandidate>[];
  final _seenRemote = <String>{};

  /// يتغير فقط بناءً على حالة الاتصال الفعلية، لا على حالة وثيقة المكالمة.
  void Function(RTCPeerConnectionState state)? onConnection;

  Future<RTCPeerConnection> _openPc(String mySide) async {
    final pc = await createPeerConnection(_config);
    _pc = pc;
    for (final track in localStream!.getTracks()) {
      await pc.addTrack(track, localStream!);
    }
    pc.onTrack = (event) {
      if (event.streams.isNotEmpty) {
        remoteRenderer.srcObject = event.streams.first;
      }
    };
    pc.onConnectionState = (state) => onConnection?.call(state);
    // يُربط قبل setLocalDescription: المرشحات الأولى تصل قبل إنشاء وثيقة
    // المكالمة، وكانت تضيع في v4.1 فيفشل الاتصال أحيانًا.
    pc.onIceCandidate = (candidate) {
      if (candidate.candidate == null || _closed) return;
      if (_callId == null) {
        _localIce.add(candidate);
      } else {
        _sendIce(mySide, candidate);
      }
    };
    return pc;
  }

  void _sendIce(String side, RTCIceCandidate c) {
    backend
        .addIceCandidate(_callId!, side, {
          'candidate': c.candidate,
          'sdpMid': c.sdpMid,
          'sdpMLineIndex': c.sdpMLineIndex,
        })
        .catchError((Object _) {}); // المكالمة انتهت قبل وصول المرشح.
  }

  void _bindCall(String callId, String mySide, String otherSide) {
    _callId = callId;
    for (final c in _localIce) {
      _sendIce(mySide, c);
    }
    _localIce.clear();
    _subs.add(
      backend.iceCandidates(callId, otherSide).listen((list) async {
        for (final m in list) {
          final key = '${m['sdpMid']}|${m['sdpMLineIndex']}|${m['candidate']}';
          if (!_seenRemote.add(key)) continue;
          _pendingIce.add(
            RTCIceCandidate(
              m['candidate'] as String?,
              m['sdpMid'] as String?,
              (m['sdpMLineIndex'] as num?)?.toInt(),
            ),
          );
        }
        if (_remoteSet) await _flushIce();
      }, onError: (Object _) {}),
    );
  }

  Future<void> _flushIce() async {
    final batch = [..._pendingIce];
    _pendingIce.clear();
    for (final c in batch) {
      try {
        await _pc?.addCandidate(c);
      } catch (_) {
        // مرشح غير مدعوم على هذا الجهاز؛ البقية تكفي.
      }
    }
  }

  void _checkOpen() {
    if (_closed) throw 'أُنهيت المكالمة';
  }

  /// المتصل: ينشئ العرض، يكتب وثيقة المكالمة، وينتظر الجواب لحظيًا.
  Future<String> call(String calleeId, {required bool video}) async {
    await _initRenderers();
    await _openMedia(video);
    _checkOpen();
    final pc = await _openPc('callerCandidates');
    final offer = await pc.createOffer();
    await pc.setLocalDescription(offer);
    _checkOpen();
    final callId = await backend.startCall(
      calleeId: calleeId,
      video: video,
      offerSdp: offer.sdp ?? '',
    );
    if (_closed) {
      await backend.updateCall(callId, {'status': 'ended', 'endedAt': nowMs()});
      _checkOpen();
    }
    _bindCall(callId, 'callerCandidates', 'calleeCandidates');
    _subs.add(
      backend.callStream(callId).listen((doc) async {
        if (doc?.answerSdp != null && !_answered) {
          _answered = true;
          await pc.setRemoteDescription(
            RTCSessionDescription(doc!.answerSdp, 'answer'),
          );
          _remoteSet = true;
          await _flushIce();
        }
      }, onError: (Object _) {}),
    );
    return callId;
  }

  bool _answered = false;

  /// المستقبِل: يقبل المكالمة الواردة ويرد بالجواب.
  Future<void> answer(CallDoc call) async {
    await _initRenderers();
    await _openMedia(call.video);
    _checkOpen();
    final pc = await _openPc('calleeCandidates');
    _bindCall(call.id, 'calleeCandidates', 'callerCandidates');
    await pc.setRemoteDescription(
      RTCSessionDescription(call.offerSdp, 'offer'),
    );
    _remoteSet = true;
    await _flushIce();
    final answer = await pc.createAnswer();
    await pc.setLocalDescription(answer);
    _checkOpen();
    await backend.updateCall(call.id, {
      'answerSdp': answer.sdp,
      'status': 'accepted',
      'acceptedAt': nowMs(),
    });
  }

  void toggleMute(bool muted) {
    for (final t in localStream?.getAudioTracks() ?? []) {
      t.enabled = !muted;
    }
  }

  void toggleCamera(bool on) {
    for (final t in localStream?.getVideoTracks() ?? []) {
      t.enabled = on;
    }
  }

  bool _speaker = false;
  Future<void> toggleSpeaker() async {
    _speaker = !_speaker;
    await Helper.setSpeakerphoneOn(_speaker);
  }

  /// مشاركة الشاشة: تستبدل مسار الفيديو بمسار الشاشة (أندرويد يطلب إذنًا).
  Future<bool> shareScreen() async {
    try {
      final screen = await navigator.mediaDevices.getDisplayMedia({
        'video': true,
        'audio': false,
      });
      _screen = screen;
      final track = screen.getVideoTracks().firstOrNull;
      if (track == null || _pc == null) return false;
      for (final sender in await _pc!.getSenders()) {
        if (sender.track?.kind == 'video') await sender.replaceTrack(track);
      }
      localRenderer.srcObject = screen;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> switchCamera() async {
    final tracks = localStream?.getVideoTracks() ?? [];
    if (tracks.isNotEmpty) await Helper.switchCamera(tracks.first);
  }

  MediaStream? _screen;

  Future<void> dispose() async {
    _closed = true;
    onConnection = null;
    for (final t in _screen?.getTracks() ?? <MediaStreamTrack>[]) {
      await t.stop();
    }
    await _screen?.dispose();
    for (final s in _subs) {
      await s.cancel();
    }
    for (final t in localStream?.getTracks() ?? []) {
      await t.stop();
    }
    await localStream?.dispose();
    await _pc?.close();
    await remoteRenderer.dispose();
    await localRenderer.dispose();
  }
}
