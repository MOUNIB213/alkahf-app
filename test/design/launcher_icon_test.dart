import 'dart:io';
import 'dart:ui' as ui;

import 'package:alkahf/core/design/arch.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// أيقونة الهاتف تُولَّد من الشعار نفسه، فلا يختلفان أبدًا.
///
/// UPDATE_ICONS=1 flutter test test/design/launcher_icon_test.dart
void main() {
  const densities = {
    'mdpi': 1.0,
    'hdpi': 1.5,
    'xhdpi': 2.0,
    'xxhdpi': 3.0,
    'xxxhdpi': 4.0,
  };

  Future<List<int>> draw(
    int size,
    CustomPainter mark, {
    double share = 1,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final side = size * share;
    canvas.translate((size - side) / 2, (size - side) / 2);
    mark.paint(canvas, Size.square(side));
    final image = await recorder.endRecording().toImage(size, size);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    return png!.buffer.asUint8List();
  }

  test('كل كثافة لها أيقونتها الثلاث', () async {
    for (final MapEntry(key: name, value: scale) in densities.entries) {
      final dir = 'android/app/src/main/res/mipmap-$name';
      // الأمامية 108dp، والظاهر منها 72dp في الوسط؛ الباقي يقصّه النظام.
      final files = {
        '$dir/ic_launcher.png': await draw(
          (48 * scale).round(),
          const CaveMarkPainter(),
        ),
        '$dir/ic_launcher_foreground.png': await draw(
          (108 * scale).round(),
          const CaveMarkPainter(background: false),
          share: .62,
        ),
        '$dir/ic_launcher_mono.png': await draw(
          (108 * scale).round(),
          const CaveMarkPainter(mono: Colors.white),
          share: .62,
        ),
      };
      for (final MapEntry(key: path, value: bytes) in files.entries) {
        if (Platform.environment['UPDATE_ICONS'] == '1') {
          File(path).writeAsBytesSync(bytes);
        }
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    }
  });
}
