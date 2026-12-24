import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'backend.dart';
import 'models.dart';
import 'pickers.dart';
import 'screens_call.dart';
import 'screens_group.dart';
import 'screens_people.dart';
import 'screens_posts.dart';
import 'ui.dart';

export 'screens_call.dart';
export 'screens_people.dart';

/// صندوق الرسائل: المتصلون الآن في الأعلى، ثم المحادثات.
class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;
  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  CaveBackend get backend => widget.backend;
  CaveUser get me => widget.me;
  String _query = '';

  Future<void> _join() async {
    final code = await askText(
      context,
      title: 'الانضمام إلى مجموعة',
      hint: 'الصق رمز المجموعة',
      action: 'انضم',
      code: true,
    );
    if (code == null || !mounted) return;
    String? id;
    await attempt(context, () async => id = await backend.joinGroup(code));
    if (id == null || !mounted) return;
    // العنوان والصورة يأتيان من المحادثة نفسها فور وصولها.
    _open(CaveUser(id: id!, name: 'مجموعة', email: ''), id!, group: true);
  }

  void _open(CaveUser other, String id, {bool group = false}) => go<void>(
    context,
    ChatScreen(
      backend: backend,
      me: me,
      other: other,
      conversationId: id,
      isGroup: group,
    ),
  );

  Future<void> _new() async {
    final action = await showActions(context, const [
      SheetAction('friend', Ico.chat, 'محادثة مع صديق'),
      SheetAction('group', Ico.users, 'مجموعة جديدة'),
      SheetAction('join', Ico.link, 'انضمام إلى مجموعة برمز'),
    ]);
    if (!mounted) return;
    switch (action) {
      case 'friend':
        await go<void>(context, FriendsScreen(backend: backend, me: me));
      case 'group':
        await go<void>(context, CreateGroupScreen(backend: backend, me: me));
      case 'join':
        await _join();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.c.surface,
    appBar: AppBar(
      toolbarHeight: 64,
      title: const Text('الرسائل'),
      actions: [
        if (!backend.isLocal) ...[
          Round3D(
            tooltip: 'الأصدقاء',
            ico: Ico.users,
            size: 42,
            onPressed: () =>
                go<void>(context, FriendsScreen(backend: backend, me: me)),
          ),
          const SizedBox(width: 9),
          Round3D(
            tooltip: 'محادثة جديدة',
            ico: Ico.edit,
            size: 42,
            onPressed: _new,
          ),
          const SizedBox(width: 12),
        ],
      ],
    ),
    body: backend.isLocal
        ? const EmptyState(
            ico: Ico.chat,
            title: 'الرسائل تحتاج ربط Firebase',
            subtitle:
                'أنت الآن في وضع التجربة المحلي. بعد إعداد Firebase في SETUP.md '
                'ستصل رسائل أصدقائك هنا لحظيًا.',
          )
        : StreamBuilder<List<CaveUser>>(
            stream: backend.users(),
            builder: (context, userSnap) => StreamBuilder<List<Conversation>>(
              stream: backend.conversations(),
              builder: (context, snap) => _list(snap, {
                for (final u in userSnap.data ?? <CaveUser>[]) u.id: u,
              }),
            ),
          ),
  );

  Widget _list(
    AsyncSnapshot<List<Conversation>> snap,
    Map<String, CaveUser> users,
  ) {
    if (snap.hasError) {
      return const CaveErrorState(message: 'تعذّر تحميل المحادثات');
    }
    if (!snap.hasData) {
      return const CaveLoading(label: 'جارٍ تحميل المحادثات…', rows: 7);
    }
    String nameOf(Conversation c) =>
        c.isGroup ? c.title : users[c.otherId(me.id)]?.name ?? 'عضو';
    final convs = [
      for (final c in snap.data!)
        if (nameOf(c).contains(_query.trim())) c,
    ];
    final active = [
      for (final u in users.values)
        if (u.id != me.id && u.isOnline && !me.blockedIds.contains(u.id)) u,
    ];
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'ابحث في المحادثات…',
                prefixIcon: Icon(LucideIcons.search),
              ),
            ),
          ),
        ),
        if (active.isNotEmpty && _query.isEmpty)
          SliverToBoxAdapter(
            child: SizedBox(
              height: 70 + MediaQuery.textScalerOf(context).scale(24),
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  for (final (i, u) in active.indexed)
                    Appear(
                      key: ValueKey(u.id),
                      order: i,
                      scale: .7,
                      dy: 0,
                      curve: Curves.easeOutBack,
                      child: _ActiveFriend(
                        user: u,
                        onTap: () => openChat(context, backend, me, u),
                      ),
                    ),
                ],
              ),
            ),
          ),
        if (convs.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _query.isEmpty
                ? EmptyState(
                    ico: Ico.wave,
                    title: 'لا محادثات بعد',
                    subtitle: 'قل مرحبًا لأحد أصدقائك',
                    action: 'ابدأ محادثة',
                    onAction: _new,
                  )
                : EmptyState(ico: Ico.search, title: 'لا نتائج عن «$_query»'),
          ),
        SliverList.builder(
          itemCount: convs.length,
          itemBuilder: (context, i) {
            final c = convs[i];
            final other = users[c.otherId(me.id)];
            return Appear(
              key: ValueKey(c.id),
              order: i,
              child: _ConversationRow(
                conversation: c,
                name: nameOf(c),
                other: c.isGroup ? null : other,
                me: me,
                onTap: c.isGroup
                    ? () => _open(
                        CaveUser(id: c.id, name: c.title, email: ''),
                        c.id,
                        group: true,
                      )
                    : other == null
                    ? null
                    : () => _open(other, c.id),
              ),
            );
          },
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

/// يفتح محادثة صديق، وينشئها إن لم توجد.
Future<void> openChat(
  BuildContext context,
  CaveBackend backend,
  CaveUser me,
  CaveUser friend,
) async {
  String? id;
  await attempt(
    context,
    () async => id = await backend.openConversation(friend.id),
  );
  if (id == null || !context.mounted) return;
  await go<void>(
    context,
    ChatScreen(backend: backend, me: me, other: friend, conversationId: id!),
  );
}

class _ActiveFriend extends StatelessWidget {
  const _ActiveFriend({required this.user, required this.onTap});
  final CaveUser user;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: onTap,
    child: SizedBox(
      width: 78,
      child: Column(
        children: [
          const SizedBox(height: 4),
          CaveAvatar(
            name: user.name,
            avatarB64: user.avatarB64,
            radius: 28,
            online: true,
          ),
          const SizedBox(height: 4),
          Text(
            user.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    ),
  );
}

class _ConversationRow extends StatelessWidget {
  const _ConversationRow({
    required this.conversation,
    required this.name,
    required this.other,
    required this.me,
    required this.onTap,
  });
  final Conversation conversation;
  final String name;
  final CaveUser? other;
  final CaveUser me;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final c = conversation;
    final unread = c.unread[me.id] ?? 0;
    final fromMe = c.lastSenderId == me.id && c.lastText.isNotEmpty;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        child: Row(
          children: [
            CaveAvatar(
              name: name,
              avatarB64: c.isGroup ? c.avatarB64 : other?.avatarB64,
              radius: 28,
              online: other?.isOnline ?? false,
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (c.mutedBy.contains(me.id))
                        Padding(
                          padding: const EdgeInsetsDirectional.only(start: 6),
                          child: Icon(
                            LucideIcons.bellOff,
                            size: 15,
                            color: context.muted,
                            semanticLabel: 'مكتومة',
                          ),
                        ),
                    ],
                  ),
                  Text(
                    c.lastText.isEmpty
                        ? 'ابدأ الكلام…'
                        : '${fromMe ? 'أنت: ' : ''}${c.lastText}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: unread > 0
                          ? FontWeight.w800
                          : FontWeight.w400,
                      color: unread > 0 ? context.ink : context.muted,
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
                  timeAgo(c.lastAt),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: unread > 0 ? context.c.primary : context.muted,
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 22,
                  child: unread == 0
                      ? null
                      : Container(
                          constraints: const BoxConstraints(minWidth: 22),
                          padding: const EdgeInsets.symmetric(horizontal: 7),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(11),
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFF4C9BFF), CaveColors.primary],
                            ),
                          ),
                          child: Text(
                            '$unread',
                            textScaler: TextScaler.noScaling,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              height: 1.3,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ],
        ),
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

/// «وصلت»: مرسلة لم تُقرأ بعد، لكن تطبيق الطرف الآخر استلمها.
MessageState deliveryState(Message m, Conversation? conv) =>
    m.state == MessageState.sent && (conv?.deliveredToAll(m) ?? false)
    ? MessageState.delivered
    : m.state;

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

String _clock(int ms) {
  final t = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}';
}

String _dayLabel(int ms) {
  final t = DateTime.fromMillisecondsSinceEpoch(ms);
  final now = DateTime.now();
  final days = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(t.year, t.month, t.day)).inHours;
  if (days < 12) return 'اليوم';
  if (days < 36) return 'أمس';
  return '${t.day}/${t.month}/${t.year}';
}

bool _sameDay(int a, int b) => _dayLabel(a) == _dayLabel(b);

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
  static const _page = 40;

  /// أبعد ما يُبحث فيه: الصور داخل الرسائل، فتحميل أكثر يرهق الهاتف والحصة.
  static const _searchDepth = 300;

  final _controller = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final _recorder = AudioRecorder();
  final _player = AudioPlayer();
  final _jumpKey = GlobalKey();

  /// المحادثة الحية: العنوان والتثبيت والوصول والكتابة، دون إعادة بناء الرسائل.
  final _conv = ValueNotifier<Conversation?>(null);
  StreamSubscription<List<Conversation>>? _convSub;
  StreamSubscription<void>? _playerDone;
  int _limit = _page;
  int _loaded = 0;
  Set<String> _loadedIds = const {};
  bool _busy = false;
  bool _recording = false;
  DateTime? _recordStart;
  Message? _replyTo;
  String? _highlight, _lastRead, _playingId;
  int _pinIndex = 0;
  DateTime _lastTyping = DateTime(0);

  CaveBackend get _backend => widget.backend;
  String get _id => widget.conversationId;

  @override
  void initState() {
    super.initState();
    _convSub = _backend.conversations().listen((all) {
      _conv.value = all.where((c) => c.id == _id).firstOrNull;
    }, onError: (Object _) {});
    _scroll.addListener(_onScroll);
    _playerDone = _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingId = null);
    });
  }

  @override
  void dispose() {
    _convSub?.cancel();
    _conv.dispose();
    _controller.dispose();
    _focus.dispose();
    _scroll.dispose();
    _playerDone?.cancel();
    _player.dispose();
    _recorder.dispose();
    super.dispose();
  }

  /// القائمة معكوسة: نهاية التمرير هي الرسائل الأقدم.
  void _onScroll() {
    if (_scroll.position.extentAfter < 300 && _loaded >= _limit) {
      setState(() => _limit += _page);
    }
  }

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
    final id = await go<String>(
      context,
      ChatSearchScreen(
        backend: _backend,
        conversationId: _id,
        depth: _searchDepth,
      ),
    );
    if (id != null && mounted) await _jumpTo(id);
  }

  void _openInfo() => go<void>(
    context,
    widget.isGroup
        ? GroupInfoScreen(backend: _backend, me: widget.me, conversationId: _id)
        : FriendProfileScreen(
            backend: _backend,
            me: widget.me,
            friend: widget.other,
          ),
  );

  void _markRead(List<Message> messages) {
    final last = messages.where((m) => m.senderId != widget.me.id).lastOrNull;
    if (last == null || last.id == _lastRead) return;
    _lastRead = last.id;
    _backend
        .markConversationRead(_id, visible: messages)
        .catchError((Object _) => _lastRead = null);
  }

  void _typed(String value) {
    // كتابة واحدة كل 3 ثوانٍ بدل كتابة في Firestore مع كل حرف.
    final now = DateTime.now();
    if (value.isNotEmpty && now.difference(_lastTyping).inSeconds >= 3) {
      _lastTyping = now;
      _backend.setTyping(_id, true).catchError((Object _) {});
    }
  }

  Future<void> _togglePlay(Message m) => attempt(context, () async {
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
  });

  /// يحفظ الملف حيث يختار المستخدم، فيفتحه بأي تطبيق على جهازه.
  Future<void> _saveMedia(Message m) => attempt(context, () async {
    final bytes = b64Bytes(m.mediaB64);
    if (bytes == null) return;
    final path = await FilePicker.saveFile(
      fileName: m.fileName.isEmpty
          ? 'alkahf-${m.id}${m.kind == 'video' ? '.mp4' : ''}'
          : m.fileName,
      bytes: bytes,
    );
    if (path != null && mounted) showCaveOk(context, 'حُفظ الملف');
  });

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
    if (_busy) return;
    if (text.isEmpty && imageB64 == null && mediaB64 == null && lat == null) {
      return;
    }
    if (widget.me.blockedIds.contains(widget.other.id)) {
      showCaveError(context, 'حظرت هذا المستخدم؛ ألغِ الحظر للإرسال');
      return;
    }
    setState(() => _busy = true);
    final sent = await attempt(
      context,
      () => _backend.sendMessage(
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
      if (!sent) return;
      // الصورة أو الملف لا يمسحان نصًا لم يُرسل بعد.
      if (textOverride == null) _controller.clear();
      _replyTo = null;
    });
    if (sent && _scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _failedMenu(Message m) async {
    final action = await showActions(context, const [
      SheetAction('retry', Ico.rocket, 'إعادة الإرسال'),
      SheetAction('discard', Ico.trash, 'حذف من هذا الجهاز', danger: true),
    ]);
    if (action == 'discard') {
      _backend.discardFailedMessage(_id, m.id);
    } else if (action == 'retry' && mounted) {
      await attempt(context, () => _backend.retryMessage(_id, m));
    }
  }

  void _reply(Message m) {
    setState(() => _replyTo = m);
    _focus.requestFocus();
  }

  Future<void> _messageMenu(Message m, bool mine) async {
    if (m.failed) return _failedMenu(m);
    final conv = _conv.value;
    final groupAdmin =
        widget.isGroup && (conv?.adminIds.contains(widget.me.id) ?? false);
    final pinned = conv?.pinnedIds.contains(m.id) ?? false;
    final canPin =
        conv != null &&
        (!widget.isGroup || groupAdmin) &&
        (pinned || !m.deleted);
    final action = await showActions(context, reactions: true, [
      const SheetAction('reply', Ico.chat, 'رد'),
      if (m.text.isNotEmpty && !m.deleted)
        const SheetAction('copy', Ico.file, 'نسخ النص'),
      if (mine && m.kind == 'text' && !m.deleted)
        const SheetAction('edit', Ico.edit, 'تعديل'),
      if (canPin)
        SheetAction('pin', Ico.pin, pinned ? 'إلغاء التثبيت' : 'تثبيت'),
      if (!mine && !m.deleted) const SheetAction('report', Ico.flag, 'إبلاغ'),
      if ((mine || groupAdmin) && !m.deleted)
        const SheetAction('delete', Ico.trash, 'حذف للجميع', danger: true),
    ]);
    if (action == null || !mounted) return;
    if (action.startsWith('react:')) {
      await attempt(
        context,
        () => _backend.reactMessage(_id, m, action.substring(6)),
      );
      return;
    }
    switch (action) {
      case 'reply':
        _reply(m);
      case 'copy':
        await Clipboard.setData(ClipboardData(text: m.text));
        if (mounted) showCaveOk(context, 'نُسخ النص');
      case 'pin':
        await attempt(context, () => _backend.togglePinMessage(conv!, m));
      case 'report':
        await showReportSheet(
          context,
          _backend,
          kind: 'message',
          targetId: m.id,
          targetPath: 'conversations/$_id/messages/${m.id}',
          authorId: m.senderId,
          authorName: widget.isGroup ? m.senderName : widget.other.name,
          excerpt: messagePreview(m),
        );
      case 'delete':
        await attempt(context, () => _backend.deleteMessage(_id, m));
      case 'edit':
        final text = await askText(
          context,
          title: 'تعديل الرسالة',
          initial: m.text,
        );
        if (text != null && mounted) {
          await attempt(context, () => _backend.editMessage(_id, m, text));
        }
    }
  }

  Future<void> _attach() async {
    const options = [
      ('image', Ico.picture, 'صورة'),
      ('camera', Ico.camera, 'كاميرا'),
      ('video', Ico.video, 'فيديو قصير'),
      ('file', Ico.file, 'ملف'),
      ('location', Ico.location, 'الموقع'),
    ];
    final kind = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 22,
              runSpacing: 18,
              children: [
                for (final (i, (key, ico, label)) in options.indexed)
                  Appear(
                    order: i,
                    scale: .5,
                    curve: Curves.easeOutBack,
                    child: SizedBox(
                      width: 84,
                      child: Round3D(
                        tooltip: label,
                        caption: label,
                        ico: ico,
                        size: 62,
                        onPressed: () => Navigator.pop(context, key),
                      ),
                    ),
                  ),
              ],
            ),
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
      case 'file' || 'video':
        final picked = await FilePicker.pickFiles(
          type: kind == 'video' ? FileType.video : FileType.any,
        );
        final file = picked.firstOrNull;
        if (file?.path == null) return;
        final bytes = await File(file!.path!).readAsBytes();
        await _send(
          textOverride: '',
          kind: kind,
          mediaB64: base64Encode(bytes),
          fileName: file.name,
        );
      case 'location':
        if (await Geolocator.checkPermission() == LocationPermission.denied) {
          await Geolocator.requestPermission();
        }
        final at = await Geolocator.getCurrentPosition();
        await _send(
          textOverride: 'موقعي',
          kind: 'location',
          lat: at.latitude,
          lng: at.longitude,
        );
    }
  }

  Future<void> _record() => attempt(context, () async {
    if (!await _recorder.hasPermission()) throw 'اسمح بالميكروفون أولًا';
    final dir = await getTemporaryDirectory();
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: '${dir.path}/voice.m4a',
    );
    if (!mounted) return;
    setState(() {
      _recordStart = DateTime.now();
      _recording = true;
    });
  });

  Future<void> _stopRecording({required bool send}) =>
      attempt(context, () async {
        final path = await _recorder.stop();
        final ms = DateTime.now()
            .difference(_recordStart ?? DateTime.now())
            .inMilliseconds;
        if (mounted) setState(() => _recording = false);
        if (!send || path == null) return;
        await _send(
          textOverride: '',
          kind: 'voice',
          mediaB64: base64Encode(await File(path).readAsBytes()),
          durationMs: ms,
        );
      });

  PreferredSizeWidget _header() => AppBar(
    titleSpacing: 0,
    toolbarHeight: 62,
    title: ValueListenableBuilder<Conversation?>(
      valueListenable: _conv,
      builder: (context, conv, _) {
        final name = widget.isGroup && (conv?.title.isNotEmpty ?? false)
            ? conv!.title
            : widget.other.name;
        final online = !widget.isGroup && widget.other.isOnline;
        return InkWell(
          onTap: _openInfo,
          borderRadius: BorderRadius.circular(14),
          child: Row(
            children: [
              CaveAvatar(
                name: name,
                avatarB64: widget.isGroup
                    ? conv?.avatarB64
                    : widget.other.avatarB64,
                radius: 21,
                online: online,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17.5,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      widget.isGroup
                          ? membersLabel(conv?.members.length ?? 0)
                          : online
                          ? 'متصل الآن'
                          : 'غير متصل',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.25,
                        fontWeight: FontWeight.w500,
                        color: context.muted,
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
      if (!widget.isGroup)
        CallActionBar(backend: _backend, other: widget.other, compact: true),
      IconButton(
        icon: const Icon(LucideIcons.search, size: 22),
        tooltip: 'بحث في المحادثة',
        onPressed: _search,
      ),
    ],
  );

  Widget _pinnedBar() => ValueListenableBuilder<Conversation?>(
    valueListenable: _conv,
    builder: (context, conv, _) {
      final pins = conv?.pinnedIds ?? const <String>[];
      if (pins.isEmpty) return const SizedBox.shrink();
      // الأحدث تثبيتًا أولًا، وكل لمسة تنتقل إلى التي قبلها.
      final id = pins[pins.length - 1 - _pinIndex % pins.length];
      return StreamBuilder<Message?>(
        key: ValueKey(id),
        stream: _backend.message(_id, id),
        builder: (context, snap) => Material(
          color: context.c.surface,
          child: InkWell(
            onTap: () async {
              await _jumpTo(id);
              if (mounted) setState(() => _pinIndex++);
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 9, 16, 9),
              child: Row(
                children: [
                  const Icon3D(Ico.pin, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      snap.data == null
                          ? 'رسالة مثبتة'
                          : messagePreview(snap.data!),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (pins.length > 1)
                    Text('${_pinIndex % pins.length + 1}/${pins.length}'),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _messages() => StreamBuilder<List<Message>>(
    stream: _backend.messages(_id, limit: _limit),
    builder: (context, snap) {
      if (snap.hasError) {
        return const CaveErrorState(message: 'تعذّر تحميل الرسائل');
      }
      if (snap.data == null) {
        return const CaveLoading(label: 'جارٍ تحميل الرسائل…', rows: 6);
      }
      final messages = snap.data!;
      _loaded = messages.length;
      _loadedIds = {for (final m in messages) m.id};
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _markRead(messages);
      });
      if (messages.isEmpty) {
        return EmptyState(
          ico: Ico.wave,
          title: 'قل مرحبًا لـ${widget.other.name}',
        );
      }
      return ListView.builder(
        controller: _scroll,
        reverse: true,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        itemCount: messages.length,
        itemBuilder: (context, i) {
          final at = messages.length - 1 - i;
          final m = messages[at];
          final before = at > 0 ? messages[at - 1] : null;
          final after = i > 0 ? messages[at + 1] : null;
          final newDay =
              before == null || !_sameDay(before.createdAt, m.createdAt);
          final mine = m.senderId == widget.me.id;
          Widget bubble = _Bubble(
            message: m,
            mine: mine,
            first: newDay || before.senderId != m.senderId,
            last:
                after == null ||
                after.senderId != m.senderId ||
                !_sameDay(after.createdAt, m.createdAt),
            showSender: widget.isGroup && !mine,
            highlighted: m.id == _highlight,
            conversation: _conv,
            player: _playingId == m.id ? _player : null,
            onPlay: () => _togglePlay(m),
            onSave: () => _saveMedia(m),
            onReply: m.failed ? null : () => _reply(m),
            onLongPress: () => _messageMenu(m, mine),
            onTap: m.failed
                ? () => _failedMenu(m)
                : m.sharedPostId != null && !m.deleted
                ? () => go<void>(
                    context,
                    PostScreen(
                      backend: _backend,
                      me: widget.me,
                      postId: m.sharedPostId!,
                    ),
                  )
                : null,
          );
          // الرسالة الأحدث تصعد عند وصولها؛ البقية ثابتة أثناء التمرير.
          if (i == 0) bubble = Appear(key: ValueKey(m.id), child: bubble);
          return Column(
            key: m.id == _highlight ? _jumpKey : ValueKey(m.id),
            children: [if (newDay) _DayChip(m.createdAt), bubble],
          );
        },
      );
    },
  );

  Widget _typing() => ValueListenableBuilder<Conversation?>(
    valueListenable: _conv,
    builder: (context, conv, _) {
      final typing =
          conv?.typing.entries.any(
            (e) => e.key != widget.me.id && nowMs() - e.value < 6000,
          ) ??
          false;
      return AnimatedSize(
        duration: const Duration(milliseconds: 180),
        child: !typing
            ? const SizedBox(width: double.infinity)
            : Semantics(
                label: 'يكتب الآن',
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: context.c.surface,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const TypingDots(),
                  ),
                ),
              ),
      );
    },
  );

  Widget _composer() => ComposerBar(
    above: _replyTo == null
        ? null
        : ReplyStrip(
            title: _replyTo!.senderId == widget.me.id
                ? 'رد على رسالتك'
                : 'رد على ${widget.isGroup ? _replyTo!.senderName : widget.other.name}',
            body: messagePreview(_replyTo!),
            onCancel: () => setState(() => _replyTo = null),
          ),
    children: _recording
        ? [
            Round3D(
              tooltip: 'إلغاء التسجيل',
              ico: Ico.trash,
              size: 46,
              onPressed: () => _stopRecording(send: false),
            ),
            Expanded(child: _RecordingPulse(since: _recordStart!)),
            Round3D(
              tooltip: 'إرسال التسجيل',
              icon: LucideIcons.sendHorizontal,
              tone: Tone.primary,
              size: 46,
              onPressed: _busy ? null : () => _stopRecording(send: true),
            ),
          ]
        : [
            Round3D(
              tooltip: 'إرفاق',
              icon: LucideIcons.plus,
              size: 46,
              onPressed: _busy ? null : _attach,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                minLines: 1,
                maxLines: 5,
                textInputAction: TextInputAction.send,
                decoration: const InputDecoration(
                  hintText: 'اكتب رسالة…',
                  isDense: true,
                ),
                onChanged: _typed,
                onSubmitted: (_) => _send(),
              ),
            ),
            const SizedBox(width: 8),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller,
              builder: (context, value, _) {
                final hasText = value.text.trim().isNotEmpty;
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder: (child, a) =>
                      ScaleTransition(scale: a, child: child),
                  child: hasText
                      ? Round3D(
                          key: const ValueKey('send'),
                          tooltip: 'إرسال',
                          icon: LucideIcons.sendHorizontal,
                          tone: Tone.primary,
                          size: 46,
                          onPressed: _busy ? null : _send,
                        )
                      : Round3D(
                          key: const ValueKey('mic'),
                          tooltip: 'تسجيل رسالة صوتية',
                          ico: Ico.mic,
                          size: 46,
                          onPressed: _busy ? null : _record,
                        ),
                );
              },
            ),
          ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _header(),
    body: Column(
      children: [
        _pinnedBar(),
        Expanded(child: _messages()),
        _typing(),
        _composer(),
      ],
    ),
  );
}

class _DayChip extends StatelessWidget {
  const _DayChip(this.at);
  final int at;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(
      _dayLabel(at),
      style: TextStyle(
        color: context.muted,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// أثناء التسجيل: نقطة نابضة ومدة حقيقية.
class _RecordingPulse extends StatelessWidget {
  const _RecordingPulse({required this.since});
  final DateTime since;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 50,
    child: Loop(
      duration: const Duration(seconds: 1),
      builder: (context, t, _) {
        final s = DateTime.now().difference(since).inSeconds;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Opacity(
              opacity: .35 + .65 * (1 - t),
              child: Icon(Icons.circle, size: 15, color: context.c.error),
            ),
            const SizedBox(width: 10),
            Text(
              'جارٍ التسجيل ${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        );
      },
    ),
  );
}

/// فقاعة رسالة: رسائلي بتدرّج أزرق، والسحب جانبيًا يردّ عليها.
class _Bubble extends StatefulWidget {
  const _Bubble({
    required this.message,
    required this.mine,
    required this.first,
    required this.last,
    required this.showSender,
    required this.highlighted,
    required this.conversation,
    required this.player,
    required this.onPlay,
    required this.onSave,
    required this.onReply,
    required this.onLongPress,
    required this.onTap,
  });
  final Message message;

  /// [first] و[last] موقعها بين رسائل متتالية للشخص نفسه.
  final bool mine, first, last, showSender, highlighted;
  final ValueNotifier<Conversation?> conversation;

  /// المشغّل عندما تكون هذه الرسالة هي التي تُسمع الآن.
  final AudioPlayer? player;
  final VoidCallback onPlay, onSave, onLongPress;
  final VoidCallback? onReply, onTap;
  @override
  State<_Bubble> createState() => _BubbleState();
}

class _BubbleState extends State<_Bubble> {
  double _drag = 0;
  bool _armed = false;
  Message get m => widget.message;
  bool get mine => widget.mine;

  void _onDrag(DragUpdateDetails d) {
    final next = (_drag + d.delta.dx).clamp(-76.0, 76.0);
    if (!_armed && next.abs() > 54) {
      _armed = true;
      HapticFeedback.mediumImpact();
    }
    setState(() => _drag = next);
  }

  void _endDrag() {
    if (_drag.abs() > 54) widget.onReply!();
    setState(() {
      _drag = 0;
      _armed = false;
    });
  }

  Widget _content(Color ink) {
    final bytes = b64Bytes(m.imageB64);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.showSender && widget.first && m.senderName.isNotEmpty)
          Text(
            m.senderName,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              color: context.c.primary,
            ),
          ),
        if (m.replyText.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 3, bottom: 6),
            padding: const EdgeInsets.fromLTRB(11, 7, 11, 7),
            decoration: BoxDecoration(
              color: mine ? Colors.white.withValues(alpha: .20) : context.soft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              m.replyText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13.5, color: ink),
            ),
          ),
        if (bytes != null)
          GestureDetector(
            onTap: () => openPhoto(context, m.imageB64, hero: this),
            child: Hero(
              tag: this,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(bytes, width: 236, fit: BoxFit.cover),
              ),
            ),
          ),
        if (m.displayText.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: bytes == null ? 0 : 8),
            child: Text(
              m.displayText,
              style: TextStyle(
                color: m.deleted ? ink.withValues(alpha: .75) : ink,
                fontStyle: m.deleted ? FontStyle.italic : null,
                fontSize: 16,
                height: 1.42,
              ),
            ),
          ),
        if (m.kind == 'voice' && !m.deleted)
          _VoiceLine(
            message: m,
            player: widget.player,
            ink: ink,
            onTap: widget.onPlay,
          ),
        if ((m.kind == 'file' || m.kind == 'video') && !m.deleted)
          InkWell(
            onTap: widget.onSave,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon3D(m.kind == 'video' ? Ico.video : Ico.file, size: 38),
                const SizedBox(width: 9),
                Flexible(
                  child: Text(
                    m.fileName.isEmpty
                        ? (m.kind == 'video' ? 'فيديو' : 'ملف')
                        : m.fileName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: ink, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 9),
                Icon(
                  LucideIcons.download,
                  size: 20,
                  color: ink,
                  semanticLabel: 'حفظ',
                ),
              ],
            ),
          ),
        if (m.kind == 'location' && m.lat != null && !m.deleted)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon3D(Ico.location, size: 34),
              const SizedBox(width: 6),
              Text(
                '${m.lat!.toStringAsFixed(5)}, ${m.lng!.toStringAsFixed(5)}',
                textDirection: TextDirection.ltr,
                style: TextStyle(color: ink),
              ),
            ],
          ),
        if (m.sharedPostId != null && !m.deleted)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'المس لفتح المنشور',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: mine ? Colors.white : context.c.primary,
              ),
            ),
          ),
      ],
    );
  }

  Widget _status() => ValueListenableBuilder<Conversation?>(
    valueListenable: widget.conversation,
    builder: (context, conv, _) => Padding(
      padding: const EdgeInsets.fromLTRB(8, 3, 8, 0),
      child: Text(
        '${_clock(m.createdAt)}${m.editedAt > 0 ? ' • عُدّلت' : ''}'
        '${mine ? ' • ${messageStateLabel(deliveryState(m, conv))}' : ''}',
        style: TextStyle(
          fontSize: 12,
          color: m.failed ? context.c.error : context.muted,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final ink = mine ? Colors.white : context.ink;
    const big = Radius.circular(21), small = Radius.circular(6);
    final radius = BorderRadiusDirectional.only(
      topStart: mine && !widget.first ? small : big,
      bottomStart: mine && !widget.last ? small : big,
      topEnd: !mine && !widget.first ? small : big,
      bottomEnd: !mine && !widget.last ? small : big,
    );
    final showStatus = widget.last || m.failed || m.pending || m.editedAt > 0;
    return GestureDetector(
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      onHorizontalDragUpdate: widget.onReply == null ? null : _onDrag,
      onHorizontalDragEnd: widget.onReply == null ? null : (_) => _endDrag(),
      onHorizontalDragCancel: widget.onReply == null
          ? null
          : () => setState(() => _drag = 0),
      behavior: HitTestBehavior.translucent,
      child: Stack(
        alignment: _drag < 0 ? Alignment.centerRight : Alignment.centerLeft,
        children: [
          if (_drag != 0)
            Opacity(
              opacity: (_drag.abs() / 54).clamp(0, 1),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Icon(LucideIcons.reply, color: context.c.primary),
              ),
            ),
          AnimatedContainer(
            duration: Duration(milliseconds: _drag == 0 ? 220 : 0),
            curve: Curves.easeOutBack,
            transform: Matrix4.translationValues(_drag, 0, 0),
            padding: EdgeInsets.only(bottom: widget.last ? 9 : 3),
            alignment: mine
                ? AlignmentDirectional.centerStart
                : AlignmentDirectional.centerEnd,
            child: Column(
              crossAxisAlignment: mine
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.end,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      margin: EdgeInsets.only(
                        bottom: m.reactions.isEmpty ? 0 : 15,
                      ),
                      padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width * .76,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: radius,
                        color: mine ? null : context.c.surface,
                        gradient: mine
                            ? const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xFF2B7FF2), Color(0xFF1862D0)],
                              )
                            : null,
                        border: widget.highlighted
                            ? Border.all(color: CaveColors.mint, width: 3)
                            : null,
                      ),
                      child: _content(ink),
                    ),
                    if (m.reactions.isNotEmpty)
                      PositionedDirectional(
                        bottom: 0,
                        start: mine ? null : 8,
                        end: mine ? 8 : null,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: context.c.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: context.line),
                          ),
                          child: Row(
                            children: [
                              for (final e in m.reactions.values.toSet())
                                ReactionIcon(e, size: 19),
                              if (m.reactions.length > 1)
                                Text(
                                  ' ${m.reactions.length}',
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                if (showStatus) _status(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// رسالة صوتية: زر، وشريط يتبع موضع التشغيل الحقيقي، والمدة.
class _VoiceLine extends StatelessWidget {
  const _VoiceLine({
    required this.message,
    required this.player,
    required this.ink,
    required this.onTap,
  });
  final Message message;
  final AudioPlayer? player;
  final Color ink;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final total = message.durationMs;
    final seconds = (total / 1000).round();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Round3D(
          tooltip: player == null ? 'تشغيل' : 'إيقاف',
          icon: player == null ? LucideIcons.play : LucideIcons.square,
          tone: Tone.mint,
          size: 40,
          onPressed: onTap,
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 118,
          child: StreamBuilder<Duration>(
            stream: player?.onPositionChanged,
            builder: (context, snap) => LinearProgressIndicator(
              value: player == null || total == 0
                  ? 0
                  : ((snap.data?.inMilliseconds ?? 0) / total).clamp(0, 1),
              minHeight: 5,
              borderRadius: BorderRadius.circular(5),
              color: ink,
              backgroundColor: ink.withValues(alpha: .28),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
          style: TextStyle(color: ink, fontSize: 13.5),
        ),
      ],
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
    backgroundColor: context.c.surface,
    appBar: AppBar(
      titleSpacing: 0,
      toolbarHeight: 68,
      title: Padding(
        padding: const EdgeInsetsDirectional.only(end: 14),
        child: TextField(
          autofocus: true,
          onChanged: (v) => setState(() => _query = v.trim()),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'ابحث في آخر ${widget.depth} رسالة…',
          ),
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
        if (!snap.hasData) return const CaveLoading(rows: 5);
        final found = searchMessages(snap.data!, _query);
        if (found.isEmpty) {
          return EmptyState(
            ico: Ico.search,
            title: _query.isEmpty ? 'اكتب كلمة للبحث' : 'لا نتائج عن «$_query»',
          );
        }
        return ListView.builder(
          itemCount: found.length,
          itemBuilder: (context, i) => ListTile(
            leading: CaveAvatar(name: found[i].senderName),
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
