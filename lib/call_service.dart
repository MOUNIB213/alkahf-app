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
    localStream = await navigator.mediaDevices.getUserMedia({
      'audio': true,
      'video': video
          ? {'facingMode': 'user', 'width': 640, 'height': 480}
          : false,
    });
    localRenderer.srcObject = localStream;
  }

  Future<RTCPeerConnection> _createPc(
    String callId,
    String mySide,
    String otherSide,
  ) async {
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
    pc.onIceCandidate = (candidate) {
      if (candidate.candidate != null) {
        backend.addIceCandidate(callId, mySide, {
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        });
      }
    };
    _subs.add(
      backend.iceCandidates(callId, otherSide).listen((list) async {
        for (final m in list) {
          final c = RTCIceCandidate(
            m['candidate'] as String?,
            m['sdpMid'] as String?,
            (m['sdpMLineIndex'] as num?)?.toInt(),
          );
          if (_remoteSet) {
            try {
              await pc.addCandidate(c);
            } catch (_) {}
          } else {
            _pendingIce.add(c);
          }
        }
      }),
    );
    return pc;
  }

  Future<void> _flushIce() async {
    for (final c in _pendingIce) {
      try {
        await _pc?.addCandidate(c);
      } catch (_) {}
    }
    _pendingIce.clear();
  }

  /// المتصل: ينشئ العرض، يكتب وثيقة المكالمة، وينتظر الجواب لحظيًا.
  Future<String> call(String calleeId, {required bool video}) async {
    await _initRenderers();
    await _openMedia(video);
    // نحتاج callId قبل ICE، فننشئ الاتصال بعد وثيقة مؤقتة بالعرض.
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
    final offer = await pc.createOffer();
    await pc.setLocalDescription(offer);
    final callId = await backend.startCall(
      calleeId: calleeId,
      video: video,
      offerSdp: offer.sdp ?? '',
    );
    pc.onIceCandidate = (candidate) {
      if (candidate.candidate != null) {
        backend.addIceCandidate(callId, 'callerCandidates', {
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        });
      }
    };
    _subs.add(
      backend.iceCandidates(callId, 'calleeCandidates').listen((list) async {
        for (final m in list) {
          final c = RTCIceCandidate(
            m['candidate'] as String?,
            m['sdpMid'] as String?,
            (m['sdpMLineIndex'] as num?)?.toInt(),
          );
          if (_remoteSet) {
            try {
              await pc.addCandidate(c);
            } catch (_) {}
          } else {
            _pendingIce.add(c);
          }
        }
      }),
    );
    _subs.add(
      backend.callStream(callId).listen((doc) async {
        if (doc?.answerSdp != null && !_remoteSet) {
          await pc.setRemoteDescription(
            RTCSessionDescription(doc!.answerSdp, 'answer'),
          );
          _remoteSet = true;
          await _flushIce();
        }
      }),
    );
    return callId;
  }

  /// المستقبِل: يقبل المكالمة الواردة ويرد بالجواب.
  Future<void> answer(CallDoc call) async {
    await _initRenderers();
    await _openMedia(call.video);
    final pc = await _createPc(call.id, 'calleeCandidates', 'callerCandidates');
    await pc.setRemoteDescription(
      RTCSessionDescription(call.offerSdp, 'offer'),
    );
    _remoteSet = true;
    await _flushIce();
    final answer = await pc.createAnswer();
    await pc.setLocalDescription(answer);
    await backend.updateCall(call.id, {
      'answerSdp': answer.sdp,
      'status': 'accepted',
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

  Future<void> dispose() async {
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
