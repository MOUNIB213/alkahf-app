import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design/components.dart';
import '../../../core/design/tokens.dart';
import '../../../core/ui/format.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import 'call_screen.dart';

class CallLogScreen extends ConsumerWidget {
  const CallLogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    return CavePage(
      title: s.callsTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: t.canvas,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text(
              s.callsLimits,
              style: CaveType.caption.copyWith(color: t.inkSoft),
            ),
          ),
          Expanded(
            child: CaveAsync(
              value: ref.watch(callHistoryProvider),
              onRetry: () => ref.invalidate(callHistoryProvider),
              builder: (calls) => calls.isEmpty
                  ? CaveEmpty(
                      icon: LucideIcons.phone,
                      title: s.callsEmptyTitle,
                      body: s.callsEmptyBody,
                      action: s.callsEmptyAction,
                      actionIcon: LucideIcons.users,
                      onAction: () => context.go(Routes.explore),
                    )
                  : ListView.builder(
                      itemCount: calls.length,
                      itemBuilder: (_, i) =>
                          _CallRow(calls[i], key: ValueKey(calls[i].id)),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CallRow extends ConsumerWidget {
  const _CallRow(this.call, {super.key});
  final CallDoc call;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final outgoing = call.callerId == ref.watch(myIdProvider);
    final other = outgoing ? call.calleeId : call.callerId;
    final name =
        ref.watch(memberProvider(other))?.name ??
        (outgoing ? s.memberFallback : call.callerName);
    final missed =
        !outgoing && call.acceptedAt == 0 && call.status != 'rejected';
    final (icon, kind) = missed
        ? (LucideIcons.phoneMissed, s.callLogMissed)
        : outgoing
        ? (LucideIcons.phoneOutgoing, s.callLogOut)
        : (LucideIcons.phoneIncoming, s.callLogIn);
    final duration = call.duration;
    return CaveRow(
      leading: MemberAvatar(id: other, name: name),
      title: name,
      titleColor: missed ? t.stopInk : null,
      subtitleLines: 2,
      subtitle: [
        call.status == 'rejected' ? '$kind، ${s.callLogRejected}' : kind,
        if (duration != null) durationOf(duration.inMilliseconds),
        agoOf(s, call.createdAt),
      ].join('  '),
      onTap: () => context.push(Routes.friend(other)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: missed ? t.stopInk : t.inkMute),
          const SizedBox(width: 6),
          LabeledIcon(
            icon: call.video ? LucideIcons.video : LucideIcons.phone,
            label: s.callAgain,
            onTap: () => startCall(context, ref, other, video: call.video),
          ),
        ],
      ),
    );
  }
}
