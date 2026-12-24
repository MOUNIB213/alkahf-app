import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/gen/strings.dart';

class ConversationItem {
  const ConversationItem({
    required this.title,
    required this.last,
    required this.time,
    this.avatar,
    this.unread = 0,
    this.online = false,
    this.typing = false,
    this.muted = false,
  });
  final String title, last, time;
  final ImageProvider? avatar;
  final int unread;
  final bool online, typing, muted;
}

class ConversationsScreen extends StatelessWidget {
  const ConversationsScreen({super.key, required this.items});
  final List<ConversationItem> items;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    return ColoredBox(
      color: t.surface,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(top: 10),
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 16, end: 4),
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
                    onTap: () {},
                  ),
                  LabeledIcon(
                    icon: LucideIcons.users,
                    label: s.newGroup,
                    onTap: () {},
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                style: CaveType.body.copyWith(color: t.ink, height: 1.4),
                decoration: InputDecoration(
                  hintText: s.searchChats,
                  prefixIcon: const Icon(LucideIcons.search, size: 20),
                ),
              ),
            ),
            for (final c in items) _row(context, t, s, c),
          ],
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    CaveTokens t,
    CaveStrings s,
    ConversationItem c,
  ) {
    final unread = c.unread > 0;
    return CavePressable(
      onTap: () {},
      onLongPress: () {},
      tilt: .012,
      shape: const RoundedRectangleBorder(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            CaveAvatar(
              name: c.title,
              image: c.avatar,
              size: 50,
              online: c.online,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          c.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: CaveType.title.copyWith(color: t.ink),
                        ),
                      ),
                      if (c.muted) ...[
                        const SizedBox(width: 6),
                        Icon(LucideIcons.bellOff, size: 14, color: t.inkMute),
                      ],
                    ],
                  ),
                  Text(
                    c.typing ? s.typing : c.last,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: CaveType.body.copyWith(
                      fontSize: 14.5,
                      height: 1.5,
                      color: c.typing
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
                  c.time,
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
                        c.unread,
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

enum Delivery { queued, sent, read }

class MessageItem {
  const MessageItem(
    this.text, {
    required this.time,
    this.mine = false,
    this.replyTo,
    this.replyText,
    this.image,
    this.voice,
    this.state = Delivery.read,
    this.first = true,
  });
  final String text, time;
  final bool mine;
  final String? replyTo, replyText;
  final ImageProvider? image;

  /// مدة الرسالة الصوتية إن كانت صوتية.
  final String? voice;
  final Delivery state;

  /// أول رسالة في سلسلة المرسل نفسه: لها الزاوية الحادة.
  final bool first;
}

class ChatScreen extends StatelessWidget {
  const ChatScreen({
    super.key,
    required this.name,
    required this.messages,
    this.avatar,
    this.online = false,
    this.draft = '',
  });
  final String name, draft;
  final ImageProvider? avatar;
  final bool online;
  final List<MessageItem> messages;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    return Scaffold(
      appBar: CaveTopBar(
        backLabel: s.back,
        onBack: () => Navigator.maybePop(context),
        title: Row(
          children: [
            CaveAvatar(name: name, image: avatar, size: 38, online: online),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: CaveType.title.copyWith(color: t.ink, height: 1.3),
                  ),
                  if (online)
                    Text(
                      s.online,
                      maxLines: 1,
                      style: CaveType.micro.copyWith(color: t.onTint),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          LabeledIcon(
            icon: LucideIcons.phone,
            label: s.voiceShort,
            width: 50,
            onTap: () {},
          ),
          LabeledIcon(
            icon: LucideIcons.video,
            label: s.videoShort,
            width: 50,
            onTap: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              reverse: true,
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              children: [
                for (final m in messages.reversed) _Bubble(m),
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: t.sunken,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      s.today,
                      style: CaveType.caption.copyWith(color: t.inkSoft),
                    ),
                  ),
                ),
              ],
            ),
          ),
          _Composer(draft: draft),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.m);
  final MessageItem m;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final bg = m.mine ? t.bubble : t.surface;
    final fg = m.mine ? t.onBubble : t.ink;
    final soft = m.mine ? t.bubbleMute : t.inkMute;
    const r = Radius.circular(20);
    return Align(
      // رسائلي في الجهة البعيدة عن بداية السطر، كما اعتدنا في التطبيقات العربية.
      alignment: m.mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        margin: EdgeInsets.only(top: m.first ? 10 : 3),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width.clamp(0, 520) * .78,
        ),
        padding: const EdgeInsets.fromLTRB(5, 5, 5, 7),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadiusDirectional.only(
            topStart: !m.mine && m.first ? const Radius.circular(5) : r,
            topEnd: m.mine && m.first ? const Radius.circular(5) : r,
            bottomStart: r,
            bottomEnd: r,
          ),
        ),
        child: IntrinsicWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (m.replyTo != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  padding: const EdgeInsets.fromLTRB(11, 6, 11, 7),
                  decoration: BoxDecoration(
                    color: m.mine
                        ? t.onBubble.withValues(alpha: .12)
                        : t.canvas,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.replyTo!,
                        style: CaveType.caption.copyWith(
                          color: fg,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        m.replyText!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: CaveType.caption.copyWith(color: soft),
                      ),
                    ],
                  ),
                ),
              if (m.image != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Image(image: m.image!, height: 132, fit: BoxFit.cover),
                ),
              if (m.voice != null) _voice(t, s, fg, soft),
              if (m.text.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(9, 4, 9, 0),
                  child: Text(
                    m.text,
                    style: CaveType.body.copyWith(color: fg, height: 1.55),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (m.mine && m.state == Delivery.queued)
                      Flexible(
                        child: Text(
                          s.messageQueued,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: CaveType.micro.copyWith(color: soft),
                        ),
                      )
                    else
                      Text(m.time, style: CaveType.micro.copyWith(color: soft)),
                    if (m.mine) ...[
                      const SizedBox(width: 5),
                      Icon(
                        switch (m.state) {
                          Delivery.queued => LucideIcons.clock,
                          Delivery.sent => LucideIcons.check,
                          Delivery.read => LucideIcons.checkCheck,
                        },
                        size: 14,
                        color: m.state == Delivery.read ? t.mint : soft,
                        semanticLabel: switch (m.state) {
                          Delivery.queued => null,
                          Delivery.sent => s.messageSent,
                          Delivery.read => s.messageRead,
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _voice(CaveTokens t, CaveStrings s, Color fg, Color soft) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 2, 8, 0),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CavePressable(
          onTap: () {},
          label: s.playVoice,
          ink: fg,
          shape: const CircleBorder(),
          child: SizedBox.square(
            dimension: 48,
            child: Icon(LucideIcons.play, color: fg, size: 22),
          ),
        ),
        for (final (i, h) in const [
          7, 13, 20, 11, 24, 17, 9, 19, 26, 14, 8, 16, 22, 12, 6, 10, //
        ].indexed)
          Container(
            width: 3,
            height: h.toDouble(),
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            decoration: BoxDecoration(
              color: i < 6 ? fg : soft.withValues(alpha: .6),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        const SizedBox(width: 10),
        Text(m.voice!, style: CaveType.caption.copyWith(color: fg)),
      ],
    ),
  );
}

class _Composer extends StatefulWidget {
  const _Composer({required this.draft});
  final String draft;

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  late final _text = TextEditingController(text: widget.draft);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        border: Border(top: BorderSide(color: t.line)),
      ),
      padding: const EdgeInsets.fromLTRB(6, 8, 8, 8),
      child: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: _text,
          builder: (context, _) {
            final writing = _text.text.trim().isNotEmpty;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                LabeledIcon(
                  icon: LucideIcons.paperclip,
                  label: s.attach,
                  width: 48,
                  color: t.inkSoft,
                  onTap: () {},
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: TextField(
                    controller: _text,
                    minLines: 1,
                    maxLines: 5,
                    style: CaveType.body.copyWith(color: t.ink, height: 1.4),
                    decoration: InputDecoration(hintText: s.messageHint),
                  ),
                ),
                const SizedBox(width: 8),
                // الأخضر هنا يعني شيئًا واحدًا: هذه الضغطة تُرسل.
                CavePressable(
                  onTap: () {},
                  label: writing ? s.sendMessage : s.recordVoice,
                  ink: writing ? t.onGo : t.ink,
                  child: AnimatedContainer(
                    duration: CaveMotion.off(context)
                        ? Duration.zero
                        : CaveMotion.press,
                    curve: CaveMotion.curve,
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: writing ? t.go : t.sunken,
                      borderRadius: BorderRadius.circular(CaveSpace.rControl),
                    ),
                    child: Icon(
                      writing ? LucideIcons.send : LucideIcons.mic,
                      size: 22,
                      color: writing ? t.onGo : t.ink,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
