import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../core/media.dart';
import '../../../core/ui/format.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import 'voice.dart';

/// فقاعة رسالة. رسائلي في الجهة البعيدة عن بداية السطر، كما اعتدنا.
class MessageBubble extends ConsumerWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.mine,
    required this.voice,
    required this.onMenu,
    required this.onOpen,
    required this.onPlay,
    required this.onReplyTap,
    this.first = true,
    this.showSender = false,
    this.delivered = false,
    this.highlighted = false,
  });
  final Message message;
  final bool mine, first, showSender, delivered, highlighted;
  final VoiceController voice;

  /// ضغطة على المحتوى: صورة أو ملف أو موقع أو منشور، أو خيارات رسالة فشلت.
  final VoidCallback? onOpen;
  final VoidCallback onMenu, onPlay, onReplyTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final m = message;
    final fg = mine ? t.onBubble : t.ink;
    final soft = mine ? t.bubbleMute : t.inkMute;
    const r = Radius.circular(20);
    final image = m.deleted ? null : b64Image(m.imageB64);
    final reactions = {
      for (final k in reactionKeys)
        k: m.reactions.values.where((v) => v == k).length,
    }..removeWhere((_, n) => n == 0);
    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Column(
        crossAxisAlignment: mine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: first ? 10 : 3),
            child: CavePressable(
              onTap: onOpen,
              onLongPress: onMenu,
              tilt: .012,
              ink: fg,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(r),
              ),
              child: AnimatedContainer(
                duration: CaveMotion.off(context)
                    ? Duration.zero
                    : CaveMotion.move,
                constraints: BoxConstraints(
                  maxWidth:
                      MediaQuery.sizeOf(context).width.clamp(0, 520) * .78,
                ),
                padding: const EdgeInsets.fromLTRB(5, 5, 5, 7),
                decoration: BoxDecoration(
                  color: mine ? t.bubble : t.surface,
                  border: highlighted
                      ? Border.all(color: t.amber, width: 2.5)
                      : null,
                  borderRadius: BorderRadiusDirectional.only(
                    topStart: !mine && first ? const Radius.circular(5) : r,
                    topEnd: mine && first ? const Radius.circular(5) : r,
                    bottomStart: r,
                    bottomEnd: r,
                  ),
                ),
                child: IntrinsicWidth(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (showSender && first)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(9, 3, 9, 1),
                          child: Text(
                            ref.watch(memberProvider(m.senderId))?.name ??
                                m.senderName,
                            style: CaveType.label.copyWith(color: t.steel),
                          ),
                        ),
                      if (m.replyToId != null && !m.deleted)
                        _quote(t, s, fg, soft),
                      if (image != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxHeight: 300,
                              minHeight: 120,
                              minWidth: 160,
                            ),
                            child: Image(
                              image: image,
                              fit: BoxFit.cover,
                              gaplessPlayback: true,
                              semanticLabel: s.kindImage,
                            ),
                          ),
                        ),
                      if (!m.deleted) ?_attachment(t, s, fg, soft),
                      if (m.deleted)
                        _text(s.messageDeleted, soft)
                      else if (m.text.isNotEmpty && m.kind != 'location')
                        _text(m.text, fg),
                      _meta(t, s, soft),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (reactions.isNotEmpty) _reactions(t, s, reactions),
        ],
      ),
    );
  }

  Widget _text(String text, Color color) => Padding(
    padding: const EdgeInsets.fromLTRB(9, 4, 9, 0),
    child: Text(
      text,
      style: CaveType.body.copyWith(color: color, height: 1.55),
    ),
  );

  Widget _quote(CaveTokens t, CaveStrings s, Color fg, Color soft) =>
      CavePressable(
        onTap: onReplyTap,
        ink: fg,
        tilt: 0,
        child: Container(
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.fromLTRB(11, 7, 11, 8),
          decoration: BoxDecoration(
            color: mine ? t.onBubble.withValues(alpha: .12) : t.canvas,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Row(
            children: [
              Icon(LucideIcons.reply, size: 15, color: soft),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  message.replyText.isEmpty
                      ? s.messageDeleted
                      : message.replyText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: CaveType.caption.copyWith(color: fg),
                ),
              ),
            ],
          ),
        ),
      );

  Widget? _attachment(CaveTokens t, CaveStrings s, Color fg, Color soft) {
    if (message.sharedPostId != null) {
      return _file(LucideIcons.image, s.kindPost, s.openPost, fg, soft);
    }
    return switch (message.kind) {
      'voice' => VoiceStrip(
        voice: voice,
        message: message,
        fg: fg,
        soft: soft,
        onPlay: onPlay,
      ),
      'file' => _file(
        LucideIcons.file,
        message.fileName.isEmpty ? s.kindFile : message.fileName,
        s.saveFile,
        fg,
        soft,
      ),
      'video' => _file(
        LucideIcons.video,
        message.fileName.isEmpty ? s.kindVideo : message.fileName,
        s.saveFile,
        fg,
        soft,
      ),
      'location' => _file(
        LucideIcons.mapPin,
        s.kindLocation,
        s.openMap,
        fg,
        soft,
      ),
      _ => null,
    };
  }

  Widget _file(
    IconData icon,
    String title,
    String action,
    Color fg,
    Color soft,
  ) => Padding(
    padding: const EdgeInsets.fromLTRB(9, 6, 9, 2),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: fg, size: 24),
        const SizedBox(width: 11),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: CaveType.label.copyWith(color: fg),
              ),
              Text(action, style: CaveType.caption.copyWith(color: soft)),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _meta(CaveTokens t, CaveStrings s, Color soft) {
    final style = CaveType.micro.copyWith(color: soft);
    final m = message;
    final (icon, label) = switch (m.state) {
      MessageState.failed => (LucideIcons.circleAlert, s.messageFailed),
      MessageState.sending => (LucideIcons.clock, s.messageQueued),
      MessageState.read => (LucideIcons.checkCheck, s.messageRead),
      _ when delivered => (LucideIcons.checkCheck, s.messageDelivered),
      _ => (LucideIcons.check, s.messageSent),
    };
    final spell = m.failed || m.pending;
    return Padding(
      padding: const EdgeInsets.fromLTRB(9, 2, 9, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Flexible(
            child: Text(
              mine && spell
                  ? label
                  : m.editedAt > 0 && !m.deleted
                  ? '${s.messageEdited}  ${clockOf(m.createdAt)}'
                  : clockOf(m.createdAt),
              maxLines: 2,
              style: style,
            ),
          ),
          if (mine && !m.deleted) ...[
            const SizedBox(width: 5),
            Icon(
              icon,
              size: 14,
              color: m.state == MessageState.read
                  ? t.mint
                  : m.failed
                  ? t.amber
                  : soft,
              semanticLabel: spell ? null : label,
            ),
          ],
        ],
      ),
    );
  }

  Widget _reactions(
    CaveTokens t,
    CaveStrings s,
    Map<String, int> reactions,
  ) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 3, 8, 0),
    child: Wrap(
      spacing: 4,
      children: [
        for (final e in reactions.entries)
          Semantics(
            label: '${reactionLabel(s, e.key)}، ${e.value}',
            excludeSemantics: true,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: t.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: t.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(reactionIcon(e.key, on: true), size: 14, color: t.steel),
                  if (e.value > 1) ...[
                    const SizedBox(width: 4),
                    Text(
                      '${e.value}',
                      style: CaveType.micro.copyWith(color: t.ink),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

/// تشغيل ومدة. الأعمدة تتقدّم مع الصوت؛ شكلها زخرفي وليس قياسًا للتسجيل.
class VoiceStrip extends StatelessWidget {
  const VoiceStrip({
    super.key,
    required this.voice,
    required this.message,
    required this.fg,
    required this.soft,
    required this.onPlay,
  });
  final VoiceController voice;
  final Message message;
  final Color fg, soft;
  final VoidCallback onPlay;

  static const _bars = [7, 13, 20, 11, 24, 17, 9, 19, 26, 14, 8, 16, 22, 12];

  @override
  Widget build(BuildContext context) {
    final s = CaveStrings.of(context);
    return ListenableBuilder(
      listenable: voice,
      builder: (context, _) {
        final on = voice.playingId == message.id;
        final at = on ? voice.progress * _bars.length : 0;
        return Padding(
          padding: const EdgeInsets.fromLTRB(4, 2, 8, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CavePressable(
                onTap: onPlay,
                label: on ? s.stopVoice : s.playVoice,
                ink: fg,
                shape: const CircleBorder(),
                child: SizedBox.square(
                  dimension: 48,
                  child: Icon(
                    on ? LucideIcons.square : LucideIcons.play,
                    color: fg,
                    size: 22,
                  ),
                ),
              ),
              for (final (i, h) in _bars.indexed)
                Container(
                  width: 3,
                  height: h.toDouble(),
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  decoration: BoxDecoration(
                    color: i < at ? fg : soft.withValues(alpha: .6),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              const SizedBox(width: 10),
              Text(
                durationOf(message.durationMs),
                style: CaveType.caption.copyWith(color: fg),
              ),
            ],
          ),
        );
      },
    );
  }
}
