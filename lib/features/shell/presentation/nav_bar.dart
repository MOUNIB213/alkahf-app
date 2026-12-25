import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/arch.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/gen/strings.dart';

/// الشريط السفلي: قوس واحد يقوم خلف التبويب الحالي وينزلق إليه.
class CaveNavBar extends StatelessWidget {
  const CaveNavBar({
    super.key,
    required this.index,
    required this.onChanged,
    this.unread = 0,
    this.newStories = 0,
  });
  final int index, unread, newStories;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final tabs = [
      (LucideIcons.house, s.tabHome, 0),
      (LucideIcons.compass, s.tabExplore, 0),
      (LucideIcons.galleryVerticalEnd, s.tabStories, newStories),
      (LucideIcons.messageCircle, s.tabMessages, unread),
      (LucideIcons.user, s.tabMe, 0),
    ];
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        border: Border(top: BorderSide(color: t.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Stack(
            children: [
              AnimatedAlign(
                duration: CaveMotion.off(context)
                    ? Duration.zero
                    : CaveMotion.move,
                curve: CaveMotion.curve,
                alignment: AlignmentDirectional(
                  -1 + 2 * index / (tabs.length - 1),
                  1,
                ),
                child: FractionallySizedBox(
                  widthFactor: 1 / tabs.length,
                  child: Center(
                    heightFactor: 1,
                    child: Container(
                      width: 62,
                      height: 61,
                      decoration: ShapeDecoration(
                        color: t.tint,
                        shape: const ArchBorder(),
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (i, (icon, label, badge)) in tabs.indexed)
                    Expanded(
                      child: CavePressable(
                        onTap: () => onChanged(i),
                        selected: i == index,
                        label: badge > 0 ? '$label، $badge' : label,
                        ink: t.onTint,
                        tilt: 0,
                        shape: const ArchBorder(),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Badge(
                              isLabelVisible: badge > 0,
                              backgroundColor: t.stop,
                              textColor: t.onStop,
                              label: Text(
                                '$badge',
                                textScaler: TextScaler.noScaling,
                              ),
                              child: Icon(
                                icon,
                                size: 23,
                                color: i == index ? t.onTint : t.inkMute,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              label,
                              maxLines: 1,
                              textScaler: MediaQuery.textScalerOf(context)
                                  .clamp(maxScaleFactor: 1.15),
                              style: CaveType.micro.copyWith(
                                color: i == index ? t.onTint : t.inkMute,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 7),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
