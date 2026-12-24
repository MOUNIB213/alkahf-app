import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'models.dart';
import 'pickers.dart';
import 'screens_chat.dart';
import 'ui.dart';

String groupLogText(GroupLogEntry e) => switch (e.action) {
  'rename' => '${e.actorName} غيّر الاسم إلى «${e.targetName}»',
  'avatar' => '${e.actorName} غيّر صورة المجموعة',
  'add' => '${e.actorName} أضاف ${e.targetName}',
  'remove' => '${e.actorName} أخرج ${e.targetName}',
  'promote' => '${e.actorName} جعل ${e.targetName} مشرفًا',
  'demote' => '${e.actorName} أزال إشراف ${e.targetName}',
  'leave' => '${e.actorName} غادر المجموعة',
  'join' => '${e.actorName} انضم برمز الدعوة',
  _ => e.actorName,
};

/// إدارة المجموعة. الأزرار للمشرف، والفرض الفعلي في firestore.rules.
class GroupInfoScreen extends StatefulWidget {
  const GroupInfoScreen({
    super.key,
    required this.backend,
    required this.me,
    required this.conversationId,
  });
  final CaveBackend backend;
  final CaveUser me;
  final String conversationId;
  @override
  State<GroupInfoScreen> createState() => _GroupInfoScreenState();
}

class _GroupInfoScreenState extends State<GroupInfoScreen> {
  CaveBackend get backend => widget.backend;
  bool _busy = false;
  Future<String?>? _invite;

  Future<void> _run(Future<void> Function() action, {String? done}) async {
    if (_busy) return;
    setState(() => _busy = true);
    await attempt(context, action, done: done);
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _rename(Conversation g) async {
    final name = await askText(
      context,
      title: 'اسم المجموعة',
      initial: g.title,
      maxLength: 80,
    );
    if (name == null || name.trim() == g.title) return;
    await _run(() => backend.updateGroup(g, title: name));
  }

  Future<void> _avatar(Conversation g) => _run(() async {
    final image = await pickImageB64();
    if (image != null) await backend.updateGroup(g, avatarB64: image);
  });

  Future<void> _add(Conversation g) async {
    final picked = await pickMembers(
      context,
      backend,
      title: 'إضافة أعضاء',
      exclude: g.members.toSet(),
    );
    if (picked == null || picked.isEmpty) return;
    if (g.members.length + picked.length > 50) {
      if (mounted) showCaveError(context, '50 عضوًا كحد أقصى');
      return;
    }
    await _run(() async {
      for (final u in picked) {
        await backend.addGroupMember(g, u);
      }
    }, done: 'أُضيف ${picked.length}');
  }

  Future<void> _member(Conversation g, CaveUser u) async {
    final action = await showActions(context, title: u.name, [
      g.adminIds.contains(u.id)
          ? const SheetAction('demote', Ico.user, 'إزالة الإشراف')
          : const SheetAction('promote', Ico.shield, 'تعيين مشرفًا'),
      const SheetAction(
        'remove',
        Ico.logout,
        'إخراج من المجموعة',
        danger: true,
      ),
    ]);
    if (action == null || !mounted) return;
    if (action != 'remove') {
      return _run(() => backend.setGroupAdmin(g, u, action == 'promote'));
    }
    final ok = await confirmCave(
      context,
      'إخراج ${u.name}؟',
      body: 'لن يستطيع العودة بالرمز، إلا إن أضافه مشرف.',
      action: 'إخراج',
      danger: true,
    );
    if (ok) await _run(() => backend.removeGroupMember(g, u));
  }

  Future<void> _leave(Conversation g) async {
    final ok = await confirmCave(
      context,
      'مغادرة «${g.title}»؟',
      body: 'لن ترى رسائلها بعد المغادرة.',
      action: 'غادر',
      danger: true,
    );
    if (!ok) return;
    await _run(() async {
      await backend.leaveGroup(g);
      if (mounted) Navigator.popUntil(context, (r) => r.isFirst);
    });
  }

  Widget _inviteBand(Conversation g) => FutureBuilder<String?>(
    future: _invite ??= backend.groupInvite(g.id),
    builder: (context, snap) {
      final code = snap.data;
      void reload() => setState(() => _invite = null);
      return Band(
        child: Column(
          children: [
            ListTile(
              leading: const Icon3D(Ico.key, size: 34),
              title: Text(code ?? 'لا رمز انضمام فعّال'),
              subtitle: const Text(
                'لأعضاء الكهف المعتمدين فقط، صالح أسبوعًا من إنشائه',
              ),
              trailing: code == null
                  ? null
                  : IconButton(
                      tooltip: 'نسخ الرمز',
                      icon: const Icon(LucideIcons.copy),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: code));
                        if (context.mounted) showCaveOk(context, 'نُسخ الرمز');
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: Row(
                spacing: 10,
                children: [
                  Button3D(
                    code == null ? 'إنشاء رمز' : 'رمز جديد',
                    small: true,
                    onPressed: _busy
                        ? null
                        : () => _run(() async {
                            await backend.createGroupInvite(g);
                            reload();
                          }),
                  ),
                  if (code != null)
                    Button3D(
                      'إلغاء الرمز',
                      small: true,
                      tone: Tone.plain,
                      onPressed: _busy
                          ? null
                          : () => _run(() async {
                              await backend.revokeGroupInvite(g.id);
                              reload();
                            }, done: 'أُلغي الرمز'),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _head(Conversation g, bool admin) => Band(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      child: Column(
        children: [
          Appear(
            scale: .7,
            curve: Curves.easeOutBack,
            child: CaveAvatar(
              name: g.title,
              avatarB64: g.avatarB64,
              radius: 54,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            g.title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
          ),
          Text(
            membersLabel(g.members.length),
            style: TextStyle(color: context.muted),
          ),
          if (admin) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 20,
              children: [
                for (final (ico, label, action) in [
                  (Ico.edit, 'الاسم', _rename),
                  (Ico.picture, 'الصورة', _avatar),
                  (Ico.users, 'إضافة', _add),
                ])
                  Round3D(
                    tooltip: label,
                    caption: label,
                    ico: ico,
                    size: 56,
                    onPressed: _busy ? null : () => action(g),
                  ),
              ],
            ),
          ],
        ],
      ),
    ),
  );

  Widget _log(Conversation g) => ExpansionTile(
    leading: const Icon3D(Ico.clock, size: 32),
    title: const Text('سجل التغييرات'),
    shape: const Border(),
    children: [
      StreamBuilder<List<GroupLogEntry>>(
        stream: backend.groupLog(g.id),
        builder: (context, snap) {
          final log = snap.data ?? const <GroupLogEntry>[];
          if (snap.hasData && log.isEmpty) {
            return const ListTile(title: Text('لا تغييرات بعد'));
          }
          return Column(
            children: [
              for (final e in log)
                ListTile(
                  dense: true,
                  title: Text(groupLogText(e)),
                  subtitle: Text(timeAgo(e.at)),
                ),
            ],
          );
        },
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('المجموعة')),
    body: StreamBuilder<List<Conversation>>(
      stream: backend.conversations(),
      builder: (context, snap) {
        final g = (snap.data ?? [])
            .where((c) => c.id == widget.conversationId)
            .firstOrNull;
        if (g == null) {
          return snap.hasData
              ? const EmptyState(
                  ico: Ico.users,
                  title: 'لم تعد في هذه المجموعة',
                )
              : const CaveLoading(rows: 6);
        }
        final admin = g.adminIds.contains(widget.me.id);
        return StreamBuilder<List<CaveUser>>(
          stream: backend.users(),
          builder: (context, userSnap) {
            final users = {
              for (final u in userSnap.data ?? <CaveUser>[]) u.id: u,
            };
            return ListView(
              children: [
                _head(g, admin),
                Band(
                  child: Switch3D(
                    ico: Ico.mute,
                    title: 'كتم إشعارات المجموعة',
                    value: g.mutedBy.contains(widget.me.id),
                    onChanged: _busy
                        ? null
                        : (_) => _run(() => backend.toggleMuteConversation(g)),
                  ),
                ),
                if (admin) _inviteBand(g),
                Band(
                  child: Column(
                    children: [
                      const SectionTitle('الأعضاء'),
                      for (final id in g.members)
                        ListTile(
                          leading: CaveAvatar(
                            name: users[id]?.name ?? '؟',
                            avatarB64: users[id]?.avatarB64,
                            radius: 24,
                            online: users[id]?.isOnline ?? false,
                          ),
                          title: Text(
                            id == widget.me.id
                                ? 'أنت'
                                : users[id]?.name ?? 'عضو غير نشط',
                          ),
                          subtitle: g.adminIds.contains(id)
                              ? const Text('مشرف')
                              : null,
                          trailing: !admin || id == widget.me.id
                              ? null
                              : IconButton(
                                  tooltip: 'إدارة العضو',
                                  icon: const Icon(LucideIcons.ellipsis),
                                  onPressed: _busy
                                      ? null
                                      : () => _member(
                                          g,
                                          users[id] ??
                                              CaveUser(
                                                id: id,
                                                name: 'عضو',
                                                email: '',
                                              ),
                                        ),
                                ),
                        ),
                    ],
                  ),
                ),
                Band(child: _log(g)),
                Band(
                  child: Row3D(
                    ico: Ico.logout,
                    title: 'مغادرة المجموعة',
                    danger: true,
                    onTap: _busy ? null : () => _leave(g),
                  ),
                ),
              ],
            );
          },
        );
      },
    ),
  );
}

/// إنشاء مجموعة دردشة باسم وأعضاء (المنشئ مشرف).
class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;
  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _title = TextEditingController();
  Set<String> _selected = const {};
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_title.text.trim().isEmpty || _selected.isEmpty) {
      showCaveError(context, 'اكتب اسمًا واختر عضوًا واحدًا على الأقل');
      return;
    }
    setState(() => _busy = true);
    String? id;
    await attempt(
      context,
      () async => id = await widget.backend.createGroup(
        _title.text,
        _selected.toList(),
      ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (id == null) return;
    await Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ChatScreen(
          backend: widget.backend,
          me: widget.me,
          other: CaveUser(id: id!, name: _title.text.trim(), email: ''),
          conversationId: id!,
          isGroup: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.c.surface,
    appBar: AppBar(title: const Text('مجموعة جديدة')),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
          child: TextField(
            controller: _title,
            maxLength: 80,
            decoration: const InputDecoration(
              hintText: 'اسم المجموعة',
              counterText: '',
              prefixIcon: Icon(LucideIcons.users),
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<CaveUser>>(
            stream: widget.backend.users(),
            builder: (context, snap) => !snap.hasData
                ? const CaveLoading(rows: 6)
                : MemberChooser(
                    users: [
                      for (final u in snap.data!)
                        if (u.id != widget.me.id) u,
                    ],
                    selected: _selected,
                    onChanged: (s) => setState(() => _selected = s),
                  ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            child: SizedBox(
              width: double.infinity,
              child: Button3D(
                'إنشاء المجموعة',
                ico: Ico.users,
                busy: _busy,
                onPressed: _create,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
