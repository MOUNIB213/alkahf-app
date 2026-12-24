import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:alkahf/core/design/tokens.dart';
import 'package:alkahf/l10n/gen/strings.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// يحمّل الخطوط المعلنة في pubspec فعلًا؛ خط غير معلن يظهر مربعات هنا أيضًا.
Future<void> loadDeclaredFonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final f in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(f['family'] as String);
    for (final a in (f['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(a['asset'] as String));
    }
    await loader.load();
  }
}

final boundary = GlobalKey();

Widget previewApp(
  Widget home, {
  required CaveTokens tokens,
  double textScale = 1,
  bool still = false,
}) => RepaintBoundary(
  key: boundary,
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: caveTheme(tokens),
    locale: const Locale('ar'),
    supportedLocales: CaveStrings.supportedLocales,
    localizationsDelegates: CaveStrings.localizationsDelegates,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        padding: const EdgeInsets.only(top: 26),
        textScaler: TextScaler.linear(textScale),
        disableAnimations: still,
      ),
      child: child!,
    ),
    home: home,
  ),
);

Future<void> shoot(WidgetTester tester, String name) async {
  final out = Platform.environment['PREVIEW_OUT'];
  if (out == null) return;
  await tester.runAsync(() async {
    final r =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await r.toImage(pixelRatio: tester.view.devicePixelRatio);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    File('$out/$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

/// صور عينة مرسومة (تلال ومساء وبحر) — للمعاينة فقط، لا تدخل التطبيق.
Future<MemoryImage> sampleScene(int kind) async {
  final rec = ui.PictureRecorder();
  const s = Size(600, 600);
  final c = Canvas(rec, Offset.zero & s);
  final palettes = [
    [0xFFF3D9A6, 0xFFD9A35B, 0xFFB3743A, 0xFF7C4B2A, 0xFF3F2C24],
    [0xFFBFD9E8, 0xFF86B2C9, 0xFF4B7E98, 0xFF2B566E, 0xFF12314A],
    [0xFFE9EDE2, 0xFFB9C9A6, 0xFF7F9C74, 0xFF4C7058, 0xFF24433B],
    [0xFF16294B, 0xFF20406A, 0xFF2D5A80, 0xFF122440, 0xFF081429],
  ];
  final p = palettes[kind % palettes.length].map(Color.new).toList();
  c.drawRect(
    Offset.zero & s,
    Paint()
      ..shader = ui.Gradient.linear(Offset.zero, const Offset(0, 420), [
        Color.lerp(p[0], p[1], .5)!,
        p[0],
      ]),
  );
  c.drawCircle(
    Offset(kind.isEven ? 420 : 190, 190),
    kind == 3 ? 34 : 52,
    Paint()..color = const Color(0xFFFFF4D8),
  );
  for (var i = 0; i < 4; i++) {
    final y = 270.0 + i * 85;
    final path = Path()..moveTo(0, y + (i.isEven ? 40 : -10));
    path.cubicTo(
      150,
      y - 70 + kind * 14,
      280,
      y + 70,
      420,
      y - (i.isOdd ? 50 : -10), //
    );
    path
      ..quadraticBezierTo(520, y - 40, 600, y + 20)
      ..lineTo(600, 600)
      ..lineTo(0, 600)
      ..close();
    c.drawPath(path, Paint()..color = p[i + 1]);
  }
  final img = await rec.endRecording().toImage(600, 600);
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  return MemoryImage(data!.buffer.asUint8List());
}
