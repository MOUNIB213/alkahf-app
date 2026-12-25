import 'package:flutter/services.dart';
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

class InvitesTab extends ConsumerWidget {
  const InvitesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    void create() =>
        showCaveSheet<void>(context, (_) => const _NewInviteSheet());
    return CaveAsync(
      value: ref.watch(invitesProvider),
      onRetry: () => ref.invalidate(invitesProvider),
      builder: (all) => all.isEmpty
          ? CaveEmpty(
              icon: LucideIcons.ticket,
              title: s.adminInvitesEmptyTitle,
              body: s.adminInvitesEmptyBody,
              action: s.inviteNew,
              actionIcon: LucideIcons.plus,
              onAction: create,
            )
          : ColoredBox(
              color: t.surface,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: CaveButton(
                      s.inviteNew,
                      icon: LucideIcons.plus,
                      onTap: create,
                    ),
                  ),
                  for (final i in all) _InviteRow(i, key: ValueKey(i.code)),
                ],
              ),
            ),
    );
  }
}

class _InviteRow extends ConsumerWidget {
  const _InviteRow(this.invite, {super.key});
  final Invite invite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final i = invite;
    final state = i.revoked
        ? s.inviteRevoked
        : i.isExpired
        ? s.inviteEnded
        : i.uses >= i.maxUses
        ? s.inviteFull
        : s.inviteActive;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 6, 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  i.code,
                  textDirection: TextDirection.ltr,
                  style: CaveType.title.copyWith(
                    color: i.isUsable ? t.ink : t.inkMute,
                    letterSpacing: 1.5,
                  ),
                ),
                Text(
                  '$state، ${s.inviteUsed(i.uses, i.maxUses)}',
                  style: CaveType.caption.copyWith(
                    color: i.isUsable ? t.onTint : t.inkMute,
                  ),
                ),
              ],
            ),
          ),
          if (i.isUsable) ...[
            LabeledIcon(
              icon: LucideIcons.copy,
              label: s.copy,
              onTap: () => copyInvite(context, i.code),
            ),
            LabeledIcon(
              icon: LucideIcons.trash2,
              label: s.inviteRevoke,
              color: t.stopInk,
              onTap: () async {
                final ok = await confirmCave(
                  context,
                  title: s.inviteRevokeTitle(i.code),
                  body: s.inviteRevokeBody,
                  action: s.inviteRevoke,
                );
                if (!ok || !context.mounted) return;
                await attempt(
                  context,
                  () => ref.read(backendProvider).revokeInvite(i.code),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

Future<void> copyInvite(BuildContext context, String code) async {
  final s = CaveStrings.of(context);
  await Clipboard.setData(ClipboardData(text: s.inviteMessage(code)));
  if (context.mounted) showCaveToast(context, s.copied);
}

class _NewInviteSheet extends ConsumerStatefulWidget {
  const _NewInviteSheet();

  @override
  ConsumerState<_NewInviteSheet> createState() => _NewInviteSheetState();
}

class _NewInviteSheetState extends ConsumerState<_NewInviteSheet> {
  int _uses = 1, _days = 7;
  String? _code;
  bool _busy = false;

  Future<void> _create() async {
    setState(() => _busy = true);
    await attempt(
      context,
      () async => _code = await ref
          .read(backendProvider)
          .createInvite(
            maxUses: _uses,
            validFor: _days == 0 ? null : Duration(days: _days),
          ),
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    Widget ask(String text) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Text(text, style: CaveType.label.copyWith(color: t.ink)),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(s.inviteNew, style: CaveType.heading.copyWith(color: t.ink)),
          if (_code == null) ...[
            ask(s.inviteUses),
            CaveChoices(
              options: [
                for (final n in const [1, 5, 10, 25]) (n, '$n'),
              ],
              value: _uses,
              onChanged: (v) => setState(() => _uses = v),
            ),
            ask(s.inviteExpiry),
            CaveChoices(
              options: [
                (1, s.inviteDay),
                (7, s.inviteWeek),
                (0, s.inviteNever),
              ],
              value: _days,
              onChanged: (v) => setState(() => _days = v),
            ),
            const SizedBox(height: 22),
            CaveButton(s.inviteCreate, busy: _busy, onTap: _create),
          ] else ...[
            const SizedBox(height: 20),
            SelectableText(
              _code!,
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: CaveType.display.copyWith(color: t.ink, letterSpacing: 3),
            ),
            const SizedBox(height: 20),
            CaveButton(
              s.inviteShare,
              icon: LucideIcons.copy,
              onTap: () => copyInvite(context, _code!),
            ),
          ],
        ],
      ),
    );
  }
}
