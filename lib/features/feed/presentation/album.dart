import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/components.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../core/media.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';

/// صور المنشور: واحدة كاملة العرض، أو اثنتان متجاورتان وعدد الباقي.
/// الأولى داخل المنشور، والبقية تُجلب حين تظهر فقط.
class PostAlbum extends StatelessWidget {
  const PostAlbum({super.key, required this.post});
  final Post post;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final n = post.albumSize;
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < n && i < 2; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              child: CavePressable(
                onTap: () => openImages(context, post, i),
                label: s.imageOf(i + 1, n),
                tilt: .015,
                shape: const RoundedRectangleBorder(),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AlbumImage(post: post, index: i),
                    if (i == 1 && n > 2)
                      ColoredBox(
                        color: t.rail.withValues(alpha: .62),
                        child: Center(
                          child: Text(
                            '+${n - 2}',
                            textDirection: TextDirection.ltr,
                            style: CaveType.display.copyWith(color: t.railInk),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class AlbumImage extends ConsumerStatefulWidget {
  const AlbumImage({
    super.key,
    required this.post,
    required this.index,
    this.fit = BoxFit.cover,
  });
  final Post post;
  final int index;
  final BoxFit fit;

  @override
  ConsumerState<AlbumImage> createState() => _AlbumImageState();
}

class _AlbumImageState extends ConsumerState<AlbumImage> {
  late Future<String?> _image = _load();

  Future<String?> _load() =>
      ref.read(backendProvider).postImage(widget.post, widget.index);

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    Widget show(ImageProvider image) => Image(
      image: image,
      fit: widget.fit,
      gaplessPlayback: true,
      excludeFromSemantics: true,
    );
    final first = widget.index == 0 ? b64Image(widget.post.imageB64) : null;
    if (first != null) return show(first);
    return FutureBuilder(
      future: _image,
      builder: (context, snap) {
        final image = b64Image(snap.data);
        if (image != null) return show(image);
        if (snap.connectionState != ConnectionState.done) {
          return CaveSkeleton(
            label: s.loading,
            child: ColoredBox(color: t.sunken),
          );
        }
        return ColoredBox(
          color: t.sunken,
          child: Center(
            child: LabeledIcon(
              icon: LucideIcons.refreshCw,
              label: s.imageFailed,
              width: 150,
              color: t.inkSoft,
              onTap: () => setState(() => _image = _load()),
            ),
          ),
        );
      },
    );
  }
}

Future<void> openImages(BuildContext context, Post post, int index) =>
    _openViewer(
      context,
      post.albumSize,
      index,
      (i) => AlbumImage(post: post, index: i, fit: BoxFit.contain),
    );

Future<void> openImage(BuildContext context, ImageProvider image) =>
    _openViewer(context, 1, 0, (_) => Image(image: image, fit: BoxFit.contain));

Future<void> _openViewer(
  BuildContext context,
  int count,
  int index,
  Widget Function(int) build,
) => Navigator.of(context, rootNavigator: true).push(
  PageRouteBuilder<void>(
    transitionDuration: CaveMotion.off(context)
        ? Duration.zero
        : CaveMotion.move,
    pageBuilder: (_, _, _) => _Viewer(count, index, build),
    transitionsBuilder: (_, a, _, child) =>
        FadeTransition(opacity: a, child: child),
  ),
);

class _Viewer extends StatefulWidget {
  const _Viewer(this.count, this.index, this.build);
  final int count, index;
  final Widget Function(int) build;

  @override
  State<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<_Viewer> {
  late final _pages = PageController(initialPage: widget.index);
  late int _at = widget.index;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    return Scaffold(
      backgroundColor: t.rail,
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                const SizedBox(width: 4),
                LabeledIcon(
                  icon: LucideIcons.x,
                  label: s.close,
                  color: t.railInk,
                  onTap: () => Navigator.pop(context),
                ),
                const Spacer(),
                if (widget.count > 1)
                  Text(
                    s.imageOf(_at + 1, widget.count),
                    style: CaveType.caption.copyWith(color: t.railMute),
                  ),
                const SizedBox(width: 16),
              ],
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: widget.count,
                onPageChanged: (i) => setState(() => _at = i),
                itemBuilder: (_, i) => InteractiveViewer(
                  maxScale: 4,
                  child: Center(child: widget.build(i)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
