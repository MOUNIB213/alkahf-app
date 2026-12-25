import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design/components.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/pressable.dart';
import '../../../core/design/tokens.dart';
import '../../../core/errors.dart';
import '../../../core/media.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/format.dart';
import '../../../core/ui/send_bar.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';
import '../../calls/presentation/call_screen.dart';
import '../../feed/presentation/album.dart';
import '../../people/presentation/report_sheet.dart';
import 'conversation_names.dart';
import 'conversations_screen.dart' show someoneTyping;
import 'message_bubble.dart';
import 'voice.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final _voice = VoiceController();
  final _jumpKey = GlobalKey();
  bool _busy = false, _far = false;
  Message? _replyTo;
  String? _highlight, _lastRead;
  int _pin = 0;
  DateTime _lastTyping = DateTime(0);

  String get _id => widget.id;
  String get _myId => ref.read(myIdProvider) ?? '';
  Conversation? get _conv => ref.read(conversationProvider(_id)).value;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    _scroll.dispose();
    _voice.dispose();
    super.dispose();
  }

  /// القائمة معكوسة: نهاية التمرير هي الأقدم.
  void _onScroll() {
    if (_scroll.position.extentAfter < 300) _older();
    final far = _scroll.offset > 700;
    if (far != _far) setState(() => _far = far);
  }

  bool _older() {
    final value = ref.read(messagesProvider(_id));
    final limit = ref.read(messageLimitProvider(_id));
    if (value.isLoading || (value.value?.length ?? 0) < limit) return false;
    ref.read(messageLimitProvider(_id).notifier).more();
    return true;
  }

  void _markRead(List<Message> messages) {
    final last = messages.where((m) => m.senderId != _myId).lastOrNull;
    if (last == null || last.id == _lastRead) return;
    _lastRead = last.id;
    ref
        .read(backendProvider)
        .markConversationRead(_id, visible: messages)
        .catchError((Object _) => _lastRead = null);
  }

  void _typed(String value) {
    // كتابة واحدة كل 3 ثوانٍ، لا مع كل حرف: الكتابات محسوبة من الحصة.
    final now = DateTime.now();
    if (value.isEmpty || now.difference(_lastTyping).inSeconds < 3) return;
    _lastTyping = now;
    ref.read(backendProvider).setTyping(_id, true).catchError((Object _) {});
  }

  bool _has(String id) =>
      ref.read(messagesProvider(_id)).value?.any((m) => m.id == id) ?? false;

  /// يحمّل الأقدم حتى تظهر الرسالة، ثم يصل إليها ويضيئها لحظة.
  Future<void> _jumpTo(String id) async {
    final s = CaveStrings.of(context);
    while (!_has(id)) {
      if (ref.read(messageLimitProvider(_id)) >= messageSearchDepth ||
          !_older()) {
        return showCaveToast(
          context,
          s.messageTooOld(messageSearchDepth),
          error: true,
        );
      }
      for (var i = 0; i < 50; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        if (!mounted) return;
        if (!ref.read(messagesProvider(_id)).isLoading) break;
      }
      if (ref.read(messagesProvider(_id)).isLoading) return;
    }
    if (!_scroll.hasClients) return;
    _scroll.jumpTo(0);
    setState(() => _highlight = id);
    while (mounted) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || !_scroll.hasClients) return;
      final target = _jumpKey.currentContext;
      if (target != null && target.mounted) {
        await Scrollable.ensureVisible(target, alignment: .5);
        break;
      }
      final p = _scroll.position;
      if (p.extentAfter <= 0) break;
      _scroll.jumpTo(
        (p.pixels + p.viewportDimension * .8).clamp(0, p.maxScrollExtent),
      );
    }
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted && _highlight == id) setState(() => _highlight = null);
  }

  Future<void> _send({
    String? imageB64,
    String kind = 'text',
    String? mediaB64,
    String fileName = '',
    int durationMs = 0,
    double? lat,
    double? lng,
  }) async {
    final typed = kind == 'text';
    final text = typed ? _text.text.trim() : '';
    if (_busy || (typed && text.isEmpty)) return;
    setState(() => _busy = true);
    final ok = await attempt(
      context,
      () => ref
          .read(backendProvider)
          .sendMessage(
            _id,
            text,
            imageB64: imageB64,
            kind: kind,
            mediaB64: mediaB64,
            fileName: fileName,
            durationMs: durationMs,
            lat: lat,
            lng: lng,
            replyTo: _replyTo,
          ),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!ok) return;
      // المرفق لا يمسح نصًا لم يُرسل بعد.
      if (typed) _text.clear();
      _replyTo = null;
    });
    if (ok && _scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _attach() async {
    final s = CaveStrings.of(context);
    final kind = await showCaveActions(
      context,
      [
        SheetAction('image', LucideIcons.image, s.attachPhoto),
        SheetAction('camera', LucideIcons.camera, s.attachCamera),
        SheetAction('video', LucideIcons.video, s.attachVideo),
        SheetAction('file', LucideIcons.file, s.attachFile),
        SheetAction('location', LucideIcons.mapPin, s.attachLocation),
      ],
      header: Builder(
        builder: (context) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
          child: Text(
            s.attachLimit,
            style: CaveType.caption.copyWith(color: context.cave.inkSoft),
          ),
        ),
      ),
    );
    if (kind == null || !mounted) return;
    await attempt(context, () => _attachKind(kind));
  }

  Future<void> _attachKind(String kind) async {
    switch (kind) {
      case 'image' || 'camera':
        final b64 = await pickImageB64(camera: kind == 'camera');
        if (b64 != null) await _send(imageB64: b64, kind: 'image');
      case 'video' || 'file':
        final file = await FilePicker.pickFile(
          type: kind == 'video' ? FileType.video : FileType.any,
        );
        if (file == null) return;
        // قبل القراءة: ملف بمئات الميغابايت يُسقط التطبيق إن حُمّل كاملًا.
        if ((await file.length() ?? 0) > 500 * 1024) throw CaveError.fileTooBig;
        await _send(
          kind: kind,
          mediaB64: base64Encode(await file.readAsBytes()),
          fileName: file.name,
        );
      case 'location':
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever ||
            !await Geolocator.isLocationServiceEnabled()) {
          throw CaveError.locationDenied;
        }
        final at = await Geolocator.getCurrentPosition();
        await _send(kind: 'location', lat: at.latitude, lng: at.longitude);
    }
  }

  Future<void> _stopRecording({required bool send}) =>
      attempt(context, () async {
        final v = await _voice.stop(keep: send);
        if (v != null && v.ms >= 500) {
          await _send(kind: 'voice', mediaB64: v.b64, durationMs: v.ms);
        }
      });

  void _open(Message m) => attempt(context, () async {
    if (m.failed) return _failedMenu(m);
    if (m.sharedPostId != null) {
      return unawaited(context.push(Routes.postAt(m.sharedPostId!)));
    }
    switch (m.kind) {
      case 'image':
        final image = b64Image(m.imageB64);
        if (image != null) await openImage(context, image);
      case 'location':
        final at = '${m.lat},${m.lng}';
        if (!await launchUrl(Uri.parse('geo:$at?q=$at'))) {
          throw CaveError.openFailed;
        }
      case 'file' || 'video':
        final saved = await saveB64File(
          m.mediaB64,
          m.fileName.isEmpty
              ? 'alkahf-${m.id}${m.kind == 'video' ? '.mp4' : ''}'
              : m.fileName,
        );
        if (saved && mounted) {
          showCaveToast(context, CaveStrings.of(context).fileSaved);
        }
    }
  });

  bool _opens(Message m) =>
      m.failed ||
      (!m.deleted &&
          (m.sharedPostId != null ||
              const ['image', 'location', 'file', 'video'].contains(m.kind)));

  Future<void> _failedMenu(Message m) async {
    final s = CaveStrings.of(context);
    final b = ref.read(backendProvider);
    final action = await showCaveActions(context, [
      SheetAction('retry', LucideIcons.refreshCw, s.messageRetry),
      SheetAction(
        'discard',
        LucideIcons.trash2,
        s.messageDiscard,
        danger: true,
      ),
    ]);
    if (action == 'discard') b.discardFailedMessage(_id, m.id);
    if (action == 'retry') await b.retryMessage(_id, m);
  }

  void _reply(Message m) {
    setState(() => _replyTo = m);
    _focus.requestFocus();
  }

  Future<void> _menu(Message m) async {
    if (m.failed) {
      await attempt(context, () => _failedMenu(m));
      return;
    }
    final s = CaveStrings.of(context);
    final b = ref.read(backendProvider);
    final conv = _conv;
    final mine = m.senderId == _myId;
    final groupAdmin =
        (conv?.isGroup ?? false) && conv!.adminIds.contains(_myId);
    final pinned = conv?.pinnedIds.contains(m.id) ?? false;
    final canPin =
        conv != null && (!conv.isGroup || groupAdmin) && (pinned || !m.deleted);
    final action = await showCaveActions<String>(
      context,
      [
        if (!m.deleted) SheetAction('reply', LucideIcons.reply, s.messageReply),
        if (m.text.isNotEmpty && !m.deleted)
          SheetAction('copy', LucideIcons.copy, s.messageCopy),
        if (mine && m.kind == 'text' && m.sharedPostId == null && !m.deleted)
          SheetAction('edit', LucideIcons.pencil, s.edit),
        if (canPin)
          SheetAction(
            'pin',
            pinned ? LucideIcons.pinOff : LucideIcons.pin,
            pinned ? s.messageUnpin : s.messagePin,
          ),
        if (!mine && !m.deleted)
          SheetAction('report', LucideIcons.flag, s.report),
        if ((mine || groupAdmin) && !m.deleted)
          SheetAction(
            'delete',
            LucideIcons.trash2,
            s.messageDeleteAll,
            danger: true,
          ),
      ],
      header: m.deleted
          ? null
          : Builder(
              builder: (context) => Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
                child: ReactionBar(
                  current: m.reactions[_myId],
                  onPick: (k) => Navigator.pop(context, 'react:$k'),
                ),
              ),
            ),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case 'reply':
        _reply(m);
      case 'copy':
        await Clipboard.setData(ClipboardData(text: m.text));
        if (mounted) showCaveToast(context, s.copied);
      case 'pin':
        await attempt(context, () => b.togglePinMessage(conv!, m));
      case 'report':
        await showReportSheet(
          context,
          kind: 'message',
          targetId: m.id,
          targetPath: 'conversations/$_id/messages/${m.id}',
          authorId: m.senderId,
          authorName:
              ref.read(memberProvider(m.senderId))?.name ?? m.senderName,
          excerpt: messagePreviewOf(s, m),
        );
      case 'delete':
        final ok = await confirmCave(
          context,
          title: s.messageDeleteTitle,
          body: s.messageDeleteBody,
          action: s.delete,
        );
        if (ok && mounted) {
          await attempt(context, () => b.deleteMessage(_id, m));
        }
      case 'edit':
        final text = await askCave(
          context,
          title: s.messageEditTitle,
          action: s.save,
          initial: m.text,
          maxLength: 4000,
          maxLines: 6,
        );
        if (text != null && text != m.text && mounted) {
          await attempt(context, () => b.editMessage(_id, m, text));
        }
      default:
        await attempt(
          context,
          () => b.reactMessage(_id, m, action.substring('react:'.length)),
        );
    }
  }

  Future<void> _search() async {
    final id = await showCaveSheet<String>(
      context,
      (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .85,
        child: _SearchSheet(_id),
      ),
    );
    if (id != null && mounted) await _jumpTo(id);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final value = ref.watch(conversationProvider(_id));
    final conv = value.value;
    final me = ref.watch(meProvider);
    if (conv == null) {
      return CavePage(
        title: s.messagesTitle,
        body: value.hasValue
            // أُخرج من المجموعة أو غادرها، أو لم تصل الوثيقة الجديدة بعد.
            ? CaveEmpty(
                icon: LucideIcons.messageCircleOff,
                title: s.errNotMember,
                body: s.chatsEmptyBody,
              )
            : CaveAsync(
                value: value,
                onRetry: () => ref.invalidate(conversationsProvider),
                builder: (_) => const SizedBox.shrink(),
              ),
      );
    }
    final other = conv.isGroup ? null : conv.otherId(me?.id ?? '');
    final blocked = other != null && (me?.blockedIds.contains(other) ?? false);
    return Scaffold(
      appBar: _header(t, s, conv, other, blocked),
      floatingActionButton: _far
          ? CavePressable(
              onTap: () => _scroll.jumpTo(0),
              label: s.messageJump,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: t.surface,
                  borderRadius: BorderRadius.circular(CaveSpace.rControl),
                  border: Border.all(color: t.lineStrong),
                ),
                child: Icon(LucideIcons.arrowDown, color: t.ink),
              ),
            )
          : null,
      body: Column(
        children: [
          if (conv.pinnedIds.isNotEmpty) _pinnedBar(t, s, conv),
          Expanded(child: _messages(t, s, conv)),
          if (someoneTyping(conv, me?.id))
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  s.typing,
                  style: CaveType.caption.copyWith(color: t.onTint),
                ),
              ),
            ),
        ],
      ),
      // في موضع الشريط السفلي: رسائل الخطأ تظهر فوقه ولا تغطي زر الإرسال.
      bottomNavigationBar: blocked
          ? SendBarFrame(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: BalancedText(
                  s.blockedComposer,
                  style: CaveType.body.copyWith(color: t.inkSoft, fontSize: 15),
                ),
              ),
            )
          : _composer(t, s, conv),
    );
  }

  PreferredSizeWidget _header(
    CaveTokens t,
    CaveStrings s,
    Conversation conv,
    String? otherId,
    bool blocked,
  ) {
    final other = otherId == null ? null : ref.watch(memberProvider(otherId));
    final online = other?.isOnline ?? false;
    return CaveTopBar(
      backLabel: s.back,
      onBack: () => Navigator.maybePop(context),
      title: CavePressable(
        onTap: () => context.push(
          otherId == null ? Routes.group(_id) : Routes.friend(otherId),
        ),
        tilt: .01,
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              ConversationAvatar(conv, size: 38),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      conversationName(ref, s, conv),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: CaveType.title.copyWith(color: t.ink, height: 1.3),
                    ),
                    if (conv.isGroup || other != null)
                      Text(
                        conv.isGroup
                            ? s.membersCount(conv.members.length)
                            : presenceOf(s, other!),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: CaveType.micro.copyWith(
                          color: online ? t.onTint : t.inkMute,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        // المكالمة بين اثنين فقط؛ الجماعية تحتاج خادمًا غير موجود.
        if (otherId != null && !blocked) ...[
          LabeledIcon(
            icon: LucideIcons.phone,
            label: s.voiceShort,
            width: 48,
            onTap: () => startCall(context, ref, otherId, video: false),
          ),
          LabeledIcon(
            icon: LucideIcons.video,
            label: s.videoShort,
            width: 48,
            onTap: () => startCall(context, ref, otherId, video: true),
          ),
        ],
        LabeledIcon(
          icon: LucideIcons.search,
          label: s.search,
          width: 48,
          onTap: _search,
        ),
      ],
    );
  }

  Widget _pinnedBar(CaveTokens t, CaveStrings s, Conversation conv) {
    final pins = conv.pinnedIds;
    // الأحدث تثبيتًا أولًا، وكل ضغطة تنتقل إلى التي قبلها.
    final id = pins[pins.length - 1 - _pin % pins.length];
    final m = ref.watch(messageProvider((conversation: _id, id: id))).value;
    return CavePressable(
      onTap: () async {
        await _jumpTo(id);
        if (mounted) setState(() => _pin++);
      },
      tilt: 0,
      shape: const RoundedRectangleBorder(),
      child: Container(
        color: t.amberTint,
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            Icon(LucideIcons.pin, size: 17, color: t.amberInk),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                m == null ? s.messagePinnedBar : messagePreviewOf(s, m),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: CaveType.label.copyWith(color: t.amberInk),
              ),
            ),
            if (pins.length > 1)
              Text(
                '${_pin % pins.length + 1}/${pins.length}',
                style: CaveType.caption.copyWith(color: t.amberInk),
              ),
          ],
        ),
      ),
    );
  }

  Widget _messages(CaveTokens t, CaveStrings s, Conversation conv) => CaveAsync(
    value: ref.watch(messagesProvider(_id)),
    onRetry: () => ref.invalidate(messagesProvider(_id)),
    errorTitle: s.chatErrorTitle,
    loading: const _MessageBones(),
    builder: (messages) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _markRead(messages);
      });
      if (messages.isEmpty) {
        return CaveEmpty(
          icon: LucideIcons.hand,
          title: s.chatEmptyTitle,
          body: s.chatEmptyBody,
        );
      }
      return ListView.builder(
        controller: _scroll,
        reverse: true,
        padding: const EdgeInsets.all(12),
        itemCount: messages.length,
        itemBuilder: (context, i) {
          final at = messages.length - 1 - i;
          final m = messages[at];
          final before = at > 0 ? messages[at - 1] : null;
          final newDay =
              before == null ||
              daysAgo(before.createdAt) != daysAgo(m.createdAt);
          final mine = m.senderId == _myId;
          return Column(
            key: m.id == _highlight ? _jumpKey : ValueKey(m.id),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (newDay) _DayChip(dayOf(s, m.createdAt)),
              _SwipeToReply(
                onReply: m.failed || m.deleted ? null : () => _reply(m),
                child: MessageBubble(
                  message: m,
                  mine: mine,
                  first: newDay || before.senderId != m.senderId,
                  showSender: conv.isGroup && !mine,
                  delivered: conv.deliveredToAll(m),
                  highlighted: m.id == _highlight,
                  voice: _voice,
                  onMenu: () => _menu(m),
                  onOpen: _opens(m) ? () => _open(m) : null,
                  onPlay: () => attempt(context, () => _voice.toggle(m)),
                  onReplyTap: () => _jumpTo(m.replyToId!),
                ),
              ),
            ],
          );
        },
      );
    },
  );

  Widget _composer(CaveTokens t, CaveStrings s, Conversation conv) =>
      ListenableBuilder(
        listenable: _voice,
        builder: (context, _) {
          if (_voice.recording) return _recordBar(t, s);
          final reply = _replyTo;
          return SendBar(
            controller: _text,
            focus: _focus,
            hint: s.messageHint,
            busy: _busy,
            onChanged: _typed,
            onSend: _send,
            onRecord: () => attempt(context, _voice.start),
            leading: LabeledIcon(
              icon: LucideIcons.paperclip,
              label: s.attach,
              width: 48,
              color: t.inkSoft,
              onTap: _busy ? null : _attach,
            ),
            above: reply == null
                ? null
                : ReplyStrip(
                    title: s.replyingTo(
                      reply.senderId == _myId
                          ? s.adminYou
                          : ref.read(memberProvider(reply.senderId))?.name ??
                                reply.senderName,
                    ),
                    body: messagePreviewOf(s, reply),
                    onCancel: () => setState(() => _replyTo = null),
                  ),
          );
        },
      );

  Widget _recordBar(CaveTokens t, CaveStrings s) => SendBarFrame(
    child: Row(
      children: [
        LabeledIcon(
          icon: LucideIcons.trash2,
          label: s.cancel,
          width: 52,
          color: t.stopInk,
          onTap: () => _stopRecording(send: false),
        ),
        const SizedBox(width: 10),
        Icon(LucideIcons.mic, size: 20, color: t.stopInk),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            s.recording(durationOf(_voice.elapsed.inMilliseconds)),
            style: CaveType.body.copyWith(color: t.ink),
          ),
        ),
        SendButton(
          icon: LucideIcons.send,
          label: s.recordSend,
          onTap: () => _stopRecording(send: true),
        ),
      ],
    ),
  );
}

class _DayChip extends StatelessWidget {
  const _DayChip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 14, bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: t.sunken,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text, style: CaveType.caption.copyWith(color: t.inkSoft)),
      ),
    );
  }
}

/// سحب أفقي للرد؛ الفعل نفسه موجود في قائمة الرسالة لمن لا يسحب.
class _SwipeToReply extends StatefulWidget {
  const _SwipeToReply({required this.child, required this.onReply});
  final Widget child;
  final VoidCallback? onReply;

  @override
  State<_SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<_SwipeToReply> {
  double _dx = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.onReply == null) return widget.child;
    return GestureDetector(
      onHorizontalDragUpdate: (d) {
        final next = (_dx + d.delta.dx).clamp(-72.0, 72.0);
        if (next.abs() >= 56 && _dx.abs() < 56) HapticFeedback.lightImpact();
        setState(() => _dx = next);
      },
      onHorizontalDragCancel: () => setState(() => _dx = 0),
      onHorizontalDragEnd: (_) {
        if (_dx.abs() >= 56) widget.onReply!();
        setState(() => _dx = 0);
      },
      child: AnimatedContainer(
        duration: _dx != 0 || CaveMotion.off(context)
            ? Duration.zero
            : CaveMotion.press,
        curve: CaveMotion.curve,
        transform: Matrix4.translationValues(_dx, 0, 0),
        child: widget.child,
      ),
    );
  }
}

class _MessageBones extends StatelessWidget {
  const _MessageBones();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(14),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        for (final (mine, w) in const [
          (false, 190.0),
          (true, 150.0),
          (true, 210.0),
          (false, 130.0),
        ])
          Align(
            alignment: mine
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Bone(width: w, height: 46),
            ),
          ),
      ],
    ),
  );
}

class _SearchSheet extends ConsumerStatefulWidget {
  const _SearchSheet(this.conversationId);
  final String conversationId;

  @override
  ConsumerState<_SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends ConsumerState<_SearchSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final people = ref.watch(memberMapProvider);
    final provider = deepMessagesProvider(widget.conversationId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
          child: TextField(
            autofocus: true,
            onChanged: (v) => setState(() => _query = v.trim()),
            decoration: InputDecoration(
              hintText: s.chatSearch,
              prefixIcon: const Icon(LucideIcons.search, size: 20),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            s.chatSearchNote(messageSearchDepth),
            style: CaveType.caption.copyWith(color: t.inkMute),
          ),
        ),
        Expanded(
          child: CaveAsync(
            value: ref.watch(provider),
            onRetry: () => ref.invalidate(provider),
            builder: (all) {
              if (_query.isEmpty) return const SizedBox.shrink();
              final hits = [
                for (final m in all.reversed)
                  if (!m.deleted &&
                      (m.text.contains(_query) || m.fileName.contains(_query)))
                    m,
              ];
              if (hits.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(28),
                  child: BalancedText(
                    s.chatSearchEmpty(_query),
                    style: CaveType.body.copyWith(color: t.inkSoft),
                  ),
                );
              }
              return ListView(
                children: [
                  for (final m in hits)
                    CaveRow(
                      leading: MemberAvatar(
                        id: m.senderId,
                        name: m.senderName,
                        size: 36,
                      ),
                      title: messagePreviewOf(s, m),
                      subtitle:
                          '${people[m.senderId]?.name ?? m.senderName}، '
                          '${agoOf(s, m.createdAt)}',
                      onTap: () => Navigator.pop(context, m.id),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
