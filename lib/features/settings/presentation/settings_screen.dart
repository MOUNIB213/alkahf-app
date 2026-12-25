import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../app/prefs.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design/components.dart';
import '../../../core/design/tokens.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/widgets.dart';
import '../../../data/config.dart';
import '../../../l10n/gen/strings.dart';
import '../../auth/presentation/account_gate.dart' show contactSupport;

final versionProvider = FutureProvider<String>((_) async {
  final i = await PackageInfo.fromPlatform();
  return '${i.version} (${i.buildNumber})';
});

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final settings = ref.watch(settingsProvider);
    final set = ref.read(settingsProvider.notifier);
    final me = ref.watch(meProvider);
    final b = ref.read(backendProvider);
    if (me == null) return const SizedBox.shrink();

    Widget list(IconData icon, String title, String key, List<String> ids) =>
        CaveRow(
          leading: Icon(icon, size: 22, color: t.inkSoft),
          title: title,
          subtitle: s.listCount(ids.length),
          trailing: Icon(LucideIcons.chevronLeft, size: 20, color: t.inkMute),
          onTap: () => context.push(Routes.privateList(key)),
        );
    return CavePage(
      title: s.settingsTitle,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          SectionTitle(s.settingsLook),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: CaveChoices(
              options: [
                (ThemeMode.system, s.themeSystem),
                (ThemeMode.light, s.themeLight),
                (ThemeMode.dark, s.themeDark),
              ],
              value: settings.theme,
              onChanged: set.setTheme,
            ),
          ),
          SwitchRow(
            title: s.reduceMotion,
            subtitle: s.reduceMotionNote,
            value: settings.reduceMotion,
            onChanged: set.setReduceMotion,
          ),
          SectionTitle(s.settingsPrivacy),
          SwitchRow(
            icon: LucideIcons.eyeOff,
            title: s.hidePresence,
            subtitle: s.hidePresenceNote,
            value: me.hidePresence,
            onChanged: (v) => attempt(context, () => b.setHidePresence(v)),
          ),
          list(LucideIcons.lock, s.closeList, 'closeIds', me.closeIds),
          list(
            LucideIcons.eyeOff,
            s.hiddenList,
            'storyHiddenIds',
            me.storyHiddenIds,
          ),
          list(
            LucideIcons.bellOff,
            s.storyMutedList,
            'storyMutedIds',
            me.storyMutedIds,
          ),
          list(LucideIcons.bellOff, s.mutedList, 'mutedIds', me.mutedIds),
          list(LucideIcons.ban, s.blockedList, 'blockedIds', me.blockedIds),
          SectionTitle(s.settingsNotify),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Text(
              s.notificationsLimit,
              style: CaveType.caption.copyWith(color: t.inkSoft),
            ),
          ),
          for (final (kind, label) in [
            ('social', s.notifKindSocial),
            ('message', s.notifKindMessages),
            ('story', s.notifKindStories),
            ('call', s.notifKindCalls),
          ])
            SwitchRow(
              title: label,
              value: !settings.hiddenKinds.contains(kind),
              onChanged: (v) => set.setKind(kind, v),
            ),
          SectionTitle(s.settingsAccount),
          CaveRow(
            leading: Icon(LucideIcons.keyRound, size: 22, color: t.inkSoft),
            title: s.changePassword,
            subtitle: b.hasPassword ? null : s.passwordGoogle,
            subtitleLines: 2,
            onTap: b.hasPassword
                ? () => showCaveSheet<void>(
                    context,
                    (_) => const _PasswordSheet(),
                  )
                : null,
          ),
          CaveRow(
            leading: Icon(LucideIcons.logOut, size: 22, color: t.inkSoft),
            title: s.signOut,
            onTap: () => _confirm(
              context,
              s.signOutTitle,
              s.signOutBody,
              s.signOut,
              b.signOut,
            ),
          ),
          CaveRow(
            leading: Icon(LucideIcons.monitorX, size: 22, color: t.inkSoft),
            title: s.signOutAll,
            onTap: () => _confirm(
              context,
              s.signOutAll,
              s.signOutAllBody,
              s.signOut,
              b.signOutAllDevices,
            ),
          ),
          CaveRow(
            leading: Icon(LucideIcons.userX, size: 22, color: t.stopInk),
            title: s.deleteAccount,
            titleColor: t.stopInk,
            subtitle: s.deleteAccountBody,
            subtitleLines: 5,
            onTap: () => contactSupport(context),
          ),
          SectionTitle(s.settingsAbout),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              s.aboutBody,
              style: CaveType.body.copyWith(color: t.inkSoft),
            ),
          ),
          CaveRow(
            leading: Icon(LucideIcons.mail, size: 22, color: t.inkSoft),
            title: s.supportEmail,
            subtitle: CaveConfig.supportEmail,
            onTap: () => contactSupport(context),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              s.version(ref.watch(versionProvider).value ?? '…'),
              style: CaveType.caption.copyWith(color: t.inkMute),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirm(
    BuildContext context,
    String title,
    String body,
    String action,
    Future<void> Function() run,
  ) async {
    final ok = await confirmCave(
      context,
      title: title,
      body: body,
      action: action,
    );
    if (ok && context.mounted) await attempt(context, run);
  }
}

class _PasswordSheet extends ConsumerStatefulWidget {
  const _PasswordSheet();

  @override
  ConsumerState<_PasswordSheet> createState() => _PasswordSheetState();
}

class _PasswordSheetState extends ConsumerState<_PasswordSheet> {
  final _current = TextEditingController(), _next = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final ok = await attempt(
      context,
      () => ref.read(backendProvider).changePassword(_current.text, _next.text),
      done: CaveStrings.of(context).passwordChanged,
    );
    if (!mounted) return;
    ok ? Navigator.pop(context) : setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = CaveStrings.of(context);
    Widget field(TextEditingController c, String label) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        obscureText: true,
        textDirection: TextDirection.ltr,
        decoration: InputDecoration(labelText: label),
      ),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.changePassword,
            style: CaveType.heading.copyWith(color: context.cave.ink),
          ),
          const SizedBox(height: 16),
          field(_current, s.passwordCurrent),
          field(_next, s.passwordNew),
          ListenableBuilder(
            listenable: Listenable.merge([_current, _next]),
            builder: (_, _) => CaveButton(
              s.save,
              busy: _busy,
              onTap: _current.text.isEmpty || _next.text.length < 6
                  ? null
                  : _save,
            ),
          ),
        ],
      ),
    );
  }
}
