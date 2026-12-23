import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'models.dart';
import 'pickers.dart';
import 'screens_chat.dart';
import 'screens_extra.dart';
import 'screens_nearby.dart';
import 'theme.dart';
import 'ui.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حسابي')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 110),
        children: [
          Container(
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
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  CaveAvatar(
                    name: me.name,
                    avatarB64: me.avatarB64,
                    radius: 46,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    me.name,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    me.email,
                    style: const TextStyle(color: Color(0xFFCFE0F5)),
                  ),
                  if (me.bio.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      me.bio,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      Chip(
                        avatar: Icon(
                          me.isAdmin
                              ? LucideIcons.shieldCheck
                              : LucideIcons.user,
                          size: 16,
                        ),
                        label: Text(me.isAdmin ? 'مدير الكهف' : 'عضو'),
                      ),
                      Chip(
                        avatar: const Icon(LucideIcons.lock, size: 16),
                        label: Text(backend.modeLabel),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _Tile(
            icon: LucideIcons.pencil,
            title: 'تعديل الملف الشخصي',
            subtitle: 'الاسم والنبذة والصورة',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => EditProfileScreen(backend: backend, me: me),
              ),
            ),
          ),
          if (me.isAdmin && !backend.isLocal) ...[
            const SizedBox(height: 10),
            StreamBuilder<List<CaveUser>>(
              stream: backend.pendingUsers(),
              builder: (context, snap) {
                final count = snap.data?.length ?? 0;
                return _Tile(
                  icon: LucideIcons.userPlus,
                  title: 'إدارة الدائرة',
                  subtitle: count == 0
                      ? 'طلبات الانضمام ورموز الدعوة'
                      : '$count طلب انضمام بانتظارك',
                  badge: count,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdminScreen(backend: backend),
                    ),
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: 10),
          _Tile(
            icon: LucideIcons.video,
            title: 'المكالمات الصوتية والفيديو',
            subtitle: 'اختر صديقًا واضغط «صوتية» أو «فيديو»',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => FriendsScreen(backend: backend, me: me),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _Tile(
            icon: LucideIcons.bluetooth,
            title: 'قريب بلا نت',
            subtitle: 'رسائل مباشرة مع صديق قريب عبر البلوتوث والواي فاي',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => NearbyScreen(me: me)),
            ),
          ),
          const SizedBox(height: 10),
          _Tile(
            icon: LucideIcons.bookmark,
            title: 'المنشورات المحفوظة',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SavedPostsScreen(backend: backend, me: me),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _Tile(
            icon: LucideIcons.users,
            title: 'الأصدقاء',
            subtitle: 'كل أعضاء الدائرة المعتمدين',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => FriendsScreen(backend: backend, me: me),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _Tile(
            icon: LucideIcons.settings,
            title: 'الإعدادات',
            subtitle: 'المظهر والحركة والخصوصية والإشعارات',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SettingsScreen(backend: backend, me: me),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _Tile(
            icon: LucideIcons.logOut,
            title: 'تسجيل الخروج',
            onTap: () => backend.signOut(),
          ),
          const SizedBox(height: 22),
          const Text(
            'الكهف مكان خاص: لا يرى منشوراتك ورسائلك إلا أعضاء الدائرة المعتمدون، وقواعد الحماية مفروضة في قاعدة البيانات نفسها لا في الواجهة فقط.',
            style: TextStyle(color: CaveColors.muted, height: 1.6),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.badge = 0,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final int badge;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFE7F0FD),
          child: Icon(icon, color: CaveColors.primary),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing: badge > 0
            ? Badge(
                label: Text('$badge'),
                child: const Icon(LucideIcons.chevronLeft),
              )
            : const Icon(LucideIcons.chevronLeft),
        onTap: onTap,
      ),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final _name = TextEditingController(text: widget.me.name);
  late final _bio = TextEditingController(text: widget.me.bio);
  String? _avatarB64;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await widget.backend.updateProfile(
        name: _name.text,
        bio: _bio.text,
        avatarB64: _avatarB64,
      );
      if (mounted) {
        showCaveOk(context, 'حُفظ ملفك');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showCaveError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تعديل الملف الشخصي')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Stack(
              children: [
                CaveAvatar(
                  name: widget.me.name,
                  avatarB64: _avatarB64 ?? widget.me.avatarB64,
                  radius: 52,
                ),
                PositionedDirectional(
                  end: 0,
                  bottom: 0,
                  child: CircleAvatar(
                    backgroundColor: CaveColors.primary,
                    child: IconButton(
                      icon: const Icon(
                        LucideIcons.camera,
                        color: Colors.white,
                        size: 19,
                      ),
                      onPressed: () async {
                        try {
                          final b64 = await pickImageB64();
                          if (b64 != null) setState(() => _avatarB64 = b64);
                        } catch (e) {
                          if (context.mounted) showCaveError(context, e);
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          TextField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'الاسم',
              prefixIcon: Icon(LucideIcons.user),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _bio,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'نبذة قصيرة',
              prefixIcon: Icon(LucideIcons.pencil),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _busy ? null : _save,
            icon: const Icon(LucideIcons.check),
            label: Text(_busy ? 'جارٍ الحفظ…' : 'احفظ'),
          ),
        ],
      ),
    );
  }
}

/// إدارة منيب: الطلبات والأعضاء والدعوات وسجل القرارات.
/// الصلاحية مفروضة في firestore.rules؛ إخفاء الشاشة ليس هو الحماية.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key, required this.backend});
  final CaveBackend backend;
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

const _statusLabels = {
  'pending': 'بانتظار القبول',
  'approved': 'معتمد',
  'rejected': 'مرفوض',
  'suspended': 'معلّق',
  'banned': 'محظور',
};

class _AdminScreenState extends State<AdminScreen> {
  CaveBackend get backend => widget.backend;
  final _emails = <String, Future<String>>{};
  int _maxUses = 1;
  int _days = 7;

  @override
  void initState() {
    super.initState();
    backend.purgeLegacyPrivateFields().then((n) {
      if (n > 0 && mounted) {
        showCaveOk(context, 'أُخفي بريد $n من الأعضاء عن بقية الأعضاء');
      }
    }, onError: (Object e) => debugPrint('legacy purge: $e'));
  }

  Future<void> _setStatus(
    CaveUser user,
    String status, {
    bool confirm = true,
  }) async {
    if (confirm) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('${user.name}: ${_statusLabels[status]}؟'),
          content: const Text('يُسجَّل القرار باسمك في سجل الإدارة.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('تأكيد'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    try {
      await backend.setUserStatus(user.id, status);
      if (mounted) {
        showCaveOk(context, '${user.name}: ${_statusLabels[status]}');
      }
    } catch (e) {
      if (mounted) showCaveError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إدارة الدائرة'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'الطلبات'),
              Tab(text: 'الأعضاء'),
              Tab(text: 'البلاغات'),
              Tab(text: 'الدعوات'),
              Tab(text: 'السجل'),
            ],
          ),
        ),
        body: TabBarView(
          children: [_requests(), _members(), _reports(), _invites(), _audit()],
        ),
      ),
    );
  }

  /// حالات التحميل والخطأ والفراغ موحّدة لكل التبويبات.
  Widget _list<T>(
    Stream<List<T>> stream, {
    required String empty,
    required Widget Function(T) item,
    Widget? header,
  }) => StreamBuilder<List<T>>(
    stream: stream,
    builder: (context, snap) {
      final items = snap.data ?? <T>[];
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ?header,
          if (snap.hasError)
            CaveErrorState(message: '${snap.error}')
          else if (!snap.hasData)
            const CaveLoading()
          else if (items.isEmpty)
            EmptyState(icon: LucideIcons.check, title: empty)
          else
            for (final e in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(child: item(e)),
              ),
        ],
      );
    },
  );

  late final _counts = backend.adminCounts();

  /// أعداد حقيقية من الخادم. القصص والمجموعات خاصة بأصحابها فلا يعدّها المدير.
  Widget _counters() => FutureBuilder<Map<String, int>>(
    future: _counts,
    builder: (context, snap) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: snap.hasError
          ? const Text('تعذّر جلب الأعداد')
          : Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in (snap.data ?? const <String, int>{}).entries)
                  Chip(label: Text('${e.key}: ${e.value}')),
              ],
            ),
    ),
  );

  Future<void> _closeReport(Report r, bool remove) async {
    final ok = await confirmCave(
      context,
      remove ? 'حذف المحتوى المبلّغ عنه؟' : 'إغلاق البلاغ دون حذف؟',
      body: 'يُسجَّل القرار باسمك في سجل الإدارة.',
      danger: remove,
    );
    if (!ok) return;
    try {
      await backend.closeReport(r, removeContent: remove);
      if (mounted) showCaveOk(context, 'أُغلق البلاغ');
    } catch (e) {
      if (mounted) showCaveError(context, e);
    }
  }

  /// الرسائل لا يقرؤها المدير ولا يحذفها: الإجراء على العضو من تبويب الأعضاء.
  Widget _reports() => _list<Report>(
    backend.openReports(),
    empty: 'لا بلاغات مفتوحة',
    item: (r) => Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${Report.kinds[r.kind] ?? r.kind} • ${r.targetAuthorName}',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          Text(
            '${Report.reasons[r.reason] ?? r.reason} • '
            'أبلغ ${r.reporterName} ${timeAgo(r.at)}',
            style: const TextStyle(color: CaveColors.muted, fontSize: 13),
          ),
          if (r.note.isNotEmpty) Text('التوضيح: ${r.note}'),
          if (r.excerpt.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'النص كما أرسله المبلّغ (لم يتحقق منه الخادم):',
              style: TextStyle(color: CaveColors.muted, fontSize: 12),
            ),
            Text('«${r.excerpt}»'),
          ],
          OverflowBar(
            children: [
              TextButton(
                onPressed: () => _closeReport(r, false),
                child: const Text('إغلاق دون حذف'),
              ),
              if (const ['post', 'comment', 'story'].contains(r.kind))
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: CaveColors.danger,
                  ),
                  onPressed: () => _closeReport(r, true),
                  child: const Text('حذف المحتوى'),
                ),
            ],
          ),
        ],
      ),
    ),
  );

  Future<void> _revokeSessions(CaveUser user) async {
    final ok = await confirmCave(
      context,
      'إنهاء كل جلسات ${user.name}؟',
      body: 'يُطلب منه تسجيل الدخول من جديد على كل أجهزته.',
      action: 'إنهاء الجلسات',
      danger: true,
    );
    if (!ok) return;
    try {
      await backend.revokeSessions(user);
      if (mounted) showCaveOk(context, 'أُنهيت جلسات ${user.name}');
    } catch (e) {
      if (mounted) showCaveError(context, e);
    }
  }

  Widget _requests() => _list<CaveUser>(
    backend.pendingUsers(),
    empty: 'لا طلبات معلقة',
    header: _counters(),
    item: (user) => ListTile(
      leading: CaveAvatar(name: user.name, avatarB64: user.avatarB64),
      title: Text(
        user.name,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: FutureBuilder<String>(
        future: _emails.putIfAbsent(
          user.id,
          () => backend.contactEmail(user.id),
        ),
        builder: (_, snap) =>
            Text(snap.hasError ? 'تعذّر جلب البريد' : (snap.data ?? '…')),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(LucideIcons.x, color: CaveColors.danger),
            tooltip: 'رفض',
            onPressed: () => _setStatus(user, 'rejected'),
          ),
          IconButton(
            icon: const Icon(LucideIcons.check, color: CaveColors.confirm),
            tooltip: 'قبول',
            onPressed: () => _setStatus(user, 'approved', confirm: false),
          ),
        ],
      ),
    ),
  );

  Widget _members() => _list<CaveUser>(
    backend.allMembers(),
    empty: 'لا أعضاء بعد',
    item: (user) => ListTile(
      leading: CaveAvatar(
        name: user.name,
        avatarB64: user.avatarB64,
        online: user.isOnline,
      ),
      title: Text(
        user.name,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: Text(
        '${_statusLabels[user.status] ?? user.status}'
        '${user.isAdmin ? ' • مدير' : ''}',
      ),
      trailing: user.id == backend.currentUser?.id
          ? null
          : PopupMenuButton<String>(
              tooltip: 'تغيير الحالة',
              onSelected: (action) => action == 'revoke'
                  ? _revokeSessions(user)
                  : _setStatus(user, action),
              itemBuilder: (_) => [
                for (final (status, label) in const [
                  ('approved', 'اعتماد / إعادة تفعيل'),
                  ('suspended', 'تعليق مؤقت'),
                  ('banned', 'حظر'),
                ])
                  if (status != user.status)
                    PopupMenuItem(value: status, child: Text(label)),
                const PopupMenuItem(
                  value: 'revoke',
                  child: Text('إنهاء كل جلساته'),
                ),
              ],
            ),
    ),
  );

  Future<void> _createInvite() async {
    try {
      final code = await backend.createInvite(
        maxUses: _maxUses,
        validFor: _days == 0 ? null : Duration(days: _days),
      );
      await Clipboard.setData(ClipboardData(text: code));
      if (mounted) showCaveOk(context, 'رمز جديد: $code — نُسخ');
    } catch (e) {
      if (mounted) showCaveError(context, e);
    }
  }

  Widget _invites() => _list<Invite>(
    backend.invites(),
    empty: 'لا رموز بعد',
    header: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'من يسجل برمز صالح يدخل فورًا دون انتظار موافقة.',
          style: TextStyle(color: CaveColors.muted),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: _maxUses,
                decoration: const InputDecoration(labelText: 'عدد الأشخاص'),
                items: [
                  for (final n in const [1, 5, 10])
                    DropdownMenuItem(value: n, child: Text('$n')),
                ],
                onChanged: (v) => setState(() => _maxUses = v ?? 1),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: _days,
                decoration: const InputDecoration(labelText: 'الصلاحية'),
                items: const [
                  DropdownMenuItem(value: 1, child: Text('يوم')),
                  DropdownMenuItem(value: 7, child: Text('أسبوع')),
                  DropdownMenuItem(value: 30, child: Text('شهر')),
                  DropdownMenuItem(value: 0, child: Text('بلا انتهاء')),
                ],
                onChanged: (v) => setState(() => _days = v ?? 7),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: _createInvite,
          icon: const Icon(LucideIcons.keyRound),
          label: const Text('أنشئ رمز دعوة وانسخه'),
        ),
        const SizedBox(height: 14),
      ],
    ),
    item: (invite) => ListTile(
      leading: Icon(
        invite.isUsable ? LucideIcons.keyRound : LucideIcons.x,
        color: invite.isUsable ? CaveColors.accent : CaveColors.muted,
      ),
      title: Text(
        invite.code,
        style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.4),
      ),
      subtitle: Text(
        '${invite.revoked
            ? 'ملغى'
            : invite.uses >= invite.maxUses
            ? 'استُعمل بالكامل'
            : invite.isExpired
            ? 'انتهت صلاحيته'
            : 'متاح'} • ${invite.uses}/${invite.maxUses}',
      ),
      trailing: !invite.isUsable
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'نسخ',
                  icon: const Icon(LucideIcons.copy),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: invite.code));
                    if (mounted) showCaveOk(context, 'نُسخ الرمز');
                  },
                ),
                IconButton(
                  tooltip: 'إلغاء الرمز',
                  icon: const Icon(LucideIcons.ban, color: CaveColors.danger),
                  onPressed: () async {
                    try {
                      await backend.revokeInvite(invite.code);
                    } catch (e) {
                      if (mounted) showCaveError(context, e);
                    }
                  },
                ),
              ],
            ),
    ),
  );

  Widget _audit() => _list<AuditEntry>(
    backend.auditLog(),
    empty: 'لا قرارات مسجّلة بعد',
    item: (e) => ListTile(
      leading: const Icon(LucideIcons.shieldCheck, color: CaveColors.primary),
      title: Text(switch (e.action) {
        'report_removed' => 'بلاغ عن ${e.targetName}: حُذف المحتوى',
        'report_dismissed' => 'بلاغ عن ${e.targetName}: أُغلق دون حذف',
        'revoke_sessions' => '${e.targetName}: أُنهيت جلساته',
        _ =>
          '${e.targetName}: ${_statusLabels[e.fromStatus] ?? e.fromStatus}'
              ' ← ${_statusLabels[e.toStatus] ?? e.toStatus}',
      }),
      subtitle: Text('${e.actorName} • ${timeAgo(e.at)}'),
    ),
  );
}
