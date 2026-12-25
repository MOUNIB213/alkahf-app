import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../../core/errors.dart';
import '../../../core/media.dart';
import '../../../domain/models.dart';

/// تسجيل وتشغيل الصوت لمحادثة واحدة. المكتبتان تُفتحان عند أول استعمال.
class VoiceController extends ChangeNotifier {
  AudioRecorder? _recorder;
  AudioPlayer? _player;
  StreamSubscription<void>? _done, _moved;
  Timer? _tick;
  DateTime? _since;
  bool _closed = false;

  String? playingId;

  /// موضع التشغيل من 0 إلى 1.
  double progress = 0;
  bool get recording => _since != null;
  Duration get elapsed =>
      _since == null ? Duration.zero : DateTime.now().difference(_since!);

  void _notify() {
    if (!_closed) notifyListeners();
  }

  Future<void> start() async {
    final recorder = _recorder ??= AudioRecorder();
    if (!await recorder.hasPermission()) throw CaveError.micDenied;
    await stopPlaying();
    final dir = await getTemporaryDirectory();
    await recorder.start(
      // 32 كيلوبت كافية للكلام، وتسع نحو دقيقتين تحت حد الوثيقة.
      const RecordConfig(bitRate: 32000, sampleRate: 22050, numChannels: 1),
      path: '${dir.path}/voice.m4a',
    );
    if (_closed) {
      await recorder.stop();
      return;
    }
    _since = DateTime.now();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _notify());
    _notify();
  }

  /// null إن أُلغي أو لم يُسجَّل شيء.
  Future<({String b64, int ms})?> stop({required bool keep}) async {
    final ms = elapsed.inMilliseconds;
    _tick?.cancel();
    _since = null;
    _notify();
    final path = await _recorder?.stop();
    if (path == null) return null;
    final file = File(path);
    final bytes = keep ? await file.readAsBytes() : null;
    // التسجيل المؤقت لا يبقى على الهاتف.
    await file.delete();
    return bytes == null || bytes.isEmpty
        ? null
        : (b64: base64Encode(bytes), ms: ms);
  }

  Future<void> toggle(Message m) async {
    if (playingId == m.id) return stopPlaying();
    final bytes = b64Bytes(m.mediaB64);
    if (bytes == null) throw CaveError.contentGone;
    final player = _player ??= AudioPlayer();
    _done ??= player.onPlayerComplete.listen((_) {
      playingId = null;
      progress = 0;
      _notify();
    });
    await _moved?.cancel();
    await player.stop();
    playingId = m.id;
    progress = 0;
    _notify();
    try {
      await player.play(BytesSource(bytes, mimeType: 'audio/mp4'));
    } catch (_) {
      playingId = null;
      _notify();
      rethrow;
    }
    final total = m.durationMs;
    _moved = player.onPositionChanged.listen((p) {
      progress = total == 0 ? 0 : (p.inMilliseconds / total).clamp(0, 1);
      _notify();
    });
  }

  Future<void> stopPlaying() async {
    if (playingId == null) return;
    playingId = null;
    progress = 0;
    _notify();
    await _player?.stop();
  }

  @override
  void dispose() {
    _closed = true;
    _tick?.cancel();
    _done?.cancel();
    _moved?.cancel();
    _player?.dispose();
    _recorder?.dispose();
    super.dispose();
  }
}
