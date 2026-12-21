import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'call_service.dart';
import 'models.dart';
import 'theme.dart';
import 'ui.dart';

/// قائمة المحادثات لحظيًا مع عدّاد غير المقروء وحالة الاتصال.
class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;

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
      appBar: AppBar(title: const Text('الرسائل')),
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
                          name: other?.name ?? 'صديق',
                          avatarB64: other?.avatarB64,
                          online: other?.isOnline ?? false,
                        ),
                        title: Text(
                          other?.name ?? 'صديق الكهف',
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
                        onTap: other == null
                            ? null
                            : () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ChatScreen(
                                    backend: backend,
                                    me: me,
                                    other: other,
                                    conversationId: conv.id,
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

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.backend,
    required this.me,
    required this.other,
    required this.conversationId,
  });
  final CaveBackend backend;
  final CaveUser me;
  final CaveUser other;
  final String conversationId;
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.backend.markConversationRead(widget.conversationId);
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send({String? imageB64}) async {
    final text = _controller.text.trim();
    if ((text.isEmpty && imageB64 == null) || _busy) return;
    setState(() => _busy = true);
    try {
      await widget.backend.sendMessage(
        widget.conversationId,
        text,
        imageB64: imageB64,
      );
      _controller.clear();
    } catch (e) {
      if (mounted) showCaveError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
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
        title: Row(
          children: [
            CaveAvatar(
              name: widget.other.name,
              avatarB64: widget.other.avatarB64,
              radius: 19,
              online: widget.other.isOnline,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.other.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    widget.other.isOnline ? 'متصل الآن' : 'غير متصل',
                    style: TextStyle(
                      fontSize: 12,
                      color: widget.other.isOnline
                          ? CaveColors.confirm
                          : CaveColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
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
      ),
      body: Column(
        children: [
          CallActionBar(backend: widget.backend, other: widget.other),
          Expanded(
            child: StreamBuilder<List<Message>>(
              stream: widget.backend.messages(widget.conversationId),
              builder: (context, snap) {
                final messages = snap.data ?? [];
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_scroll.hasClients) {
                    _scroll.jumpTo(_scroll.position.maxScrollExtent);
                  }
                  widget.backend.markConversationRead(widget.conversationId);
                });
                if (messages.isEmpty) {
                  return EmptyState(
                    icon: LucideIcons.flame,
                    title: 'ابدأ الحديث مع ${widget.other.name}',
                  );
                }
                return ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, i) {
                    final m = messages[i];
                    final mine = m.senderId == widget.me.id;
                    final bytes = b64Bytes(m.imageB64);
                    return Align(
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
                          color: mine ? CaveColors.primary : CaveColors.surface,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(18),
                            topRight: const Radius.circular(18),
                            bottomLeft: Radius.circular(mine ? 4 : 18),
                            bottomRight: Radius.circular(mine ? 18 : 4),
                          ),
                          border: mine
                              ? null
                              : Border.all(color: CaveColors.line),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (bytes != null)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.memory(
                                  bytes,
                                  width: 220,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            if (m.text.isNotEmpty)
                              Padding(
                                padding: EdgeInsets.only(
                                  top: bytes == null ? 0 : 8,
                                ),
                                child: Text(
                                  m.text,
                                  style: TextStyle(
                                    color: mine ? Colors.white : CaveColors.ink,
                                    fontSize: 15.5,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 4),
                            Text(
                              timeAgo(m.createdAt),
                              style: TextStyle(
                                fontSize: 10.5,
                                color: mine ? Colors.white70 : CaveColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      LucideIcons.image,
                      color: CaveColors.primary,
                    ),
                    onPressed: () async {
                      try {
                        final b64 = await pickImageB64();
                        if (b64 != null) await _send(imageB64: b64);
                      } catch (e) {
                        if (context.mounted) showCaveError(context, e);
                      }
                    },
                  ),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: const InputDecoration(
                        hintText: 'اكتب رسالة…',
                      ),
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

  @override
  Widget build(BuildContext context) {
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
                  Color(0xFF0A3D4A),
                  Color(0xFF0E6B7A),
                  Color(0xFF2EC4A6),
                ],
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x330A3D4A),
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
        ],
      ),
    );
  }
}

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
                      colors: [Color(0xFF0A3D4A), Color(0xFF0E6B7A)],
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
                        style: TextStyle(color: Color(0xFFCFE6E2), height: 1.6),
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

  @override
  void initState() {
    super.initState();
    _session = CallSession(widget.backend);
    _cameraOn = widget.video;
    if (widget.outgoing) {
      _startOutgoing();
    } else {
      _status = widget.video ? 'مكالمة فيديو واردة' : 'مكالمة صوتية واردة';
      _callId = widget.incomingCall?.id;
    }
  }

  Future<void> _startOutgoing() async {
    try {
      _callId = await _session.call(widget.other.id, video: widget.video);
      _watchStatus();
      if (mounted) setState(() => _status = 'يرن عند ${widget.other.name}…');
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
      if (!mounted || doc == null) return;
      setState(() {
        _status = switch (doc.status) {
          'accepted' => 'متصل',
          'rejected' => 'رفض المكالمة',
          'ended' => 'انتهت المكالمة',
          _ => _status,
        };
      });
      if ((doc.status == 'rejected' || doc.status == 'ended') && !_ended) {
        _ended = true;
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) Navigator.pop(context);
        });
      }
    });
  }

  Future<void> _accept() async {
    final call = widget.incomingCall;
    if (call == null) return;
    try {
      setState(() => _status = 'جارٍ الاتصال…');
      await _session.answer(call);
      _watchStatus();
      if (mounted) setState(() => _status = 'متصل');
    } catch (e) {
      if (mounted) showCaveError(context, e);
    }
  }

  Future<void> _hangUp({bool reject = false}) async {
    final id = _callId;
    if (id != null) {
      await widget.backend.updateCall(id, {
        'status': reject ? 'rejected' : 'ended',
      });
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _callSub?.cancel();
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ringingIncoming = !widget.outgoing && _status.contains('واردة');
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
                  _status,
                  style: const TextStyle(
                    color: Color(0xFFCFE6E2),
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
                              onTap: () => _hangUp(reject: true),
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
                            ],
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
