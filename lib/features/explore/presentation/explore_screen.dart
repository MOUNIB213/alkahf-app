import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design/arch.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../core/ui/format.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import '../../feed/presentation/post_slab.dart';

/// استكشاف: من هنا الآن، ثم الدائرة كلها. البحث يشمل الأعضاء والمنشورات.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    return ColoredBox(
      color: t.surface,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RisingText(
                    s.exploreTitle,
                    style: CaveType.display.copyWith(
                      color: t.ink,
                      fontSize: 28,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    onChanged: (v) => setState(() => _query = v.trim()),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: s.exploreHint,
                      prefixIcon: const Icon(LucideIcons.search, size: 20),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: CaveAsync(
                value: ref.watch(membersProvider),
                onRetry: () => ref.invalidate(membersProvider),
                builder: (all) {
                  final me = ref.watch(meProvider);
                  final people = [
                    for (final u in all)
                      if (u.id != me?.id &&
                          !(me?.blockedIds.contains(u.id) ?? false))
                        u,
                  ];
                  return _query.isEmpty
                      ? _circle(s, people)
                      : _results(s, people);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _open(CaveUser u) => context.push(Routes.friend(u.id));

  Widget _row(CaveStrings s, CaveUser u) => CaveRow(
    key: ValueKey(u.id),
    leading: MemberAvatar(id: u.id, name: u.name),
    title: u.name,
    subtitle: u.bio.isEmpty ? presenceOf(s, u) : u.bio,
    onTap: () => _open(u),
  );

  Widget _circle(CaveStrings s, List<CaveUser> people) {
    if (people.isEmpty) {
      return CaveEmpty(
        icon: LucideIcons.users,
        title: s.exploreAloneTitle,
        body: s.exploreAloneBody,
      );
    }
    final online = people.where((u) => u.isOnline).toList();
    return ListView(
      children: [
        if (online.isNotEmpty) ...[
          SectionTitle(s.exploreOnline),
          SizedBox(
            height: 88 + MediaQuery.textScalerOf(context).scale(24),
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final u in online)
                  CavePressable(
                    onTap: () => _open(u),
                    label: u.name,
                    shape: const ArchBorder(),
                    child: SizedBox(
                      width: 80,
                      child: Column(
                        children: [
                          const SizedBox(height: 4),
                          MemberAvatar(id: u.id, name: u.name, size: 60),
                          const SizedBox(height: 5),
                          Text(
                            u.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: CaveType.caption.copyWith(
                              color: context.cave.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        SectionTitle(s.exploreMembers),
        for (final u in people) _row(s, u),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _results(CaveStrings s, List<CaveUser> people) {
    final all = ref.watch(postsProvider).value ?? const <Post>[];
    final blocked = ref.watch(meProvider)?.blockedIds ?? const [];
    final members = [
      for (final u in people)
        if (u.name.contains(_query) || u.bio.contains(_query)) u,
    ];
    final posts = [
      for (final p in all)
        if (p.text.contains(_query) && !blocked.contains(p.authorId)) p,
    ];
    if (members.isEmpty && posts.isEmpty) {
      return CaveEmpty(
        icon: LucideIcons.searchX,
        title: s.exploreEmptyTitle,
        body: s.exploreEmptyBody(_query, all.length),
      );
    }
    return ListView(
      children: [
        if (members.isNotEmpty) SectionTitle(s.exploreMembers),
        for (final u in members) _row(s, u),
        if (posts.isNotEmpty) SectionTitle(s.explorePosts),
        for (final p in posts) PostSlab(key: ValueKey(p.id), post: p),
        const SizedBox(height: 16),
      ],
    );
  }
}
