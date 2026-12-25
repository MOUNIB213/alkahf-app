import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design/components.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/widgets.dart';
import '../../../l10n/gen/strings.dart';
import '../../people/presentation/people_picker.dart';

/// يفتح محادثة قائمة أو ينشئها. [replace] حين تأتي من شاشة اختيار.
Future<void> openChatWith(
  BuildContext context,
  WidgetRef ref,
  String userId, {
  bool replace = false,
}) async {
  String? id;
  await attempt(
    context,
    () async => id = await ref.read(backendProvider).openConversation(userId),
  );
  if (id == null || !context.mounted) return;
  replace
      ? context.pushReplacement(Routes.chat(id!))
      : await context.push(Routes.chat(id!));
}

class NewChatScreen extends ConsumerWidget {
  const NewChatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = CaveStrings.of(context);
    return CavePage(
      title: s.newChatTitle,
      body: PeopleList(
        onOpen: (u) => openChatWith(context, ref, u.id, replace: true),
      ),
    );
  }
}

class NewGroupScreen extends ConsumerStatefulWidget {
  const NewGroupScreen({super.key});

  @override
  ConsumerState<NewGroupScreen> createState() => _NewGroupScreenState();
}

class _NewGroupScreenState extends ConsumerState<NewGroupScreen> {
  final _name = TextEditingController();
  List<String> _picked = const [];
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    setState(() => _busy = true);
    String? id;
    await attempt(
      context,
      () async => id = await ref
          .read(backendProvider)
          .createGroup(_name.text.trim(), _picked),
    );
    if (!mounted) return;
    if (id == null) return setState(() => _busy = false);
    context.pushReplacement(Routes.chat(id!));
  }

  @override
  Widget build(BuildContext context) {
    final s = CaveStrings.of(context);
    return CavePage(
      title: s.groupNew,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: TextField(
              controller: _name,
              maxLength: 80,
              decoration: InputDecoration(
                hintText: s.groupName,
                counterText: '',
                prefixIcon: const Icon(LucideIcons.users, size: 20),
              ),
            ),
          ),
          Expanded(
            child: PeopleList(
              picked: _picked,
              onPicked: (v) => setState(() => _picked = v),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: ListenableBuilder(
                listenable: _name,
                builder: (_, _) => CaveButton(
                  _picked.isEmpty ? s.groupPick : s.groupCreate,
                  busy: _busy,
                  onTap: _picked.isEmpty || _name.text.trim().isEmpty
                      ? null
                      : _create,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
