import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/components.dart';
import '../../../core/design/tokens.dart';
import '../../../core/media.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/widgets.dart';
import '../../../l10n/gen/strings.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final _name = TextEditingController(text: ref.read(meProvider)?.name);
  late final _bio = TextEditingController(text: ref.read(meProvider)?.bio);
  String? _avatar;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _pick() => attempt(context, () async {
    final b64 = await pickAvatarB64();
    if (b64 != null && mounted) setState(() => _avatar = b64);
  });

  Future<void> _save() async {
    setState(() => _busy = true);
    final ok = await attempt(
      context,
      () => ref
          .read(backendProvider)
          .updateProfile(
            name: _name.text.trim(),
            bio: _bio.text.trim(),
            avatarB64: _avatar,
          ),
      done: CaveStrings.of(context).profileSaved,
    );
    if (!mounted) return;
    ok ? Navigator.pop(context) : setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final me = ref.watch(meProvider);
    return CavePage(
      title: s.meEdit,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
        children: [
          Center(
            child: CaveAvatar(
              name: me?.name ?? '',
              image: b64Image(_avatar ?? me?.avatarB64),
              size: 112,
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: LabeledIcon(
              icon: LucideIcons.camera,
              label: s.profilePhoto,
              width: 130,
              color: t.steel,
              onTap: _pick,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _name,
            maxLength: 80,
            decoration: InputDecoration(
              labelText: s.signUpName,
              counterText: '',
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _bio,
            maxLength: 300,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: s.profileBio,
              hintText: s.profileBioHint,
            ),
          ),
          const SizedBox(height: 16),
          ListenableBuilder(
            listenable: _name,
            builder: (_, _) => CaveButton(
              s.save,
              busy: _busy,
              onTap: _name.text.trim().length < 2 ? null : _save,
            ),
          ),
        ],
      ),
    );
  }
}
