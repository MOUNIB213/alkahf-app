import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/ui/widgets.dart';
import '../../../l10n/gen/strings.dart';
import 'feed_screen.dart';
import 'post_slab.dart';

class SavedScreen extends ConsumerWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = CaveStrings.of(context);
    return CavePage(
      title: s.savedTitle,
      surface: false,
      body: CaveAsync(
        value: ref.watch(savedPostsProvider),
        onRetry: () => ref.invalidate(savedPostsProvider),
        loading: const PostBones(),
        builder: (posts) => posts.isEmpty
            ? CaveEmpty(
                icon: LucideIcons.bookmark,
                title: s.savedEmptyTitle,
                body: s.savedEmptyBody,
              )
            : ListView.builder(
                itemCount: posts.length,
                itemBuilder: (_, i) =>
                    PostSlab(key: ValueKey(posts[i].id), post: posts[i]),
              ),
      ),
    );
  }
}
