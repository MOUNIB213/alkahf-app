import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/components.dart';
import '../../../core/design/tokens.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';

/// اختيار أصدقاء. null عند الإغلاق بلا تأكيد.
Future<List<String>?> pickPeople(
  BuildContext context, {
  required String title,
  List<String> initial = const [],
  Set<String> exclude = const {},
}) => showCaveSheet<List<String>>(
  context,
  (context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .82,
    child: _PickerSheet(title: title, initial: initial, exclude: exclude),
  ),
);

class _PickerSheet extends StatefulWidget {
  const _PickerSheet({
    required this.title,
    required this.initial,
    required this.exclude,
  });
  final String title;
  final List<String> initial;
  final Set<String> exclude;

  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  late var _picked = [...widget.initial];

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              widget.title,
              style: CaveType.heading.copyWith(color: t.ink),
            ),
          ),
        ),
        Expanded(
          child: PeopleList(
            exclude: widget.exclude,
            picked: _picked,
            onPicked: (v) => setState(() => _picked = v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: CaveButton(
            s.pickDone(_picked.length),
            onTap: () => Navigator.pop(context, _picked),
          ),
        ),
      ],
    );
  }
}

/// قائمة الأعضاء ببحث: باختيار متعدد عبر [picked]، أو فتح مباشر عبر [onOpen].
class PeopleList extends ConsumerStatefulWidget {
  const PeopleList({
    super.key,
    this.exclude = const {},
    this.picked,
    this.onPicked,
    this.onOpen,
    this.header,
  });
  final Set<String> exclude;
  final List<String>? picked;
  final ValueChanged<List<String>>? onPicked;
  final ValueChanged<CaveUser>? onOpen;
  final Widget? header;

  @override
  ConsumerState<PeopleList> createState() => _PeopleListState();
}

class _PeopleListState extends ConsumerState<PeopleList> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final myId = ref.watch(myIdProvider);
    return CaveAsync(
      value: ref.watch(membersProvider),
      onRetry: () => ref.invalidate(membersProvider),
      builder: (all) {
        final people = [
          for (final u in all)
            if (u.id != myId && !widget.exclude.contains(u.id)) u,
        ];
        if (people.isEmpty) {
          return CaveEmpty(
            icon: LucideIcons.users,
            title: s.pickEmptyTitle,
            body: s.pickEmptyBody,
          );
        }
        final shown = [
          for (final u in people)
            if (u.name.contains(_query)) u,
        ];
        return ListView(
          children: [
            ?widget.header,
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => _query = v.trim()),
                decoration: InputDecoration(
                  hintText: s.pickSearch,
                  prefixIcon: const Icon(LucideIcons.search, size: 20),
                ),
              ),
            ),
            for (final u in shown)
              () {
                final on = widget.picked?.contains(u.id);
                return CaveRow(
                  key: ValueKey(u.id),
                  leading: MemberAvatar(id: u.id, name: u.name, size: 42),
                  title: u.name,
                  subtitle: u.bio,
                  selected: on,
                  trailing: on == null
                      ? null
                      : Icon(
                          on ? LucideIcons.circleCheck : LucideIcons.circle,
                          color: on ? t.steel : t.lineStrong,
                        ),
                  onTap: () {
                    if (on == null) return widget.onOpen?.call(u);
                    widget.onPicked!([
                      for (final id in widget.picked!)
                        if (id != u.id) id,
                      if (!on) u.id,
                    ]);
                  },
                );
              }(),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }
}
