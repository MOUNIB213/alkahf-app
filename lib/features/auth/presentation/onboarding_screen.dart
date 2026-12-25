import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/prefs.dart';
import '../../../core/design/arch.dart';
import '../../../core/design/components.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/gen/strings.dart';

/// ثلاث خطوات نحو الباب، مرة واحدة على هذا الهاتف: القوس يقترب مع كل خطوة.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pages = PageController();
  int _at = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _finish() => ref.read(settingsProvider.notifier).finishIntro();

  void _next() {
    if (_at == 2) return _finish();
    CaveMotion.off(context)
        ? _pages.jumpToPage(_at + 1)
        : _pages.nextPage(duration: CaveMotion.sheet, curve: CaveMotion.curve);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final steps = [
      (LucideIcons.users, s.introTitle1, s.introBody1),
      (LucideIcons.doorOpen, s.introTitle2, s.introBody2),
      (LucideIcons.lock, s.introTitle3, s.introBody3),
    ];
    return Scaffold(
      backgroundColor: t.surface,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ClipRect(
                child: AnimatedBuilder(
                  animation: _pages,
                  builder: (context, child) {
                    final p = _pages.hasClients
                        ? (_pages.page ?? _at.toDouble())
                        : 0.0;
                    return LayoutBuilder(
                      builder: (_, box) {
                        final w = 110 + 42 * p;
                        final h = (w * 1.3).clamp(0.0, box.maxHeight * .8);
                        return CustomPaint(
                          size: box.biggest,
                          painter: CavePainter(
                            tokens: t,
                            opening: Rect.fromLTWH(
                              (box.maxWidth - w) / 2,
                              box.maxHeight - h,
                              w,
                              h + 40,
                            ),
                            lantern: 24 + 3 * p,
                          ),
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 26),
                              child: Icon(
                                steps[_at].$1,
                                size: 34 + 4 * p,
                                color: t.ink,
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
            SizedBox(
              height: 128 + MediaQuery.textScalerOf(context).scale(72),
              child: PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _at = i),
                children: [
                  for (final (_, title, body) in steps)
                    SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(28, 24, 28, 8),
                      child: Column(
                        children: [
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: CaveType.display.copyWith(
                              color: t.ink,
                              fontSize: 28,
                            ),
                          ),
                          const SizedBox(height: 8),
                          BalancedText(
                            body,
                            style: CaveType.body.copyWith(color: t.inkSoft),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < steps.length; i++)
                  AnimatedContainer(
                    duration: CaveMotion.off(context)
                        ? Duration.zero
                        : CaveMotion.move,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _at ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _at ? t.primary : t.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Row(
                  children: [
                    if (_at < 2) ...[
                      Expanded(
                        child: CaveButton(
                          s.introSkip,
                          tone: CaveTone.quiet,
                          onTap: _finish,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      flex: 2,
                      child: CaveButton(
                        _at < 2 ? s.introNext : s.introStart,
                        onTap: _next,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
