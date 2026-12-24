import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/arch.dart';
import '../../../core/design/components.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/gen/strings.dart';
import '../../feed/presentation/feed_screen.dart';

/// صديق: قوسه الكبير، ثم الأفعال الثلاثة كبيرة وبأسمائها قبل أي شيء آخر.
class FriendScreen extends StatelessWidget {
  const FriendScreen({
    super.key,
    required this.name,
    required this.bio,
    this.avatar,
    this.online = false,
    this.lastSeen = '',
    this.posts = const [],
  });
  final String name, bio, lastSeen;
  final ImageProvider? avatar;
  final bool online;
  final List<PostItem> posts;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          ColoredBox(
            color: t.surface,
            child: Column(
              children: [
                SizedBox(
                  height: top + 176,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        bottom: 0,
                        child: ClipRect(
                          child: CustomPaint(
                            painter: _BandPainter(t, top + 48),
                          ),
                        ),
                      ),
                      Positioned(
                        top: top + 48,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: CaveAvatar(
                            name: name,
                            image: avatar,
                            size: 112,
                            online: online,
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        top: top + 6,
                        start: 4,
                        child: LabeledIcon(
                          icon: LucideIcons.arrowRight,
                          label: s.back,
                          onTap: () => Navigator.maybePop(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                RisingText(
                  name,
                  align: TextAlign.center,
                  style: CaveType.display.copyWith(color: t.ink, fontSize: 28),
                ),
                Text(
                  online ? s.online : lastSeen,
                  style: CaveType.caption.copyWith(
                    color: online ? t.onTint : t.inkMute,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 8, 28, 0),
                  child: Text(
                    bio,
                    textAlign: TextAlign.center,
                    style: CaveType.body.copyWith(color: t.inkSoft),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, (icon, label)) in [
                          (LucideIcons.messageCircle, s.message),
                          (LucideIcons.phone, s.callVoice),
                          (LucideIcons.video, s.callVideo),
                        ].indexed) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(
                            child: BigAction(
                              icon: icon,
                              label: label,
                              primary: i == 0,
                              onTap: () {},
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                LabeledIcon(
                  icon: LucideIcons.ellipsis,
                  label: s.profileMore,
                  width: 170,
                  color: t.inkSoft,
                  onTap: () {},
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 4),
            child: Text(
              s.profilePosts,
              style: CaveType.title.copyWith(color: t.ink),
            ),
          ),
          for (final p in posts) PostSlab(key: ValueKey(p.id), post: p),
        ],
      ),
    );
  }
}

/// طبقات الحجر حول قوس الصديق، وأرضية بلون السطح.
class _BandPainter extends CustomPainter {
  const _BandPainter(this.t, this.top);
  final CaveTokens t;
  final double top;

  @override
  void paint(Canvas canvas, Size size) => CavePainter(
    tokens: t,
    opening: Rect.fromLTWH(size.width / 2 - 66, top - 10, 132, 170),
    depth: 16,
    light: 0,
  ).paint(canvas, size);

  @override
  bool shouldRepaint(_BandPainter o) => o.t != t || o.top != top;
}
