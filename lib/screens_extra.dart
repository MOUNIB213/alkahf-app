import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backend.dart';
import 'models.dart';
import 'pickers.dart';
import 'screens_call.dart';
import 'screens_people.dart';
import 'screens_posts.dart';
import 'ui.dart';

/// المظهر والحركة والخصوصية والإشعارات والجلسات.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  CaveBackend get backend => widget.backend;
  bool _muteNotif = false;
  late bool _hidePresence = widget.me.hidePresence;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() => _muteNotif = p.getBool('mute_notif') ?? false);
    });
  }

  Future<void> _setBool(String key, bool value) async =>
      (await SharedPreferences.getInstance()).setBool(key, value);

  Future<void> _setTheme(ThemeMode mode) async {
    caveThemeMode.value = mode;
    await (await SharedPreferences.getInstance()).setString(
      'theme_mode',
      mode.name,
    );
  }

  /// قوائم لا يراها غيري. تتحدث مع كل حفظ لأنها تتابع حسابي الحي.
  Widget _privacyLists() => StreamBuilder<CaveUser?>(
    stream: backend.authState(),
    initialData: backend.currentUser ?? widget.me,
    builder: (context, snap) {
      final me = snap.data ?? widget.me;
      Widget tile(
        Ico ico,
        String list,
        String title,
        String hint,
        List<String> ids,
      ) => Row3D(
        ico: ico,
        title: title,
        subtitle: ids.isEmpty ? hint : '${ids.length} • $hint',
        onTap: () => editPrivateList(
          context,
          backend,
          list: list,
          title: title,
          current: ids,
        ),
      );
      return Column(
        children: [
          tile(
            Ico.star,
            'closeIds',
            'أصدقائي المقربون',
            'جمهور «المقربون» في منشوراتك القادمة',
            me.closeIds,
          ),
          tile(
            Ico.hidden,
            'storyHiddenIds',
            'إخفاء قصصي عن',
            'يسري على قصصك القادمة',
            me.storyHiddenIds,
          ),
          tile(
            Ico.stories,
            'storyMutedIds',
            'قصص مكتومة',
            'لا تظهر لك، ولا يعلم صاحبها',
            me.storyMutedIds,
          ),
        ],
      );
    },
  );

  Future<void> _signOutAll() async {
    final ok = await confirmCave(
      context,
      'الخروج من كل الأجهزة؟',
      body: 'ستحتاج تسجيل الدخول من جديد على كل جهاز.',
      action: 'خروج',
      danger: true,
    );
    if (ok && mounted) await attempt(context, backend.signOutAllDevices);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('الإعدادات')),
    body: ListView(
      children: [
        Band(
          child: Column(
            children: [
              const SectionTitle('المظهر'),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child: ValueListenableBuilder<ThemeMode>(
                  valueListenable: caveThemeMode,
                  builder: (_, mode, _) => Row(
                    spacing: 12,
                    children: [
                      for (final (value, label) in const [
                        (ThemeMode.light, 'فاتح'),
                        (ThemeMode.dark, 'داكن'),
                        (ThemeMode.system, 'النظام'),
                      ])
                        Expanded(
                          child: _ThemeChoice(
                            mode: value,
                            label: label,
                            selected: mode == value,
                            onTap: () => _setTheme(value),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: caveReduceMotion,
                builder: (_, v, _) => Switch3D(
                  ico: Ico.sparkles,
                  title: 'تقليل الحركة',
                  subtitle: 'يوقف الحركات الزخرفية، ويُحترم إعداد النظام أيضًا',
                  value: v,
                  onChanged: (x) {
                    caveReduceMotion.value = x;
                    _setBool('reduce_motion', x);
                  },
                ),
              ),
            ],
          ),
        ),
        Band(
          child: Column(
            children: [
              const SectionTitle('الخصوصية والإشعارات'),
              Switch3D(
                ico: Ico.eye,
                title: 'إخفاء حالة الاتصال وآخر ظهور',
                value: _hidePresence,
                onChanged: (x) async {
                  final ok = await attempt(
                    context,
                    () => backend.setHidePresence(x),
                  );
                  if (ok && mounted) setState(() => _hidePresence = x);
                },
              ),
              Switch3D(
                ico: Ico.mute,
                title: 'كتم الإشعارات',
                subtitle: 'رسائل ومكالمات وتعليقات وإشارات',
                value: _muteNotif,
                onChanged: (x) {
                  setState(() => _muteNotif = x);
                  _setBool('mute_notif', x);
                },
              ),
              if (!backend.isLocal) _privacyLists(),
            ],
          ),
        ),
        Band(
          child: Column(
            children: [
              const SectionTitle('الحساب'),
              Row3D(
                ico: Ico.mail,
                title: 'إعادة إرسال تأكيد البريد',
                onTap: () => attempt(
                  context,
                  backend.resendEmailVerification,
                  done: 'أُرسل رابط التأكيد إلى بريدك',
                ),
              ),
              Row3D(
                ico: Ico.logout,
                title: 'تسجيل الخروج من جميع الأجهزة',
                danger: true,
                onTap: _signOutAll,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// معاينة مصغّرة لكل مظهر بدل اسمه وحده.
class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice({
    required this.mode,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final ThemeMode mode;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  Widget _preview(bool dark) {
    final t = caveTheme(dark: dark);
    Widget bar(double w) => Container(
      width: w,
      height: 5,
      margin: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        color: t.colorScheme.onSurfaceVariant.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(5),
      ),
    );
    return Container(
      color: t.scaffoldBackgroundColor,
      padding: const EdgeInsets.all(8),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: t.colorScheme.surface,
          borderRadius: BorderRadius.circular(9),
        ),
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleAvatar(
                radius: 8,
                backgroundColor: CaveColors.primary,
              ),
              const SizedBox(height: 7),
              bar(30),
              bar(20),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            height: 92,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? context.c.primary : context.line,
                width: selected ? 3 : 1.5,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (mode != ThemeMode.dark) Expanded(child: _preview(false)),
                  if (mode != ThemeMode.light) Expanded(child: _preview(true)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              color: selected ? context.c.primary : context.ink,
            ),
          ),
        ],
      ),
    ),
  );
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

/// سجل المكالمات، وإعادة الاتصال بلمسة.
class CallsScreen extends StatelessWidget {
  const CallsScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;

  void _friends(BuildContext context) =>
      go<void>(context, FriendsScreen(backend: backend, me: me));

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.c.surface,
    appBar: AppBar(title: const Text('المكالمات')),
    body: backend.isLocal
        ? const EmptyState(ico: Ico.phone, title: 'المكالمات تحتاج Firebase')
        : StreamBuilder<List<CaveUser>>(
            stream: backend.users(),
            builder: (context, users) => StreamBuilder<List<CallDoc>>(
              stream: backend.callHistory(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return const CaveErrorState(message: 'تعذّر تحميل المكالمات');
                }
                if (!snap.hasData) return const CaveLoading(rows: 7);
                final calls = snap.data!;
                if (calls.isEmpty) {
                  return EmptyState(
                    ico: Ico.phone,
                    title: 'لا مكالمات بعد',
                    subtitle: 'اتصل بصديق صوتًا أو فيديو',
                    action: 'اختر صديقًا',
                    onAction: () => _friends(context),
                  );
                }
                final byId = {
                  for (final u in users.data ?? const <CaveUser>[]) u.id: u,
                };
                return ListView.builder(
                  itemCount: calls.length,
                  itemBuilder: (context, i) => Appear(
                    key: ValueKey(calls[i].id),
                    order: i,
                    child: _row(context, calls[i], byId),
                  ),
                );
              },
            ),
          ),
    floatingActionButton: backend.isLocal
        ? null
        : Button3D(
            'مكالمة جديدة',
            ico: Ico.phone,
            tone: Tone.mint,
            onPressed: () => _friends(context),
          ),
  );

  Widget _row(BuildContext context, CallDoc c, Map<String, CaveUser> users) {
    final outgoing = c.callerId == me.id;
    final friend = users[outgoing ? c.calleeId : c.callerId];
    final name = friend?.name ?? (outgoing ? 'مكالمة صادرة' : c.callerName);
    final missed = c.status == 'missed' || c.status == 'rejected';
    final color = missed ? context.c.error : context.muted;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      leading: CaveAvatar(
        name: name,
        avatarB64: friend?.avatarB64,
        radius: 26,
        online: friend?.isOnline ?? false,
      ),
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Row(
        children: [
          Icon(
            outgoing ? LucideIcons.arrowUpRight : LucideIcons.arrowDownLeft,
            size: 16,
            color: color,
            semanticLabel: outgoing ? 'صادرة' : 'واردة',
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              '${callStatusLabel(c)} • ${timeAgo(c.createdAt)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: color),
            ),
          ),
        ],
      ),
      trailing: friend == null
          ? null
          : Round3D(
              tooltip: c.video ? 'اتصل فيديو' : 'اتصل صوتًا',
              ico: c.video ? Ico.video : Ico.phone,
              size: 42,
              onPressed: () =>
                  startCall(context, backend, friend, video: c.video),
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
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.c.surface,
    appBar: AppBar(title: const Text('المحفوظة')),
    body: StreamBuilder<List<Post>>(
      stream: backend.savedPosts(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const CaveErrorState(message: 'تعذّر تحميل المحفوظات');
        }
        if (!snap.hasData) return const CaveLoading(rows: 6);
        final saved = [
          for (final p in snap.data!)
            if (p.savedBy.contains(me.id)) p,
        ];
        if (saved.isEmpty) {
          return const EmptyState(
            ico: Ico.bookmark,
            title: 'لا منشورات محفوظة',
            subtitle: 'اضغط «حفظ» تحت أي منشور لتجده هنا',
          );
        }
        return ListView.builder(
          itemCount: saved.length,
          itemBuilder: (context, i) {
            final p = saved[i];
            final bytes = b64Bytes(p.imageB64);
            return Appear(
              key: ValueKey(p.id),
              order: i,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox.square(
                    dimension: 60,
                    child: bytes == null
                        ? ColoredBox(
                            color: context.soft,
                            child: const Center(
                              child: Icon3D(Ico.edit, size: 34),
                            ),
                          )
                        : Image.memory(
                            bytes,
                            fit: BoxFit.cover,
                            cacheWidth: 180,
                          ),
                  ),
                ),
                title: Text(
                  p.text.isEmpty ? 'صورة' : p.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text('${p.authorName} • ${timeAgo(p.createdAt)}'),
                onTap: () => go<void>(
                  context,
                  PostScreen(
                    backend: backend,
                    me: me,
                    postId: p.id,
                    restricted: p.isRestricted,
                  ),
                ),
                trailing: IconButton(
                  tooltip: 'إزالة من المحفوظات',
                  icon: const Icon(LucideIcons.bookmarkX),
                  onPressed: () =>
                      attempt(context, () => backend.toggleSavePost(p)),
                ),
              ),
            );
          },
        );
      },
    ),
  );
}
