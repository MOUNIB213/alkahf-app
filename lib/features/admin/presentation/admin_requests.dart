import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/components.dart';
import '../../../core/design/tokens.dart';
import '../../../core/media.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/format.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import 'admin_screen.dart';

class RequestsTab extends ConsumerWidget {
  const RequestsTab({super.key, required this.onInvite});
  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = CaveStrings.of(context);
    return CaveAsync(
      value: ref.watch(pendingProvider),
      onRetry: () => ref.invalidate(pendingProvider),
      builder: (all) => all.isEmpty
          ? CaveEmpty(
              icon: LucideIcons.doorOpen,
              title: s.adminEmptyTitle,
              body: s.adminEmptyBody,
              action: s.adminEmptyAction,
              actionIcon: LucideIcons.ticket,
              onAction: onInvite,
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [for (final u in all) _Request(u, key: ValueKey(u.id))],
            ),
    );
  }
}

class _Request extends ConsumerStatefulWidget {
  const _Request(this.user, {super.key});
  final CaveUser user;

  @override
  ConsumerState<_Request> createState() => _RequestState();
}

class _RequestState extends ConsumerState<_Request> {
  bool _busy = false;

  Future<void> _decide(bool approve) async {
    final s = CaveStrings.of(context);
    final name = widget.user.name;
    final ok = await confirmCave(
      context,
      title: approve ? s.adminApproveTitle(name) : s.adminRejectTitle(name),
      body: approve ? s.adminApproveBody : s.adminRejectBody,
      action: approve ? s.approve : s.reject,
      danger: !approve,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    await attempt(
      context,
      () => ref
          .read(backendProvider)
          .setUserStatus(widget.user.id, approve ? 'approved' : 'rejected'),
      done: approve ? s.adminApproved(name) : s.adminRejected(name),
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final u = widget.user;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(16),
      color: t.surface,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CaveAvatar(name: u.name, image: b64Image(u.avatarB64), size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(u.name, style: CaveType.title.copyWith(color: t.ink)),
                    MemberEmail(u),
                    const SizedBox(height: 2),
                    Text(
                      s.adminJoined(agoOf(s, u.createdAt)),
                      style: CaveType.caption.copyWith(color: t.inkMute),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: CaveButton(
                  s.approve,
                  dense: true,
                  busy: _busy,
                  tone: CaveTone.go,
                  icon: LucideIcons.check,
                  onTap: () => _decide(true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: CaveButton(
                  s.reject,
                  dense: true,
                  tone: CaveTone.stopQuiet,
                  onTap: _busy ? null : () => _decide(false),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
