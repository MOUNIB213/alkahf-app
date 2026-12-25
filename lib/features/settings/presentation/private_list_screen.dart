import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/components.dart';
import '../../../core/design/tokens.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/widgets.dart';
import '../../../l10n/gen/strings.dart';
import '../../people/presentation/people_picker.dart';

/// قائمة خاصة بي من الأعضاء: المقربون والمحظورون ومن كتمت وأخفيت عنهم.
class PrivateListScreen extends ConsumerWidget {
  const PrivateListScreen({super.key, required this.list});
  final String list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final b = ref.read(backendProvider);
    final me = ref.watch(meProvider);
    final people = ref.watch(memberMapProvider);
    final (title, note, ids) = switch (list) {
      'closeIds' => (s.closeList, s.closeListNote, me?.closeIds),
      'storyHiddenIds' => (s.hiddenList, s.hiddenListNote, me?.storyHiddenIds),
      'storyMutedIds' => (s.storyMutedList, '', me?.storyMutedIds),
      'mutedIds' => (s.mutedList, s.muteNote, me?.mutedIds),
      _ => (s.blockedList, s.blockedNote, me?.blockedIds),
    };
    final shown = ids ?? const <String>[];
    // الحظر والكتم يضافان من ملف العضو نفسه حيث يُشرح أثرهما.
    final pickable = list == 'closeIds' || list == 'storyHiddenIds';

    Future<void> remove(String id) => attempt(
      context,
      () => switch (list) {
        'mutedIds' => b.toggleMuteUser(id),
        'blockedIds' => b.toggleBlock(id),
        _ => b.setPrivateList(list, [
          for (final x in shown)
            if (x != id) x,
        ]),
      },
    );
    Future<void> pick() async {
      final next = await pickPeople(context, title: title, initial: shown);
      if (next == null || !context.mounted) return;
      await attempt(context, () => b.setPrivateList(list, next));
    }

    return CavePage(
      title: title,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: Text(
                note,
                style: CaveType.body.copyWith(color: t.inkSoft, fontSize: 15),
              ),
            ),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 36),
              child: Text(
                s.listEmpty,
                textAlign: TextAlign.center,
                style: CaveType.body.copyWith(color: t.inkMute),
              ),
            ),
          for (final id in shown)
            CaveRow(
              key: ValueKey(id),
              leading: MemberAvatar(id: id, name: '', showOnline: false),
              title: people[id]?.name ?? s.memberFallback,
              trailing: LabeledIcon(
                icon: LucideIcons.userMinus,
                label: s.listRemove,
                color: t.inkSoft,
                onTap: () => remove(id),
              ),
            ),
          if (pickable)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: CaveButton(
                s.listAdd,
                icon: LucideIcons.userPlus,
                tone: CaveTone.quiet,
                onTap: pick,
              ),
            ),
        ],
      ),
    );
  }
}
