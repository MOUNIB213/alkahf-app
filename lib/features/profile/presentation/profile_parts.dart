import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/arch.dart';
import '../../../core/design/components.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../core/media.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import '../../feed/presentation/album.dart';
import '../../feed/presentation/feed_screen.dart';
import '../../feed/presentation/post_slab.dart';

/// رأس الملف: طبقات الحجر حول قوس العضو، ثم اسمه وحضوره ونبذته.
class ProfileHead extends StatelessWidget {
  const ProfileHead({
    super.key,
    required this.user,
    required this.status,
    this.corner,
  });
  final CaveUser user;
  final String status;
  final Widget? corner;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final top = MediaQuery.paddingOf(context).top;
    final image = b64Image(user.avatarB64);
    return Column(
      children: [
        SizedBox(
          height: top + 176,
          child: Stack(
            children: [
              Positioned.fill(
                child: ClipRect(
                  child: CustomPaint(painter: _BandPainter(t, top + 48)),
                ),
              ),
              Positioned(
                top: top + 48,
                left: 0,
                right: 0,
                child: Center(
                  child: CavePressable(
                    onTap: image == null
                        ? null
                        : () => openImage(context, image),
                    label: CaveStrings.of(context).kindImage,
                    shape: const ArchBorder(),
                    child: CaveAvatar(
                      name: user.name,
                      image: image,
                      size: 112,
                      online: user.isOnline,
                    ),
                  ),
                ),
              ),
              if (corner != null)
                PositionedDirectional(top: top + 6, start: 4, child: corner!),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: RisingText(
            user.name,
            align: TextAlign.center,
            style: CaveType.display.copyWith(color: t.ink, fontSize: 28),
          ),
        ),
        Text(
          status,
          textAlign: TextAlign.center,
          style: CaveType.caption.copyWith(
            color: user.isOnline ? t.onTint : t.inkMute,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (user.bio.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 8, 28, 0),
            child: Text(
              user.bio,
              textAlign: TextAlign.center,
              style: CaveType.body.copyWith(color: t.inkSoft),
            ),
          ),
      ],
    );
  }
}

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

/// منشورات عضو من بين المجلوب في الخلاصة، مع زر لجلب الأقدم.
class AuthorPosts extends ConsumerWidget {
  const AuthorPosts(
    this.authorId, {
    super.key,
    required this.emptyTitle,
    required this.emptyBody,
  });
  final String authorId, emptyTitle, emptyBody;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = CaveStrings.of(context);
    final value = ref.watch(postsProvider);
    final limit = ref.watch(feedLimitProvider);
    return CaveAsync(
      value: value,
      onRetry: () => ref.invalidate(postsProvider),
      loading: const PostBones(),
      builder: (all) {
        final mine = [
          for (final p in all)
            if (p.authorId == authorId) p,
        ];
        final more = all.length >= limit;
        return Column(
          children: [
            for (final p in mine) PostSlab(key: ValueKey(p.id), post: p),
            if (mine.isEmpty && !more)
              CaveNotice(
                icon: LucideIcons.image,
                title: emptyTitle,
                body: emptyBody,
              ),
            if (more)
              Padding(
                padding: const EdgeInsets.all(16),
                child: CaveButton(
                  s.loadMore,
                  tone: CaveTone.quiet,
                  busy: value.isLoading,
                  onTap: () => ref.read(feedLimitProvider.notifier).more(),
                ),
              ),
          ],
        );
      },
    );
  }
}
