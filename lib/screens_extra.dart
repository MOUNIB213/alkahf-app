import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backend.dart';
import 'models.dart';
import 'pickers.dart';
import 'screens_chat.dart';
import 'screens_posts.dart';
import 'theme.dart';
import 'ui.dart';

/// إعدادات v3: مظهر فاتح/داكن/نظام، تقليل الحركة، إخفاء الحضور،
/// كتم الإشعارات، تأكيد البريد، الخروج من كل الأجهزة.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _muteNotif = false;
  late bool _hidePresence = widget.me.hidePresence;
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted)
        setState(() => _muteNotif = p.getBool('mute_notif') ?? false);
    });
  }

  Future<void> _save(String k, Object v) async {
    final p = await SharedPreferences.getInstance();
    if (v is bool) await p.setBool(k, v);
    if (v is String) await p.setString(k, v);
  }

  /// قوائم لا يراها غيري. تتحدث الشاشة مع كل حفظ لأنها تتابع حسابي الحي.
  List<Widget> _privacyLists() => [
    const Divider(),
    StreamBuilder<CaveUser?>(
      stream: widget.backend.authState(),
      initialData: widget.backend.currentUser ?? widget.me,
      builder: (context, snap) {
        final me = snap.data ?? widget.me;
        Widget tile(
          IconData icon,
          String list,
          String title,
          String hint,
          List<String> ids,
        ) => ListTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: Text(ids.isEmpty ? hint : '${ids.length} • $hint'),
          onTap: () => editPrivateList(
            context,
            widget.backend,
            list: list,
            title: title,
            current: ids,
          ),
        );
        return Column(
          children: [
            tile(
              LucideIcons.star,
              'closeIds',
              'أصدقائي المقربون',
              'جمهور «المقربون» في منشوراتك القادمة',
              me.closeIds,
            ),
            tile(
              LucideIcons.eyeOff,
              'storyHiddenIds',
              'إخفاء قصصي عن',
              'يسري على قصصك القادمة',
              me.storyHiddenIds,
            ),
            tile(
              LucideIcons.volumeX,
              'storyMutedIds',
              'قصص مكتومة',
              'لا تظهر لك، ولا يعلم صاحبها',
              me.storyMutedIds,
            ),
          ],
        );
      },
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'المظهر',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: caveThemeMode,
            builder: (_, mode, _) => SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text('فاتح'),
                  icon: Icon(LucideIcons.sun),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text('داكن'),
                  icon: Icon(LucideIcons.moon),
                ),
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text('النظام'),
                  icon: Icon(LucideIcons.smartphone),
                ),
              ],
              selected: {mode},
              onSelectionChanged: (s) {
                caveThemeMode.value = s.first;
                _save('theme_mode', s.first.name);
              },
            ),
          ),
          const SizedBox(height: 12),
          ValueListenableBuilder<bool>(
            valueListenable: caveReduceMotion,
            builder: (_, v, _) => SwitchListTile(
              title: const Text('تقليل الحركة'),
              subtitle: const Text(
                'يوقف الأنيميشن الزخرفي ويحترم إعداد النظام',
              ),
              value: v,
              onChanged: (x) {
                caveReduceMotion.value = x;
                _save('reduce_motion', x);
              },
            ),
          ),
          SwitchListTile(
            title: const Text('إخفاء حالة الاتصال وآخر ظهور'),
            value: _hidePresence,
            onChanged: (x) async {
              try {
                await widget.backend.setHidePresence(x);
                if (mounted) setState(() => _hidePresence = x);
              } catch (e) {
                if (mounted) showCaveError(context, e);
              }
            },
          ),
          SwitchListTile(
            title: const Text('كتم الإشعارات'),
            subtitle: const Text('رسائل ومكالمات وتعليقات وإشارات'),
            value: _muteNotif,
            onChanged: (x) {
              setState(() => _muteNotif = x);
              _save('mute_notif', x);
            },
          ),
          if (!widget.backend.isLocal) ..._privacyLists(),
          const Divider(),
          ListTile(
            leading: const Icon(LucideIcons.mailCheck),
            title: const Text('إعادة إرسال تأكيد البريد'),
            onTap: () async {
              try {
                await widget.backend.resendEmailVerification();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('أُرسل رابط التأكيد إلى بريدك'),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) showCaveError(context, e);
              }
            },
          ),
          ListTile(
            leading: const Icon(LucideIcons.logOut, color: CaveColors.danger),
            title: const Text('تسجيل الخروج من جميع الأجهزة'),
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('الخروج من كل الأجهزة؟'),
                  content: const Text(
                    'ستحتاج تسجيل الدخول من جديد على كل جهاز.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('إلغاء'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('خروج'),
                    ),
                  ],
                ),
              );
              if (ok != true) return;
              try {
                await widget.backend.signOutAllDevices();
              } catch (e) {
                if (context.mounted) showCaveError(context, e);
              }
            },
          ),
        ],
      ),
    );
  }
}

String callStatusLabel(CallDoc c) {
  final d = c.duration;
  if (d != null) {
    return '${d.inMinutes.toString().padLeft(2, '0')}:'
        '${(d.inSeconds % 60).toString().padLeft(2, '0')}';
  }
  return switch (c.status) {
    'rejected' => 'مرفوضة',
    'missed' => 'لم يُرد عليها',
    'accepted' => 'قُبلت',
    'ringing' => 'لم تكتمل',
    _ => c.acceptedAt > 0 ? 'انتهت' : 'أُلغيت',
  };
}

/// سجل المكالمات + بدء مكالمة من الأصدقاء.
class CallsScreen extends StatelessWidget {
  const CallsScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المكالمات')),
      body: backend.isLocal
          ? const EmptyState(
              icon: LucideIcons.phone,
              title: 'المكالمات تحتاج Firebase',
            )
          : StreamBuilder<List<CallDoc>>(
              stream: backend.callHistory(),
              builder: (context, snap) {
                final calls = snap.data ?? [];
                if (calls.isEmpty) {
                  return const EmptyState(
                    icon: LucideIcons.phoneCall,
                    title: 'لا مكالمات بعد',
                    subtitle: 'افتح صديقًا واضغط «صوتية» أو «فيديو»',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: calls.length,
                  itemBuilder: (_, i) {
                    final c = calls[i];
                    final outgoing = c.callerId == me.id;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: CaveColors.primary.withValues(
                            alpha: .12,
                          ),
                          child: Icon(
                            c.video ? LucideIcons.video : LucideIcons.phone,
                            color: CaveColors.primary,
                          ),
                        ),
                        title: Text(
                          outgoing ? 'مكالمة صادرة' : c.callerName,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          '${c.video ? 'فيديو' : 'صوتية'} • ${callStatusLabel(c)} • ${timeAgo(c.createdAt)}',
                        ),
                        trailing: Icon(
                          outgoing
                              ? LucideIcons.arrowUpRight
                              : LucideIcons.arrowDownLeft,
                          color: c.status == 'missed'
                              ? CaveColors.danger
                              : CaveColors.confirm,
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

/// المنشورات المحفوظة.
class SavedPostsScreen extends StatelessWidget {
  const SavedPostsScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المحفوظة')),
      body: StreamBuilder<List<Post>>(
        stream: backend.savedPosts(),
        builder: (context, snap) {
          final saved = (snap.data ?? [])
              .where((p) => p.savedBy.contains(me.id))
              .toList();
          if (saved.isEmpty) {
            return const EmptyState(
              icon: LucideIcons.bookmark,
              title: 'لا منشورات محفوظة',
              subtitle: 'اضغط أيقونة الحفظ على أي منشور',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: saved.length,
            itemBuilder: (_, i) {
              final p = saved[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CaveAvatar(
                    name: p.authorName,
                    avatarB64: p.authorAvatarB64,
                  ),
                  title: Text(
                    p.authorName,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    p.text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => PostScreen(
                        backend: backend,
                        me: me,
                        postId: p.id,
                        restricted: p.isRestricted,
                      ),
                    ),
                  ),
                  trailing: IconButton(
                    tooltip: 'إزالة من المحفوظات',
                    icon: const Icon(LucideIcons.bookmarkX),
                    onPressed: () => backend.toggleSavePost(p),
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
  final _selected = <String>{};
  bool _busy = false;
  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مجموعة جديدة')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'اسم المجموعة'),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<CaveUser>>(
              stream: widget.backend.users(),
              builder: (context, snap) {
                final users = (snap.data ?? [])
                    .where((u) => u.id != widget.me.id)
                    .toList();
                return ListView.builder(
                  itemCount: users.length,
                  itemBuilder: (_, i) {
                    final u = users[i];
                    return CheckboxListTile(
                      value: _selected.contains(u.id),
                      onChanged: (v) => setState(
                        () => v == true
                            ? _selected.add(u.id)
                            : _selected.remove(u.id),
                      ),
                      secondary: CaveAvatar(
                        name: u.name,
                        avatarB64: u.avatarB64,
                        online: u.isOnline,
                      ),
                      title: Text(
                        u.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                onPressed: _busy
                    ? null
                    : () async {
                        if (_title.text.trim().isEmpty || _selected.isEmpty) {
                          showCaveError(
                            context,
                            'اكتب اسمًا واختر عضوًا واحدًا على الأقل',
                          );
                          return;
                        }
                        setState(() => _busy = true);
                        try {
                          final id = await widget.backend.createGroup(
                            _title.text,
                            _selected.toList(),
                          );
                          if (!mounted) return;
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatScreen(
                                backend: widget.backend,
                                me: widget.me,
                                other: CaveUser(
                                  id: id,
                                  name: _title.text.trim(),
                                  email: '',
                                ),
                                conversationId: id,
                                isGroup: true,
                              ),
                            ),
                          );
                        } catch (e) {
                          if (mounted) showCaveError(context, e);
                        } finally {
                          if (mounted) setState(() => _busy = false);
                        }
                      },
                icon: const Icon(LucideIcons.users),
                label: const Text('إنشاء المجموعة'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
