import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design/components.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/format.dart';
import '../../../core/ui/widgets.dart';
import '../../../data/backend.dart' show nowMs;
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import 'conversation_names.dart';

bool someoneTyping(Conversation c, String? myId) =>
    c.typing.entries.any((e) => e.key != myId && nowMs() - e.value < 6000);

class ConversationsScreen extends ConsumerStatefulWidget {
  const ConversationsScreen({super.key});

  @override
  ConsumerState<ConversationsScreen> createState() =>
      _ConversationsScreenState();
}

class _ConversationsScreenState extends ConsumerState<ConversationsScreen> {
  String _query = '';

  Future<void> _join() async {
    final s = CaveStrings.of(context);
    final code = await askCave(
      context,
      title: s.joinTitle,
      hint: s.joinHint,
      action: s.joinAction,
      maxLength: 32,
      ltr: true,
    );
    if (code == null || !mounted) return;
    String? id;
    await attempt(
      context,
      () async => id = await ref.read(backendProvider).joinGroup(code),
    );
    if (id != null && mounted) await context.push(Routes.chat(id!));
  }

  Future<void> _new() async {
    final s = CaveStrings.of(context);
    final to = await showCaveActions(context, [
      SheetAction(Routes.newGroup, LucideIcons.users, s.groupNew),
      SheetAction('join', LucideIcons.ticket, s.joinGroup),
    ]);
    if (to == null || !mounted) return;
    to == 'join' ? await _join() : await context.push(to);
  }

  Future<void> _menu(Conversation c) async {
    final s = CaveStrings.of(context);
    final b = ref.read(backendProvider);
    final me = ref.read(meProvider)!;
    final pinned = me.pinnedConvIds.contains(c.id);
    final muted = c.mutedBy.contains(me.id);
    final action = await showCaveActions(context, [
      SheetAction(
        'pin',
        pinned ? LucideIcons.pinOff : LucideIcons.pin,
        pinned ? s.chatUnpin : s.chatPin,
      ),
      SheetAction(
        'mute',
        muted ? LucideIcons.bell : LucideIcons.bellOff,
        muted ? s.chatUnmute : s.chatMute,
      ),
    ]);
    if (action == null || !mounted) return;
    await attempt(
      context,
      () => action == 'mute'
          ? b.toggleMuteConversation(c)
          : b.setPrivateList('pinnedConvIds', [
              for (final id in me.pinnedConvIds)
                if (id != c.id) id,
              if (!pinned) c.id,
            ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final pins = ref.watch(meProvider)?.pinnedConvIds ?? const [];
    return ColoredBox(
      color: t.surface,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: 16,
                end: 4,
                top: 10,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: RisingText(
                      s.messagesTitle,
                      style: CaveType.display.copyWith(
                        color: t.ink,
                        fontSize: 28,
                      ),
                    ),
                  ),
                  LabeledIcon(
                    icon: LucideIcons.messageCircle,
                    label: s.newMessage,
                    onTap: () => context.push(Routes.newChat),
                  ),
                  LabeledIcon(
                    icon: LucideIcons.users,
                    label: s.newGroup,
                    onTap: _new,
                  ),
                ],
              ),
            ),
            Expanded(
              child: CaveAsync(
                value: ref.watch(conversationsProvider),
                onRetry: () => ref.invalidate(conversationsProvider),
                errorTitle: s.chatsErrorTitle,
                builder: (all) {
                  if (all.isEmpty) {
                    return CaveEmpty(
                      icon: LucideIcons.messageCircle,
                      title: s.chatsEmptyTitle,
                      body: s.chatsEmptyBody,
                      action: s.chatsEmptyAction,
                      actionIcon: LucideIcons.plus,
                      onAction: () => context.push(Routes.newChat),
                    );
                  }
                  final shown =
                      [
                        for (final c in all)
                          if (_query.isEmpty ||
                              conversationName(ref, s, c).contains(_query) ||
                              c.lastText.contains(_query))
                            c,
                      ]..sort((a, b) {
                        final (x, y) = (
                          pins.contains(a.id),
                          pins.contains(b.id),
                        );
                        return x != y
                            ? (x ? -1 : 1)
                            : b.lastAt.compareTo(a.lastAt);
                      });
                  return ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        child: TextField(
                          onChanged: (v) => setState(() => _query = v.trim()),
                          decoration: InputDecoration(
                            hintText: s.searchChats,
                            prefixIcon: const Icon(
                              LucideIcons.search,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                      if (shown.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(28),
                          child: BalancedText(
                            s.chatsNoResult(_query),
                            style: CaveType.body.copyWith(color: t.inkSoft),
                          ),
                        ),
                      for (final c in shown)
                        ConversationRow(
                          key: ValueKey(c.id),
                          conversation: c,
                          pinned: pins.contains(c.id),
                          onTap: () => context.push(Routes.chat(c.id)),
                          onLongPress: () => _menu(c),
                        ),
                      const SizedBox(height: 16),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ConversationRow extends ConsumerWidget {
  const ConversationRow({
    super.key,
    required this.conversation,
    required this.onTap,
    required this.onLongPress,
    this.pinned = false,
  });
  final Conversation conversation;
  final bool pinned;
  final VoidCallback onTap, onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final c = conversation;
    final myId = ref.watch(myIdProvider) ?? '';
    final count = c.unread[myId] ?? 0;
    final unread = count > 0;
    final typing = someoneTyping(c, myId);
    return CavePressable(
      onTap: onTap,
      onLongPress: onLongPress,
      tilt: .012,
      shape: const RoundedRectangleBorder(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            ConversationAvatar(c),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          conversationName(ref, s, c),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: CaveType.title.copyWith(color: t.ink),
                        ),
                      ),
                      if (pinned) ...[
                        const SizedBox(width: 6),
                        Icon(
                          LucideIcons.pin,
                          size: 14,
                          color: t.inkMute,
                          semanticLabel: s.chatPinned,
                        ),
                      ],
                      if (c.mutedBy.contains(myId)) ...[
                        const SizedBox(width: 6),
                        Icon(
                          LucideIcons.bellOff,
                          size: 14,
                          color: t.inkMute,
                          semanticLabel: s.chatMuted,
                        ),
                      ],
                    ],
                  ),
                  Text(
                    typing
                        ? s.typing
                        : c.lastText.isEmpty
                        ? s.chatStart
                        : c.lastSenderId == myId
                        ? s.chatYou(c.lastText)
                        : c.lastText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: CaveType.body.copyWith(
                      fontSize: 14.5,
                      height: 1.5,
                      color: typing
                          ? t.onTint
                          : unread
                          ? t.ink
                          : t.inkMute,
                      fontWeight: unread ? FontWeight.w500 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  rowTimeOf(s, c.lastAt),
                  style: CaveType.caption.copyWith(color: t.inkMute),
                ),
                const SizedBox(height: 4),
                if (unread)
                  Container(
                    constraints: const BoxConstraints(minWidth: 24),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: t.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      widthFactor: 1,
                      child: RollingNumber(
                        count,
                        style: CaveType.caption.copyWith(
                          color: t.onPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 21),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
