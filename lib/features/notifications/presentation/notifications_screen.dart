import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design/tokens.dart';
import '../../../core/ui/format.dart';
import '../../../core/ui/widgets.dart';
import '../../../data/backend.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';

/// إشعار واحد أو رسائل صديق متتالية جُمعت في سطر.
typedef NotificationLine = ({CaveNotification last, int count});

/// رسائل المحادثة الواحدة تُجمع: عشر رسائل ليست عشرة أسطر.
List<NotificationLine> linesOf(Iterable<CaveNotification> all) {
  final lines = <String, NotificationLine>{};
  for (final n in all) {
    final key = n.kind == 'message' ? 'm:${n.fromId}:${n.target}' : n.id;
    final old = lines[key];
    lines[key] = (last: old?.last ?? n, count: (old?.count ?? 0) + 1);
  }
  return lines.values.toList();
}

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  late final CaveBackend _backend = ref.read(backendProvider);

  /// ما كان غير مقروء عند الفتح يبقى تحت «جديدة» حتى تُغلق الشاشة.
  final _fresh = <String>{};
  bool _marked = false;

  void _mark(List<CaveNotification> all) {
    if (_marked || all.every((n) => n.read)) return;
    _marked = true;
    _backend.markNotificationsRead().catchError((Object _) => _marked = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = CaveStrings.of(context);
    return CavePage(
      title: s.notifications,
      body: CaveAsync(
        value: ref.watch(shownNotificationsProvider),
        onRetry: () => ref.invalidate(notificationsProvider),
        builder: (all) {
          _fresh.addAll([
            for (final n in all)
              if (!n.read) n.id,
          ]);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _mark(all);
          });
          if (all.isEmpty) {
            return CaveEmpty(
              icon: LucideIcons.bell,
              title: s.notificationsEmptyTitle,
              body: '${s.notificationsEmptyBody}\n${s.notificationsLimit}',
            );
          }
          final fresh = linesOf(all.where((n) => _fresh.contains(n.id)));
          final old = linesOf(all.where((n) => !_fresh.contains(n.id)));
          return ListView(
            children: [
              if (fresh.isNotEmpty) SectionTitle(s.notificationsNew),
              for (final l in fresh) _Row(l, fresh: true),
              if (old.isNotEmpty) SectionTitle(s.notificationsOld),
              for (final l in old) _Row(l),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  s.notificationsLimit,
                  textAlign: TextAlign.center,
                  style: CaveType.caption.copyWith(color: context.cave.inkMute),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Row extends ConsumerWidget {
  const _Row(this.line, {this.fresh = false});
  final NotificationLine line;
  final bool fresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final n = line.last;
    final (icon, text) = switch (n.kind) {
      'like' => (LucideIcons.heart, s.notifyLike),
      'comment' => (LucideIcons.messageCircle, s.notifyComment),
      'reply' => (LucideIcons.reply, s.notifyReply),
      'mention' => (LucideIcons.atSign, s.notifyMention),
      'message' => (LucideIcons.messageCircle, s.notifyMessages(line.count)),
      'story' => (LucideIcons.galleryVerticalEnd, s.notifyStory),
      'group' => (LucideIcons.users, s.notifyGroup),
      'call' => (LucideIcons.phone, s.notifyCall),
      _ => (LucideIcons.bell, s.notifyOther),
    };
    final to =
        Routes.ofTarget(n.target) ??
        // إشعارات قديمة بلا هدف: أقرب شاشة صحيحة.
        switch (n.kind) {
          'call' => Routes.calls,
          _ when n.fromId.isNotEmpty => Routes.friend(n.fromId),
          _ => null,
        };
    // الرسالة من مجموعة أو صديق: اسم المجموعة يُقرأ من المحادثة نفسها.
    final group = switch (n.target.split('/')) {
      ['conversations', final id, ...] =>
        ref.watch(conversationProvider(id)).value?.title ?? '',
      _ => '',
    };
    final name = ref.watch(memberProvider(n.fromId))?.name ?? n.fromName;
    return ColoredBox(
      color: fresh ? t.amberTint : Colors.transparent,
      child: CaveRow(
        leading: MemberAvatar(id: n.fromId, name: n.fromName),
        title: '$name: $text',
        subtitle: [
          if (group.isNotEmpty) group,
          agoOf(s, n.createdAt),
        ].join('  '),
        subtitleLines: 2,
        trailing: Icon(icon, size: 20, color: fresh ? t.amberInk : t.inkMute),
        onTap: to == null
            ? null
            : () => const [Routes.stories, Routes.chats].contains(to)
                  ? context.go(to)
                  : context.push(to),
      ),
    );
  }
}
