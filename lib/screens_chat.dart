import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'call_service.dart';
import 'models.dart';
import 'screens_extra.dart';
import 'theme.dart';
import 'pickers.dart';
import 'screens_group.dart';
import 'screens_posts.dart';
import 'ui.dart';

/// قائمة المحادثات لحظيًا مع عدّاد غير المقروء وحالة الاتصال.
class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;

  Future<void> _join(BuildContext context) async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _JoinDialog(),
    );
    if (code == null || !context.mounted) return;
    try {
      final id = await backend.joinGroup(code);
      if (!context.mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ChatScreen(
            backend: backend,
            me: me,
            // العنوان والصورة يأتيان من المحادثة نفسها فور وصولها.
            other: CaveUser(id: id, name: 'مجموعة', email: ''),
            conversationId: id,
            isGroup: true,
          ),
        ),
      );
    } catch (e) {
      if (context.mounted) showCaveError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (backend.isLocal) {
      return Scaffold(
        appBar: AppBar(title: const Text('الرسائل')),
        body: const EmptyState(
          icon: LucideIcons.messagesSquare,
          title: 'الرسائل تحتاج ربط Firebase',
          subtitle: 'أنت الآن في وضع التجربة المحلي. بعد إعداد Firebase في SETUP.md ستصل رسائل أصدقائك هنا لحظيًا.',
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('الرسائل'),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.users),
            tooltip: 'الأصدقاء',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => FriendsScreen(backend: backend, me: me),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(LucideIcons.userPlus),
            tooltip: 'انضمام إلى مجموعة برمز',
            onPressed: () => _join(context),
          ),
          IconButton(
            icon: const Icon(LucideIcons.messageCirclePlus),
            tooltip: 'مجموعة جديدة',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CreateGroupScreen(backend: backend, me: me),
              ),
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<Conversation>>(
        stream: backend.conversations(),
        builder: (context, convSnap) {
          final convs = convSnap.data ?? [];
          return StreamBuilder<List<CaveUser>>(
            stream: backend.users(),
            builder: (context, userSnap) {
              final users = {
                for (final u in userSnap.data ?? <CaveUser>[]) u.id: u,
              };
              if (convs.isEmpty) {
                return const EmptyState(
                  icon: LucideIcons.messagesSquare,
                  title: 'لا محادثات بعد',
                  subtitle: 'افتح تبويب الأصدقاء وابدأ محادثة بضغطة',
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(14),
                itemCount: convs.length,
                itemBuilder: (context, i) {
                  final conv = convs[i];
                  final other = users[conv.otherId(me.id)];
                  final displayName = conv.isGroup
                      ? conv.title
                      : (other?.name ?? 'صديق الكهف');
                  final unread = conv.unread[me.id] ?? 0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        leading: CaveAvatar(
                          name: displayName,
                          avatarB64: conv.isGroup
                              ? conv.avatarB64
                              : other?.avatarB64,
                          online: !conv.isGroup && (other?.isOnline ?? false),
                        ),
                        title: Text(
                          displayName,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          conv.lastText.isEmpty
                              ? 'ابدأ الكلام…'
                              : conv.lastText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: unread > 0
                                ? FontWeight.w800
                                : FontWeight.w400,
                            color: unread > 0
                                ? CaveColors.ink
                                : CaveColors.muted,
                          ),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (conv.mutedBy.contains(me.id))
                              const Icon(
                                LucideIcons.bellOff,
                                size: 14,
                                color: CaveColors.muted,
                                semanticLabel: 'مكتومة',
                              ),
                            Text(
                              timeAgo(conv.lastAt),
                              style: const TextStyle(
                                fontSize: 11,
                                color: CaveColors.muted,
                              ),
                            ),
                            if (unread > 0)
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: CaveColors.primary,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '$unread',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        onTap: (!conv.isGroup && other == null)
                            ? null
                            : () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ChatScreen(
                                    backend: backend,
                                    me: me,
                                    other: conv.isGroup
                                        ? CaveUser(
                                            id: conv.id,
                                            name: conv.title,
                                            email: '',
                                          )
                                        : other!,
                                    conversationId: conv.id,
                                    isGroup: conv.isGroup,
                                  ),
                                ),
                              ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

String messageStateLabel(MessageState s) => switch (s) {
  MessageState.sending => 'جارٍ الإرسال…',
  MessageState.sent => 'أُرسلت ✓',
  MessageState.delivered => 'وصلت ✓✓',
  MessageState.read => 'قُرئت ✓✓',
  MessageState.failed => 'فشل الإرسال — اضغط للمحاولة',
};

class _JoinDialog extends StatefulWidget {
  const _JoinDialog();
  @override
  State<_JoinDialog> createState() => _JoinDialogState();
}

class _JoinDialogState extends State<_JoinDialog> {
  final _code = TextEditingController();
  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('الانضمام إلى مجموعة'),
    content: TextField(
      controller: _code,
      autofocus: true,
      textDirection: TextDirection.ltr,
      decoration: const InputDecoration(hintText: 'الصق رمز المجموعة'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('إلغاء'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _code.text),
        child: const Text('انضم'),
      ),
    ],
  );
}

/// «وصلت»: مرسلة لم تُقرأ بعد، لكن تطبيق الطرف الآخر استلمها.
MessageState deliveryState(Message m, Conversation? conv) =>
    m.state == MessageState.sent && (conv?.deliveredToAll(m) ?? false)
    ? MessageState.delivered
    : m.state;

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.backend,
    required this.me,
    required this.other,
    required this.conversationId,
    this.isGroup = false,
  });
  final CaveBackend backend;
  final CaveUser me;
  final CaveUser other;
  final String conversationId;
  final bool isGroup;
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  bool _busy = false;
  Message? _replyTo;
  final _recorder = AudioRecorder();
  bool _recording = false;
  DateTime? _recordStart;

  @override
  void initState() {
    super.initState();
    _convSub = widget.backend.conversations().listen((all) {
      _conv.value = all.where((c) => c.id == widget.conversationId).firstOrNull;
    }, onError: (Object _) {});
    _scroll.addListener(_onScroll);
    _playerDone = _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingId = null);
    });
  }

  static const _page = 40;
  int _limit = _page;
  int _loaded = 0;
  Set<String> _loadedIds = const {};

  /// المحادثة الحية: العنوان والتثبيت والوصول والكتابة، دون إعادة بناء الرسائل.
  final _conv = ValueNotifier<Conversation?>(null);
  StreamSubscription<List<Conversation>>? _convSub;
  final _jumpKey = GlobalKey();
  String? _highlight;
  int _pinIndex = 0;
  String? _lastRead;
  DateTime _lastTyping = DateTime(0);
  final _player = AudioPlayer();
  StreamSubscription<void>? _playerDone;
  String? _playingId;

  /// القائمة معكوسة: نهاية التمرير هي الرسائل الأقدم.
  void _onScroll() {
    if (_scroll.position.extentAfter < 300 && _loaded >= _limit) {
      setState(() => _limit += _page);
    }
  }

  /// أبعد ما يُبحث فيه: الصور داخل الرسائل، فتحميل أكثر يرهق الهاتف والحصة.
  static const _searchDepth = 300;

  /// يحمّل الأقدم حتى تظهر الرسالة، ثم يمرّر إليها ويميّزها.
  Future<void> _jumpTo(String id) async {
    while (!_loadedIds.contains(id)) {
      if (_loaded < _limit || _limit >= _searchDepth) {
        showCaveError(context, 'الرسالة أقدم من آخر $_searchDepth رسالة');
        return;
      }
      setState(() => _limit += _page);
      final before = _loaded;
      for (var i = 0; i < 50 && _loaded == before; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        if (!mounted) return;
      }
      if (_loaded == before) break;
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

  Future<void> _search() async {
    final id = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => ChatSearchScreen(
          backend: widget.backend,
          conversationId: widget.conversationId,
          depth: _searchDepth,
        ),
      ),
    );
    if (id != null && mounted) await _jumpTo(id);
  }

  Widget _pinnedBar() => ValueListenableBuilder<Conversation?>(
    valueListenable: _conv,
    builder: (context, conv, _) {
      final pins = conv?.pinnedIds ?? const <String>[];
      if (pins.isEmpty) return const SizedBox.shrink();
      // الأحدث تثبيتًا أولًا، وكل لمسة تنتقل إلى التي قبلها.
      final id = pins[pins.length - 1 - _pinIndex % pins.length];
      return StreamBuilder<Message?>(
        key: ValueKey(id),
        stream: widget.backend.message(widget.conversationId, id),
        builder: (context, snap) => ListTile(
          dense: true,
          tileColor: CaveColors.primary.withValues(alpha: .08),
          leading: const Icon(
            LucideIcons.pin,
            size: 18,
            color: CaveColors.primary,
          ),
          title: Text(
            snap.data == null ? 'رسالة مثبتة' : messagePreview(snap.data!),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: pins.length > 1
              ? Text('${_pinIndex % pins.length + 1}/${pins.length}')
              : null,
          onTap: () async {
            await _jumpTo(id);
            if (mounted) setState(() => _pinIndex++);
          },
        ),
      );
    },
  );

  void _openInfo() => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => widget.isGroup
          ? GroupInfoScreen(
              backend: widget.backend,
              me: widget.me,
              conversationId: widget.conversationId,
            )
          : FriendProfileScreen(
              backend: widget.backend,
              me: widget.me,
              friend: widget.other,
            ),
    ),
  );

  void _markRead(List<Message> messages) {
    final last = messages.where((m) => m.senderId != widget.me.id).lastOrNull;
    if (last == null || last.id == _lastRead) return;
    _lastRead = last.id;
    widget.backend
        .markConversationRead(widget.conversationId, visible: messages)
        .catchError((Object _) => _lastRead = null);
  }

  void _typed(String value) {
    // كتابة واحدة كل 3 ثوانٍ بدل كتابة في Firestore مع كل حرف.
    final now = DateTime.now();
    if (value.isNotEmpty && now.difference(_lastTyping).inSeconds >= 3) {
      _lastTyping = now;
      widget.backend
          .setTyping(widget.conversationId, true)
          .catchError((Object _) {});
    }
  }

  Future<void> _togglePlay(Message m) async {
    try {
      if (_playingId == m.id) {
        await _player.stop();
        if (mounted) setState(() => _playingId = null);
        return;
      }
      final bytes = b64Bytes(m.mediaB64);
      if (bytes == null) return;
      await _player.stop();
      await _player.play(BytesSource(bytes));
      if (mounted) setState(() => _playingId = m.id);
    } catch (e) {
      if (mounted) showCaveError(context, e);
    }
  }

  /// يحفظ الملف حيث يختار المستخدم، فيفتحه بأي تطبيق على جهازه.
  Future<void> _saveMedia(Message m) async {
    final bytes = b64Bytes(m.mediaB64);
    if (bytes == null) return;
    try {
      final path = await FilePicker.saveFile(
        fileName: m.fileName.isEmpty
            ? 'alkahf-${m.id}${m.kind == 'video' ? '.mp4' : ''}'
            : m.fileName,
        bytes: bytes,
      );
      if (path != null && mounted) showCaveOk(context, 'حُفظ الملف');
    } catch (e) {
      if (mounted) showCaveError(context, e);
    }
  }

  Future<void> _failedMenu(Message m) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.refreshCw),
              title: const Text('إعادة الإرسال'),
              onTap: () => Navigator.pop(context, 'retry'),
            ),
            ListTile(
              leading: const Icon(LucideIcons.trash2, color: CaveColors.danger),
              title: const Text('حذف من هذا الجهاز'),
              onTap: () => Navigator.pop(context, 'discard'),
            ),
          ],
        ),
      ),
    );
    if (action == 'discard') {
      widget.backend.discardFailedMessage(widget.conversationId, m.id);
    } else if (action == 'retry') {
      try {
        await widget.backend.retryMessage(widget.conversationId, m);
      } catch (e) {
        if (mounted) showCaveError(context, e);
      }
    }
  }

  @override
  void dispose() {
    _convSub?.cancel();
    _conv.dispose();
    _controller.dispose();
    _scroll.dispose();
    _playerDone?.cancel();
    _player.dispose();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _send({
    String? imageB64,
    String kind = 'text',
    String? mediaB64,
    String? textOverride,
    String fileName = '',
    int durationMs = 0,
    double? lat,
    double? lng,
  }) async {
    final text = textOverride ?? _controller.text.trim();
    if ((text.isEmpty && imageB64 == null && mediaB64 == null && lat == null) ||
        _busy)
      return;
    if (widget.me.blockedIds.contains(widget.other.id)) {
      showCaveError(context, 'حظرت هذا المستخدم؛ ألغِ الحظر للإرسال');
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.backend.sendMessage(
        widget.conversationId,
        text,
        imageB64: imageB64,
        kind: kind,
        mediaB64: mediaB64,
        fileName: fileName,
        durationMs: durationMs,
        lat: lat,
        lng: lng,
        replyTo: _replyTo,
      );
      // الصورة أو الملف لا يمسحان نصًا لم يُرسل بعد.
      if (textOverride == null) _controller.clear();
      _replyTo = null;
      if (_scroll.hasClients) _scroll.jumpTo(0);
    } catch (e) {
      if (mounted) showCaveError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _messageMenu(Message m, bool mine) async {
    if (m.failed) return _failedMenu(m);
    final conv = _conv.value;
    final groupAdmin =
        widget.isGroup && (conv?.adminIds.contains(widget.me.id) ?? false);
    final pinned = conv?.pinnedIds.contains(m.id) ?? false;
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final e in caveReactions)
                  IconButton(
                    icon: Text(e, style: const TextStyle(fontSize: 24)),
                    onPressed: () => Navigator.pop(context, 'react:$e'),
                  ),
              ],
            ),
            ListTile(
              leading: const Icon(LucideIcons.reply),
              title: const Text('رد'),
              onTap: () => Navigator.pop(context, 'reply'),
            ),
            if (mine && m.kind == 'text' && !m.deleted)
              ListTile(
                leading: const Icon(LucideIcons.pencil),
                title: const Text('تعديل'),
                onTap: () => Navigator.pop(context, 'edit'),
              ),
            if (conv != null &&
                (!widget.isGroup || groupAdmin) &&
                (pinned || !m.deleted))
              ListTile(
                leading: Icon(pinned ? LucideIcons.pinOff : LucideIcons.pin),
                title: Text(pinned ? 'إلغاء التثبيت' : 'تثبيت'),
                onTap: () => Navigator.pop(context, 'pin'),
              ),
            if (!mine && !m.deleted)
              ListTile(
                leading: const Icon(LucideIcons.flag),
                title: const Text('إبلاغ'),
                onTap: () => Navigator.pop(context, 'report'),
              ),
            if ((mine || groupAdmin) && !m.deleted)
              ListTile(
                leading: const Icon(
                  LucideIcons.trash2,
                  color: CaveColors.danger,
                ),
                title: const Text('حذف للجميع'),
                onTap: () => Navigator.pop(context, 'delete'),
              ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    try {
      if (action.startsWith('react:')) {
        await widget.backend.reactMessage(
          widget.conversationId,
          m,
          action.substring(6),
        );
      } else if (action == 'reply') {
        setState(() => _replyTo = m);
      } else if (action == 'pin') {
        await widget.backend.togglePinMessage(conv!, m);
      } else if (action == 'report') {
        await showReportSheet(
          context,
          widget.backend,
          kind: 'message',
          targetId: m.id,
          targetPath: 'conversations/${widget.conversationId}/messages/${m.id}',
          authorId: m.senderId,
          authorName: widget.isGroup ? m.senderName : widget.other.name,
          excerpt: messagePreview(m),
        );
      } else if (action == 'delete') {
        await widget.backend.deleteMessage(widget.conversationId, m);
      } else if (action == 'edit') {
        final c = TextEditingController(text: m.text);
        final ok = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('تعديل الرسالة'),
            content: TextField(controller: c, autofocus: true),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('حفظ'),
              ),
            ],
          ),
        );
        if (ok == true) {
          await widget.backend.editMessage(widget.conversationId, m, c.text);
        }
      }
    } catch (e) {
      if (mounted) showCaveError(context, e);
    }
  }

  void _startCall(bool video) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CallScreen(
          backend: widget.backend,
          other: widget.other,
          video: video,
          outgoing: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: ValueListenableBuilder<Conversation?>(
          valueListenable: _conv,
          builder: (context, conv, _) {
            final name = widget.isGroup && (conv?.title.isNotEmpty ?? false)
                ? conv!.title
                : widget.other.name;
            return InkWell(
              onTap: _openInfo,
              child: Row(
                children: [
                  CaveAvatar(
                    name: name,
                    avatarB64: widget.isGroup
                        ? conv?.avatarB64
                        : widget.other.avatarB64,
                    radius: 19,
                    online: widget.other.isOnline,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          widget.isGroup
                              ? membersLabel(conv?.members.length ?? 0)
                              : widget.other.isOnline
                              ? 'متصل الآن'
                              : 'غير متصل',
                          style: TextStyle(
                            fontSize: 12,
                            color: !widget.isGroup && widget.other.isOnline
                                ? CaveColors.confirm
                                : CaveColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        // المكالمة فردية فقط؛ الجماعية تحتاج خادم SFU غير موجود.
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.search),
            tooltip: 'بحث في المحادثة',
            onPressed: _search,
          ),
          if (!widget.isGroup) ...[
            IconButton(
              icon: const Icon(LucideIcons.phone),
              tooltip: 'مكالمة صوتية',
              onPressed: () => _startCall(false),
            ),
            IconButton(
              icon: const Icon(LucideIcons.video),
              tooltip: 'مكالمة فيديو',
              onPressed: () => _startCall(true),
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          if (!widget.isGroup)
            CallActionBar(backend: widget.backend, other: widget.other),
          _pinnedBar(),
          Expanded(
            child: StreamBuilder<List<Message>>(
              stream: widget.backend.messages(
                widget.conversationId,
                limit: _limit,
              ),
              builder: (context, snap) {
                if (snap.hasError) {
                  return const CaveErrorState(message: 'تعذّر تحميل الرسائل');
                }
                if (snap.data == null) {
                  return const CaveLoading(label: 'جارٍ تحميل الرسائل…');
                }
                final messages = snap.data!;
                _loaded = messages.length;
                _loadedIds = {for (final m in messages) m.id};
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _markRead(messages);
                });
                if (messages.isEmpty) {
                  return EmptyState(
                    icon: LucideIcons.flame,
                    title: 'ابدأ الحديث مع ${widget.other.name}',
                  );
                }
                return ListView.builder(
                  controller: _scroll,
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, i) {
                    final m = messages[messages.length - 1 - i];
                    final mine = m.senderId == widget.me.id;
                    final bytes = b64Bytes(m.imageB64);
                    return GestureDetector(
                      key: m.id == _highlight ? _jumpKey : ValueKey(m.id),
                      onTap: m.failed
                          ? () => _failedMenu(m)
                          : m.sharedPostId != null && !m.deleted
                          ? () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => PostScreen(
                                  backend: widget.backend,
                                  me: widget.me,
                                  postId: m.sharedPostId!,
                                ),
                              ),
                            )
                          : null,
                      onLongPress: () => _messageMenu(m, mine),
                      child: Align(
                        alignment: mine
                            ? AlignmentDirectional.centerStart
                            : AlignmentDirectional.centerEnd,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 9),
                          padding: const EdgeInsets.all(12),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.74,
                          ),
                          decoration: BoxDecoration(
                            color: mine
                                ? CaveColors.primary
                                : CaveColors.surface,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(18),
                              topRight: const Radius.circular(18),
                              bottomLeft: Radius.circular(mine ? 4 : 18),
                              bottomRight: Radius.circular(mine ? 18 : 4),
                            ),
                            border: m.id == _highlight
                                ? Border.all(color: CaveColors.accent, width: 3)
                                : mine
                                ? null
                                : Border.all(color: CaveColors.line),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (widget.isGroup &&
                                  !mine &&
                                  m.senderName.isNotEmpty)
                                Text(
                                  m.senderName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                    color: CaveColors.primary,
                                  ),
                                ),
                              if (m.replyText.isNotEmpty)
                                Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: .08),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    m.replyText,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: mine ? Colors.white : null,
                                    ),
                                  ),
                                ),
                              if (bytes != null)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.memory(
                                    bytes,
                                    width: 220,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              if (m.displayText.isNotEmpty)
                                Padding(
                                  padding: EdgeInsets.only(
                                    top: bytes == null ? 0 : 8,
                                  ),
                                  child: Text(
                                    m.displayText,
                                    style: TextStyle(
                                      color: mine
                                          ? Colors.white
                                          : CaveColors.ink,
                                      fontSize: 15.5,
                                      height: 1.45,
                                    ),
                                  ),
                                ),
                              if (m.kind == 'voice')
                                TextButton.icon(
                                  onPressed: () => _togglePlay(m),
                                  icon: Icon(
                                    _playingId == m.id
                                        ? LucideIcons.square
                                        : LucideIcons.play,
                                  ),
                                  label: Text(
                                    'صوتية ${(m.durationMs / 1000).round()} ث',
                                  ),
                                ),
                              if ((m.kind == 'file' || m.kind == 'video') &&
                                  !m.deleted)
                                TextButton.icon(
                                  onPressed: () => _saveMedia(m),
                                  icon: Icon(
                                    m.kind == 'video'
                                        ? LucideIcons.video
                                        : LucideIcons.file,
                                  ),
                                  label: Text(
                                    '${m.fileName.isEmpty ? (m.kind == 'video' ? 'فيديو' : 'ملف') : m.fileName} — حفظ',
                                  ),
                                ),
                              if (m.kind == 'location' && m.lat != null)
                                Text(
                                  '📍 ${m.lat!.toStringAsFixed(5)}, ${m.lng!.toStringAsFixed(5)}',
                                ),
                              if (m.sharedPostId != null && !m.deleted)
                                Text(
                                  'المس لفتح المنشور',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: mine
                                        ? Colors.white
                                        : CaveColors.primary,
                                  ),
                                ),
                              if (m.reactions.isNotEmpty)
                                Text(
                                  m.reactions.values.toSet().join(' '),
                                  style: const TextStyle(fontSize: 15),
                                ),
                              const SizedBox(height: 4),
                              ValueListenableBuilder<Conversation?>(
                                valueListenable: _conv,
                                builder: (_, conv, _) => Text(
                                  '${timeAgo(m.createdAt)}${m.editedAt > 0 ? ' • عُدّلت' : ''}'
                                  '${mine ? ' • ${messageStateLabel(deliveryState(m, conv))}' : ''}',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: mine
                                        ? Colors.white70
                                        : CaveColors.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          ValueListenableBuilder<Conversation?>(
            valueListenable: _conv,
            builder: (context, conv, _) {
              final typing =
                  conv?.typing.entries.any(
                    (e) =>
                        e.key != widget.me.id &&
                        DateTime.now().millisecondsSinceEpoch - e.value < 6000,
                  ) ??
                  false;
              return typing
                  ? const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 2,
                      ),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          'يكتب الآن…',
                          style: TextStyle(
                            color: CaveColors.muted,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink();
            },
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
              child: Row(
                children: [
                  PopupMenuButton<String>(
                    icon: const Icon(
                      LucideIcons.paperclip,
                      color: CaveColors.primary,
                    ),
                    tooltip: 'إرفاق',
                    onSelected: (v) async {
                      try {
                        if (v == 'image') {
                          final b64 = await pickImageB64();
                          if (b64 != null)
                            await _send(imageB64: b64, kind: 'image');
                        } else if (v == 'file' || v == 'video') {
                          final r = await FilePicker.pickFiles(
                            type: v == 'video' ? FileType.video : FileType.any,
                          );
                          final f = r.firstOrNull;
                          if (f?.path != null) {
                            final bytes = await File(f!.path!).readAsBytes();
                            await _send(
                              textOverride: '',
                              kind: v,
                              mediaB64: base64Encode(bytes),
                              fileName: f.name,
                            );
                          }
                        } else if (v == 'location') {
                          var perm = await Geolocator.checkPermission();
                          if (perm == LocationPermission.denied) {
                            perm = await Geolocator.requestPermission();
                          }
                          final pos = await Geolocator.getCurrentPosition();
                          await _send(
                            textOverride: 'موقعي',
                            kind: 'location',
                            lat: pos.latitude,
                            lng: pos.longitude,
                          );
                        }
                      } catch (e) {
                        if (context.mounted) showCaveError(context, e);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'image', child: Text('صورة')),
                      PopupMenuItem(value: 'video', child: Text('فيديو قصير')),
                      PopupMenuItem(value: 'file', child: Text('ملف')),
                      PopupMenuItem(value: 'location', child: Text('الموقع')),
                    ],
                  ),
                  IconButton(
                    icon: Icon(
                      _recording ? LucideIcons.square : LucideIcons.mic,
                      color: _recording
                          ? CaveColors.danger
                          : CaveColors.primary,
                    ),
                    tooltip: 'رسالة صوتية',
                    onPressed: () async {
                      try {
                        if (!_recording) {
                          if (!await _recorder.hasPermission()) {
                            throw 'اسمح بالميكروفون أولًا';
                          }
                          final dir = await getTemporaryDirectory();
                          await _recorder.start(
                            const RecordConfig(encoder: AudioEncoder.aacLc),
                            path: '${dir.path}/voice.m4a',
                          );
                          _recordStart = DateTime.now();
                          setState(() => _recording = true);
                        } else {
                          final path = await _recorder.stop();
                          setState(() => _recording = false);
                          if (path != null) {
                            final bytes = await File(path).readAsBytes();
                            await _send(
                              textOverride: '',
                              kind: 'voice',
                              mediaB64: base64Encode(bytes),
                              durationMs: DateTime.now()
                                  .difference(_recordStart ?? DateTime.now())
                                  .inMilliseconds,
                            );
                          }
                        }
                      } catch (e) {
                        if (context.mounted) showCaveError(context, e);
                      }
                    },
                  ),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: _replyTo == null
                            ? 'اكتب رسالة…'
                            : 'رد على: ${_replyTo!.displayText}',
                      ),
                      onChanged: _typed,
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _busy ? null : () => _send(),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(54, 54),
                      shape: const CircleBorder(),
                    ),
                    child: const Icon(LucideIcons.send, size: 20),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// شريط مكالمات واضح ومُسمّى: صوتية وفيديو، يظهر في المحادثة وملف الصديق.
class CallActionBar extends StatelessWidget {
  const CallActionBar({super.key, required this.backend, required this.other});
  final CaveBackend backend;
  final CaveUser other;

  void _call(BuildContext context, bool video) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => CallScreen(
        backend: backend,
        other: other,
        video: video,
        outgoing: true,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      child: Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: CaveColors.accent,
                foregroundColor: CaveColors.primaryDark,
                minimumSize: const Size(0, 50),
              ),
              onPressed: () => _call(context, false),
              icon: const Icon(LucideIcons.phone, size: 20),
              label: const Text('مكالمة صوتية'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: CaveColors.coral,
                minimumSize: const Size(0, 50),
              ),
              onPressed: () => _call(context, true),
              icon: const Icon(LucideIcons.video, size: 20),
              label: const Text('مكالمة فيديو'),
            ),
          ),
        ],
      ),
    );
  }
}

/// ملف صديق: صورة وحالة وأزرار رسالة ومكالمة صوتية وفيديو كبيرة.
class FriendProfileScreen extends StatelessWidget {
  const FriendProfileScreen({
    super.key,
    required this.backend,
    required this.me,
    required this.friend,
  });
  final CaveBackend backend;
  final CaveUser me;
  final CaveUser friend;

  Future<void> _toggle(
    BuildContext context,
    String list,
    List<String> ids,
    String on,
    String off,
  ) async {
    final has = ids.contains(friend.id);
    try {
      await backend.setPrivateList(list, [
        for (final id in ids)
          if (id != friend.id) id,
        if (!has) friend.id,
      ]);
      if (context.mounted) showCaveOk(context, has ? off : on);
    } catch (e) {
      if (context.mounted) showCaveError(context, e);
    }
  }

  /// حسابي الحي: أزرار الكتم والحظر كانت تبقى على حالها حتى إعادة فتح الشاشة.
  @override
  Widget build(BuildContext context) => StreamBuilder<CaveUser?>(
    stream: backend.authState(),
    initialData: me,
    builder: (context, snap) => _body(context, snap.data ?? me),
  );

  Widget _body(BuildContext context, CaveUser me) {
    return Scaffold(
      appBar: AppBar(title: Text(friend.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 40),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  Color(0xFF0A1F44),
                  Color(0xFF1565D8),
                  Color(0xFF2EC4A6),
                ],
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x330A1F44),
                  blurRadius: 24,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              children: [
                CaveAvatar(
                  name: friend.name,
                  avatarB64: friend.avatarB64,
                  radius: 52,
                  online: friend.isOnline,
                ),
                const SizedBox(height: 12),
                Text(
                  friend.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  friend.isOnline ? 'متصل الآن' : 'غير متصل',
                  style: TextStyle(
                    color: friend.isOnline
                        ? const Color(0xFF9BF6D8)
                        : Colors.white70,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (friend.bio.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    friend.bio,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, height: 1.5),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          CallActionBar(backend: backend, other: friend),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await backend.toggleMuteUser(friend.id);
                    if (context.mounted)
                      showCaveOk(
                        context,
                        me.mutedIds.contains(friend.id)
                            ? 'أُلغي الكتم'
                            : 'كُتمت إشعاراته',
                      );
                  },
                  icon: const Icon(LucideIcons.bellOff),
                  label: Text(
                    me.mutedIds.contains(friend.id) ? 'إلغاء الكتم' : 'كتم',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: CaveColors.danger,
                  ),
                  onPressed: () async {
                    await backend.toggleBlock(friend.id);
                    if (context.mounted)
                      showCaveOk(
                        context,
                        me.blockedIds.contains(friend.id)
                            ? 'أُلغي الحظر'
                            : 'حُظر',
                      );
                  },
                  icon: const Icon(LucideIcons.ban),
                  label: Text(
                    me.blockedIds.contains(friend.id) ? 'إلغاء الحظر' : 'حظر',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              onPressed: () async {
                try {
                  final id = await backend.openConversation(friend.id);
                  if (context.mounted) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(
                          backend: backend,
                          me: me,
                          other: friend,
                          conversationId: id,
                        ),
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) showCaveError(context, e);
                }
              },
              icon: const Icon(LucideIcons.messagesSquare),
              label: const Text('إرسال رسالة'),
            ),
          ),
          if (!backend.isLocal) ...[
            const SizedBox(height: 14),
            SwitchListTile(
              secondary: const Icon(LucideIcons.star),
              title: const Text('صديق مقرّب'),
              subtitle: const Text('يرى منشوراتك القادمة لـ«المقربون»'),
              value: me.closeIds.contains(friend.id),
              onChanged: (_) => _toggle(
                context,
                'closeIds',
                me.closeIds,
                'أُضيف إلى المقربين',
                'أُزيل من المقربين',
              ),
            ),
            SwitchListTile(
              secondary: const Icon(LucideIcons.eyeOff),
              title: const Text('إخفاء قصصي القادمة عنه'),
              value: me.storyHiddenIds.contains(friend.id),
              onChanged: (_) => _toggle(
                context,
                'storyHiddenIds',
                me.storyHiddenIds,
                'لن يرى قصصك القادمة',
                'سيرى قصصك القادمة',
              ),
            ),
            SwitchListTile(
              secondary: const Icon(LucideIcons.volumeX),
              title: const Text('كتم قصصه'),
              value: me.storyMutedIds.contains(friend.id),
              onChanged: (_) => _toggle(
                context,
                'storyMutedIds',
                me.storyMutedIds,
                'كُتمت قصصه',
                'أُلغي كتم قصصه',
              ),
            ),
            ListTile(
              leading: const Icon(LucideIcons.flag, color: CaveColors.danger),
              title: const Text('إبلاغ المدير عن هذا العضو'),
              onTap: () => showReportSheet(
                context,
                backend,
                kind: 'user',
                targetId: friend.id,
                targetPath: 'users/${friend.id}',
                authorId: friend.id,
                authorName: friend.name,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// بحث في نص آخر [depth] رسالة. Firestore لا يبحث في النصوص، فالبحث على الجهاز.
class ChatSearchScreen extends StatefulWidget {
  const ChatSearchScreen({
    super.key,
    required this.backend,
    required this.conversationId,
    required this.depth,
  });
  final CaveBackend backend;
  final String conversationId;
  final int depth;
  @override
  State<ChatSearchScreen> createState() => _ChatSearchScreenState();
}

class _ChatSearchScreenState extends State<ChatSearchScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: TextField(
        autofocus: true,
        onChanged: (v) => setState(() => _query = v.trim()),
        decoration: InputDecoration(
          hintText: 'ابحث في آخر ${widget.depth} رسالة…',
        ),
      ),
    ),
    // بث لا .first: أول نتيجة قد تأتي من ذاكرة الجهاز ناقصة.
    body: StreamBuilder<List<Message>>(
      stream: widget.backend.messages(
        widget.conversationId,
        limit: widget.depth,
      ),
      builder: (context, snap) {
        if (snap.hasError) {
          return const CaveErrorState(message: 'تعذّر تحميل الرسائل');
        }
        if (!snap.hasData) return const CaveLoading();
        final found = searchMessages(snap.data!, _query);
        if (found.isEmpty) {
          return EmptyState(
            icon: LucideIcons.search,
            title: _query.isEmpty ? 'اكتب كلمة للبحث' : 'لا نتائج عن «$_query»',
          );
        }
        return ListView.builder(
          itemCount: found.length,
          itemBuilder: (context, i) => ListTile(
            title: Text(
              messagePreview(found[i]),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${found[i].senderName} • ${timeAgo(found[i].createdAt)}',
            ),
            onTap: () => Navigator.pop(context, found[i].id),
          ),
        );
      },
    ),
  );
}

/// الأحدث أولًا؛ في النص واسم الملف، دون الرسائل المحذوفة.
List<Message> searchMessages(List<Message> all, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return const [];
  return [
    for (final m in all.reversed)
      if (!m.deleted &&
          (m.text.toLowerCase().contains(q) ||
              m.fileName.toLowerCase().contains(q)))
        m,
  ];
}

String messagePreview(Message m) => m.deleted || m.text.isNotEmpty
    ? m.displayText
    : switch (m.kind) {
        'image' => '📷 صورة',
        'voice' => '🎤 رسالة صوتية',
        'video' => '🎬 ${m.fileName.isEmpty ? 'فيديو' : m.fileName}',
        'file' => '📎 ${m.fileName}',
        'location' => '📍 موقع',
        _ => 'رسالة',
      };

/// الأصدقاء: كل المعتمدين في الدائرة، محادثة أو مكالمة بضغطة.
class FriendsScreen extends StatelessWidget {
  const FriendsScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('أصدقاء الكهف')),
      body: StreamBuilder<List<CaveUser>>(
        stream: backend.users(),
        builder: (context, snap) {
          final friends = (snap.data ?? [])
              .where((u) => u.id != me.id)
              .toList();
          if (friends.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    gradient: const LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [Color(0xFF0A1F44), Color(0xFF1565D8)],
                    ),
                  ),
                  child: const Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 27,
                            backgroundColor: CaveColors.accent,
                            child: Icon(
                              LucideIcons.phone,
                              color: CaveColors.primaryDark,
                              size: 26,
                            ),
                          ),
                          SizedBox(width: 14),
                          CircleAvatar(
                            radius: 27,
                            backgroundColor: CaveColors.coral,
                            child: Icon(
                              LucideIcons.video,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 14),
                      Text(
                        'المكالمات الصوتية والفيديو هنا',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'لا أصدقاء معتمدون بعد، لذلك لا تظهر أزرار الاتصال. ادعُ صديقك برمز دعوة من حسابي ← إدارة الدائرة، وفور قبوله ستجد بجانب اسمه زرّي «مكالمة صوتية» و«مكالمة فيديو».',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFFCFE0F5), height: 1.6),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: friends.length,
            itemBuilder: (context, i) {
              final friend = friends[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => FriendProfileScreen(
                                backend: backend,
                                me: me,
                                friend: friend,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              CaveAvatar(
                                name: friend.name,
                                avatarB64: friend.avatarB64,
                                radius: 27,
                                online: friend.isOnline,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      friend.name,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      friend.bio.isNotEmpty
                                          ? friend.bio
                                          : (friend.isOnline
                                                ? 'متصل الآن'
                                                : 'غير متصل'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: friend.isOnline
                                            ? CaveColors.confirm
                                            : CaveColors.muted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                LucideIcons.chevronLeft,
                                color: CaveColors.muted,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 46),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                ),
                                onPressed: () async {
                                  try {
                                    final id = await backend.openConversation(
                                      friend.id,
                                    );
                                    if (context.mounted) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => ChatScreen(
                                            backend: backend,
                                            me: me,
                                            other: friend,
                                            conversationId: id,
                                          ),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      showCaveError(context, e);
                                    }
                                  }
                                },
                                icon: const Icon(
                                  LucideIcons.messagesSquare,
                                  size: 18,
                                ),
                                label: const Text('رسالة'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: CaveColors.accent,
                                  foregroundColor: CaveColors.primaryDark,
                                  minimumSize: const Size(0, 46),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                ),
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => CallScreen(
                                      backend: backend,
                                      other: friend,
                                      video: false,
                                      outgoing: true,
                                    ),
                                  ),
                                ),
                                icon: const Icon(LucideIcons.phone, size: 18),
                                label: const Text('صوتية'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: CaveColors.coral,
                                  minimumSize: const Size(0, 46),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                ),
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => CallScreen(
                                      backend: backend,
                                      other: friend,
                                      video: true,
                                      outgoing: true,
                                    ),
                                  ),
                                ),
                                icon: const Icon(LucideIcons.video, size: 18),
                                label: const Text('فيديو'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// شاشة مكالمة صوت/فيديو (صادرة أو واردة) عبر WebRTC.
class CallScreen extends StatefulWidget {
  const CallScreen({
    super.key,
    required this.backend,
    required this.other,
    required this.video,
    required this.outgoing,
    this.incomingCall,
  });
  final CaveBackend backend;
  final CaveUser other;
  final bool video;
  final bool outgoing;
  final CallDoc? incomingCall;

  static int _open = 0;
  static bool get isOpen => _open > 0;
  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  late final CallSession _session;
  String? _callId;
  String _status = 'جارٍ الاتصال…';
  bool _muted = false;
  bool _cameraOn = true;
  bool _ended = false;
  StreamSubscription<CallDoc?>? _callSub;

  /// مدة الرنين قبل اعتبار المكالمة فائتة.
  static const ringTimeout = Duration(seconds: 45);
  bool _accepted = false;
  bool _wasConnected = false;
  Timer? _ringTimer, _clock, _dropTimer;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    CallScreen._open++;
    _session = CallSession(widget.backend)..onConnection = _onConnection;
    _cameraOn = widget.video;
    if (widget.outgoing) {
      _startOutgoing();
    } else {
      _status = widget.video ? 'مكالمة فيديو واردة' : 'مكالمة صوتية واردة';
      _callId = widget.incomingCall?.id;
      // منذ الرنين: إن أغلق المتصل قبل الرد تُغلق هذه الشاشة أيضًا.
      _watchStatus();
    }
    _ringTimer = Timer(ringTimeout, () {
      if (!mounted || _accepted) return;
      widget.outgoing ? _hangUp(status: 'missed') : Navigator.pop(context);
    });
  }

  void _onConnection(RTCPeerConnectionState state) {
    if (!mounted || _ended) return;
    switch (state) {
      case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
        _dropTimer?.cancel();
        _dropTimer = null;
        _wasConnected = true;
        _clock ??= Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() => _seconds++);
        });
        setState(() => _status = 'متصل');
      case RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
        // انقطاع مؤقت: ICE قد يستعيد المسار وحده.
        setState(() => _status = 'انقطع الاتصال، جارٍ الاستعادة…');
        _dropTimer ??= Timer(const Duration(seconds: 20), () {
          if (mounted) _hangUp();
        });
      case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
        showCaveError(
          context,
          _wasConnected
              ? 'انقطع الاتصال'
              : 'تعذّر الاتصال المباشر بين الشبكتين',
        );
        _hangUp();
      default:
        break;
    }
  }

  String get _statusLine => _clock == null || _status != 'متصل'
      ? _status
      : '${(_seconds ~/ 60).toString().padLeft(2, '0')}:'
            '${(_seconds % 60).toString().padLeft(2, '0')}';

  Future<void> _startOutgoing() async {
    try {
      _callId = await _session.call(widget.other.id, video: widget.video);
      if (!mounted) return;
      _watchStatus();
      setState(() => _status = 'يرن عند ${widget.other.name}…');
    } catch (e) {
      if (mounted) {
        showCaveError(context, e);
        Navigator.pop(context);
      }
    }
  }

  void _watchStatus() {
    final id = _callId;
    if (id == null) return;
    _callSub = widget.backend.callStream(id).listen((doc) {
      if (!mounted || doc == null || _ended) return;
      if (doc.status == 'accepted' && !_accepted) {
        _accepted = true;
        setState(() => _status = 'جارٍ الاتصال…');
      }
      final done = switch (doc.status) {
        'rejected' => 'رُفضت المكالمة',
        'ended' => 'انتهت المكالمة',
        'missed' => 'لم يُرد على المكالمة',
        _ => null,
      };
      if (done == null) return;
      _ended = true;
      setState(() => _status = done);
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) Navigator.pop(context);
      });
    }, onError: (Object _) {});
  }

  Future<void> _accept() async {
    final call = widget.incomingCall;
    if (call == null || _accepted) return;
    _accepted = true;
    setState(() => _status = 'جارٍ الاتصال…');
    try {
      await _session.answer(call);
    } catch (e) {
      if (!mounted || _ended) return;
      showCaveError(context, e);
      await _hangUp();
    }
  }

  Future<void> _hangUp({String status = 'ended'}) async {
    if (_ended) return;
    _ended = true;
    _finishCall(status);
    if (mounted) Navigator.pop(context);
  }

  void _finishCall(String status) {
    final id = _callId;
    if (id == null) return;
    // الطرف الآخر قد يكون أنهاها قبلنا؛ القواعد ترفض التعديل عندها ولا ضرر.
    widget.backend
        .updateCall(id, {'status': status, 'endedAt': nowMs()})
        .catchError((Object _) {});
  }

  @override
  void dispose() {
    // زر الرجوع ينهي المكالمة بدل أن تبقى مفتوحة عند الطرف الآخر.
    if (!_ended && (widget.outgoing || _accepted)) _finishCall('ended');
    _ringTimer?.cancel();
    _clock?.cancel();
    _dropTimer?.cancel();
    _callSub?.cancel();
    _session.dispose();
    CallScreen._open--;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ringingIncoming = !widget.outgoing && !_accepted && !_ended;
    return Scaffold(
      backgroundColor: CaveColors.primaryDark,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (widget.video)
            RTCVideoView(
              _session.remoteRenderer,
              objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
            )
          else
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF06222E), Color(0xFF0E5A68)],
                ),
              ),
            ),
          if (widget.video)
            PositionedDirectional(
              top: 56,
              end: 16,
              width: 104,
              height: 148,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: RTCVideoView(_session.localRenderer, mirror: true),
              ),
            ),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 36),
                if (!widget.video || ringingIncoming) ...[
                  CaveAvatar(
                    name: widget.other.name,
                    avatarB64: widget.other.avatarB64,
                    radius: 52,
                  ),
                  const SizedBox(height: 16),
                ],
                Text(
                  widget.other.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _statusLine,
                  style: const TextStyle(
                    color: Color(0xFFCFE0F5),
                    fontSize: 15,
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 42),
                  child: ringingIncoming
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _CallButton(
                              icon: LucideIcons.phoneOff,
                              color: CaveColors.danger,
                              label: 'رفض',
                              onTap: () => _hangUp(status: 'rejected'),
                            ),
                            const SizedBox(width: 34),
                            _CallButton(
                              icon: widget.video
                                  ? LucideIcons.video
                                  : LucideIcons.phone,
                              color: CaveColors.confirm,
                              label: 'قبول',
                              onTap: _accept,
                            ),
                          ],
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _CallButton(
                              icon: _muted
                                  ? LucideIcons.micOff
                                  : LucideIcons.mic,
                              color: Colors.white24,
                              label: _muted ? 'إلغاء الكتم' : 'كتم',
                              onTap: () {
                                setState(() => _muted = !_muted);
                                _session.toggleMute(_muted);
                              },
                            ),
                            const SizedBox(width: 20),
                            _CallButton(
                              icon: LucideIcons.phoneOff,
                              color: CaveColors.danger,
                              label: 'إنهاء',
                              big: true,
                              onTap: () => _hangUp(),
                            ),
                            if (widget.video) ...[
                              const SizedBox(width: 20),
                              _CallButton(
                                icon: _cameraOn
                                    ? LucideIcons.video
                                    : LucideIcons.videoOff,
                                color: Colors.white24,
                                label: 'الكاميرا',
                                onTap: () {
                                  setState(() => _cameraOn = !_cameraOn);
                                  _session.toggleCamera(_cameraOn);
                                },
                              ),
                              const SizedBox(width: 20),
                              _CallButton(
                                icon: LucideIcons.switchCamera,
                                color: Colors.white24,
                                label: 'قلب',
                                onTap: () => _session.switchCamera(),
                              ),
                              const SizedBox(width: 20),
                              _CallButton(
                                icon: LucideIcons.monitorUp,
                                color: Colors.white24,
                                label: 'شاشة',
                                onTap: () async {
                                  final ok = await _session.shareScreen();
                                  if (!ok && context.mounted) {
                                    showCaveError(
                                      context,
                                      'تعذّرت مشاركة الشاشة',
                                    );
                                  }
                                },
                              ),
                            ],
                            const SizedBox(width: 20),
                            _CallButton(
                              icon: LucideIcons.volume2,
                              color: Colors.white24,
                              label: 'مكبر',
                              onTap: () => _session.toggleSpeaker(),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CallButton extends StatelessWidget {
  const _CallButton({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
    this.big = false,
  });
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;
  final bool big;
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: color,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: big ? 72 : 60,
              height: big ? 72 : 60,
              child: Icon(icon, color: Colors.white, size: big ? 30 : 25),
            ),
          ),
        ),
        const SizedBox(height: 7),
        Text(
          label,
          style: const TextStyle(color: Colors.white, fontSize: 12.5),
        ),
      ],
    );
  }
}
