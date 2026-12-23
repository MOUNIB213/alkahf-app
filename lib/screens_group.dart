import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'models.dart';
import 'pickers.dart';
import 'theme.dart';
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
    try {
      await action();
      if (done != null && mounted) showCaveOk(context, done);
    } catch (e) {
      if (mounted) showCaveError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _rename(Conversation g) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(initial: g.title),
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

  Future<void> _member(Conversation g, CaveUser u, String action) async {
    if (action == 'remove') {
      final ok = await confirmCave(
        context,
        'إخراج ${u.name}؟',
        body: 'لن يستطيع العودة بالرمز، إلا إن أضافه مشرف.',
        action: 'إخراج',
        danger: true,
      );
      if (ok) await _run(() => backend.removeGroupMember(g, u));
    } else {
      await _run(() => backend.setGroupAdmin(g, u, action == 'promote'));
    }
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

  Widget _inviteCard(Conversation g) => FutureBuilder<String?>(
    future: _invite ??= backend.groupInvite(g.id),
    builder: (context, snap) {
      final code = snap.data;
      void reload() => setState(() => _invite = null);
      return Card(
        child: Column(
          children: [
            ListTile(
              leading: const Icon(LucideIcons.keyRound),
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
            OverflowBar(
              children: [
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                          await backend.createGroupInvite(g);
                          reload();
                        }),
                  child: Text(code == null ? 'إنشاء رمز' : 'رمز جديد'),
                ),
                if (code != null)
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _run(() async {
                            await backend.revokeGroupInvite(g.id);
                            reload();
                          }, done: 'أُلغي الرمز'),
                    child: const Text('إلغاء الرمز'),
                  ),
              ],
            ),
          ],
        ),
      );
    },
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
                  icon: LucideIcons.users,
                  title: 'لم تعد في هذه المجموعة',
                )
              : const CaveLoading();
        }
        final admin = g.adminIds.contains(widget.me.id);
        final muted = g.mutedBy.contains(widget.me.id);
        return StreamBuilder<List<CaveUser>>(
          stream: backend.users(),
          builder: (context, userSnap) {
            final users = {
              for (final u in userSnap.data ?? <CaveUser>[]) u.id: u,
            };
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: CaveAvatar(
                    name: g.title,
                    avatarB64: g.avatarB64,
                    radius: 44,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  g.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  membersLabel(g.members.length),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: CaveColors.muted),
                ),
                if (admin)
                  OverflowBar(
                    alignment: MainAxisAlignment.center,
                    children: [
                      TextButton.icon(
                        onPressed: _busy ? null : () => _rename(g),
                        icon: const Icon(LucideIcons.pencil, size: 18),
                        label: const Text('الاسم'),
                      ),
                      TextButton.icon(
                        onPressed: _busy ? null : () => _avatar(g),
                        icon: const Icon(LucideIcons.image, size: 18),
                        label: const Text('الصورة'),
                      ),
                      TextButton.icon(
                        onPressed: _busy ? null : () => _add(g),
                        icon: const Icon(LucideIcons.userPlus, size: 18),
                        label: const Text('إضافة'),
                      ),
                    ],
                  ),
                SwitchListTile(
                  title: const Text('كتم إشعارات المجموعة'),
                  value: muted,
                  onChanged: _busy
                      ? null
                      : (_) => _run(() => backend.toggleMuteConversation(g)),
                ),
                if (admin) _inviteCard(g),
                const CaveSectionHeader(title: 'الأعضاء'),
                for (final id in g.members)
                  ListTile(
                    leading: CaveAvatar(
                      name: users[id]?.name ?? '؟',
                      avatarB64: users[id]?.avatarB64,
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
                        : PopupMenuButton<String>(
                            tooltip: 'إدارة العضو',
                            enabled: !_busy,
                            onSelected: (a) => _member(
                              g,
                              users[id] ??
                                  CaveUser(id: id, name: 'عضو', email: ''),
                              a,
                            ),
                            itemBuilder: (_) => [
                              g.adminIds.contains(id)
                                  ? const PopupMenuItem(
                                      value: 'demote',
                                      child: Text('إزالة الإشراف'),
                                    )
                                  : const PopupMenuItem(
                                      value: 'promote',
                                      child: Text('تعيين مشرفًا'),
                                    ),
                              const PopupMenuItem(
                                value: 'remove',
                                child: Text('إخراج من المجموعة'),
                              ),
                            ],
                          ),
                  ),
                const SizedBox(height: 10),
                ExpansionTile(
                  leading: const Icon(LucideIcons.history),
                  title: const Text('سجل التغييرات'),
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
                ),
                ListTile(
                  leading: const Icon(
                    LucideIcons.logOut,
                    color: CaveColors.danger,
                  ),
                  title: const Text(
                    'مغادرة المجموعة',
                    style: TextStyle(color: CaveColors.danger),
                  ),
                  onTap: _busy ? null : () => _leave(g),
                ),
              ],
            );
          },
        );
      },
    ),
  );
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial});
  final String initial;
  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _name = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('اسم المجموعة'),
    content: TextField(controller: _name, maxLength: 80, autofocus: true),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('إلغاء'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _name.text),
        child: const Text('حفظ'),
      ),
    ],
  );
}
