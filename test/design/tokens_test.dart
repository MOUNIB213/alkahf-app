import 'package:alkahf/core/design/tokens.dart';
import 'package:alkahf/features/stories/presentation/story_face.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _ratio(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return ((x > y ? x : y) + .05) / ((x > y ? y : x) + .05);
}

void main() {
  test('النص الأبيض مقروء على كل خلفية قصة، من أعلاها إلى أسفلها', () {
    for (final (i, colors) in storyBackgrounds.indexed) {
      for (final c in colors) {
        expect(
          _ratio(Colors.white, c),
          greaterThanOrEqualTo(4.5),
          reason: 'الخلفية $i',
        );
      }
    }
  });

  for (final t in [CaveTokens.light, CaveTokens.dark]) {
    final name = t.isDark ? 'الداكن' : 'الفاتح';

    test('المظهر $name: كل نص يحقق WCAG AA', () {
      final text = <(String, Color, Color)>[
        for (final (n, bg) in [
          ('canvas', t.canvas),
          ('surface', t.surface),
          ('sunken', t.sunken),
        ]) ...[
          ('ink/$n', t.ink, bg),
          ('inkSoft/$n', t.inkSoft, bg),
          ('inkMute/$n', t.inkMute, bg),
          ('steel/$n', t.steel, bg),
        ],
        ('onPrimary', t.onPrimary, t.primary),
        ('onPrimaryHover', t.onPrimary, t.primaryHover),
        ('onTint', t.onTint, t.tint),
        ('onTint/surface', t.onTint, t.surface),
        ('amberInk', t.amberInk, t.amberTint),
        ('onGo', t.onGo, t.go),
        ('go/goTint', t.go, t.goTint),
        ('onStop', t.onStop, t.stop),
        ('stopInk', t.stopInk, t.surface),
        ('stopInk/tint', t.stopInk, t.stopTint),
        ('railInk', t.railInk, t.rail),
        ('railMute', t.railMute, t.rail),
        ('surface/steel', t.surface, t.steel),
        ('onBubble', t.onBubble, t.bubble),
        ('bubbleMute', t.bubbleMute, t.bubble),
      ];
      for (final (n, fg, bg) in text) {
        expect(_ratio(fg, bg), greaterThanOrEqualTo(4.5), reason: n);
      }
      for (final (n, fg, bg) in [
        ('lineStrong', t.lineStrong, t.surface),
        ('ring', t.ring, t.surface),
        ('stop/rail', t.stop, t.rail),
        ('stop/surface', t.stop, t.surface),
        ('ring/canvas', t.ring, t.canvas),
      ]) {
        expect(_ratio(fg, bg), greaterThanOrEqualTo(3), reason: n);
      }
    });

    test('المظهر $name: لا بنفسجي ولا وردي', () {
      final all = [
        t.canvas, t.surface, t.sunken, t.line, t.lineStrong, t.ink, //
        t.inkSoft, t.inkMute, t.primary, t.primaryHover, t.steel, t.tint,
        t.onTint, t.mint, t.amber, t.amberInk, t.amberTint, t.go, t.goHover,
        t.goTint, t.stop, t.stopInk, t.stopTint, t.rail, t.railMute, t.ring,
        ...t.rock,
      ];
      for (final c in all) {
        final h = HSVColor.fromColor(c);
        expect(
          h.saturation > .08 && h.hue > 245 && h.hue < 345,
          isFalse,
          reason: '$c',
        );
      }
    });
  }
}
