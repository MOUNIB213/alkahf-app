import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'models.dart';
import 'screens_chat.dart';
import 'screens_extra.dart';
import 'screens_nearby.dart';
import 'screens_stories.dart';
import 'ui.dart';

/// حسابي: غلاف وصورة، شبكة اختصارات مجسّمة، ثم منشوراتي.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.backend, required this.me});
  final CaveBackend backend;
  final CaveUser me;

  Future<void> _signOut(BuildContext context) async {
    final ok = await confirmCave(
      context,
      'تسجيل الخروج؟',
      action: 'خروج',
      danger: true,
    );
    if (ok && context.mounted) await attempt(context, backend.signOut);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      toolbarHeight: 64,
      title: const Text('حسابي'),
      actions: [
        Round3D(
          tooltip: 'الإعدادات',
          ico: Ico.settings,
          size: 42,
          onPressed: () =>
              go<void>(context, SettingsScreen(backend: backend, me: me)),
        ),
        const SizedBox(width: 12),
      ],
    ),
    body: ListView(
      children: [
        ProfileHeader(
          user: me,
          line: '${me.email} • ${me.isAdmin ? 'مدير الكهف' : 'عضو'}',
          children: [
            const SizedBox(height: 16),
            Button3D(
              'تعديل الملف الشخصي',
              ico: Ico.edit,
              onPressed: () => go<void>(
                context,
                EditProfileScreen(backend: backend, me: me),
                up: true,
              ),
            ),
          ],
        ),
        Band(child: _shortcuts(context)),
        RecentPostsOf(
          backend: backend,
          me: me,
          userId: me.id,
          title: 'أحدث منشوراتي',
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
          child: Text(
            'مكان خاص: لا يرى منشوراتك ورسائلك إلا أعضاء الدائرة المعتمدون، '
            'وقواعد الحماية مفروضة في قاعدة البيانات نفسها لا في الواجهة فقط. '
            '(${backend.modeLabel})',
            style: TextStyle(color: context.muted, fontSize: 13.5, height: 1.6),
          ),
        ),
      ],
    ),
  );

  Widget _shortcuts(BuildContext context) {
    void open(Widget screen) => go<void>(context, screen);
    Widget tile(Ico ico, String label, VoidCallback onTap, [int badge = 0]) =>
        Round3D(
          tooltip: label,
          caption: label,
          ico: ico,
          size: 60,
          badge: badge,
          onPressed: onTap,
        );
    final tiles = [
      tile(
        Ico.users,
        'الأصدقاء',
        () => open(FriendsScreen(backend: backend, me: me)),
      ),
      tile(
        Ico.phone,
        'المكالمات',
        () => open(CallsScreen(backend: backend, me: me)),
      ),
      tile(
        Ico.bookmark,
        'المحفوظة',
        () => open(SavedPostsScreen(backend: backend, me: me)),
      ),
      tile(
        Ico.archive,
        'أرشيف قصصي',
        () => open(StoryArchiveScreen(backend: backend, me: me)),
      ),
      tile(Ico.antenna, 'قريب بلا نت', () => open(NearbyScreen(me: me))),
      if (me.isAdmin && !backend.isLocal)
        StreamBuilder<List<CaveUser>>(
          stream: backend.pendingUsers(),
          builder: (context, snap) => tile(
            Ico.shield,
            'إدارة الدائرة',
            () => open(AdminScreen(backend: backend)),
            snap.data?.length ?? 0,
          ),
        ),
      tile(
        Ico.settings,
        'الإعدادات',
        () => open(SettingsScreen(backend: backend, me: me)),
      ),
      tile(Ico.logout, 'خروج', () => _signOut(context)),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final columns = box.maxWidth ~/ 88;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Wrap(
            runSpacing: 18,
            children: [
              for (final (i, t) in tiles.indexed)
                SizedBox(
                  width: box.maxWidth / columns.clamp(3, 8),
                  child: Appear(
                    order: i,
                    scale: .7,
                    curve: Curves.easeOutBack,
                    child: Center(child: t),
                  ),
                ),
            ],
          ),
        );
      },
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

  Future<void> _pick() => attempt(context, () async {
    final b64 = await pickImageB64();
    if (b64 != null && mounted) setState(() => _avatarB64 = b64);
  });

  Future<void> _save() async {
    setState(() => _busy = true);
    final ok = await attempt(
      context,
      () => widget.backend.updateProfile(
        name: _name.text,
        bio: _bio.text,
        avatarB64: _avatarB64,
      ),
      done: 'حُفظ ملفك',
    );
    if (!mounted) return;
    ok ? Navigator.pop(context) : setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.c.surface,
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
                radius: 64,
              ),
              PositionedDirectional(
                end: 0,
                bottom: 0,
                child: Round3D(
                  tooltip: 'تغيير الصورة',
                  ico: Ico.camera,
                  size: 46,
                  onPressed: _busy ? null : _pick,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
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
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'نبذة قصيرة',
            prefixIcon: Icon(LucideIcons.pencil),
          ),
        ),
        const SizedBox(height: 26),
        Button3D(_busy ? 'جارٍ الحفظ…' : 'احفظ', busy: _busy, onPressed: _save),
      ],
    ),
  );
}

const _statusLabels = {
  'pending': 'بانتظار القبول',
  'approved': 'معتمد',
  'rejected': 'مرفوض',
  'suspended': 'معلّق',
  'banned': 'محظور',
};

/// إدارة الدائرة: الطلبات والأعضاء والبلاغات والدعوات وسجل القرارات.
/// الصلاحية مفروضة في firestore.rules؛ إخفاء الشاشة ليس هو الحماية.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key, required this.backend});
  final CaveBackend backend;
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  CaveBackend get backend => widget.backend;
  late final _counts = backend.adminCounts();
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
      final ok = await confirmCave(
        context,
        '${user.name}: ${_statusLabels[status]}؟',
        body: 'يُسجَّل القرار باسمك في سجل الإدارة.',
        danger: status != 'approved',
      );
      if (!ok || !mounted) return;
    }
    await attempt(
      context,
      () => backend.setUserStatus(user.id, status),
      done: '${user.name}: ${_statusLabels[status]}',
    );
  }

  Future<void> _revokeSessions(CaveUser user) async {
    final ok = await confirmCave(
      context,
      'إنهاء كل جلسات ${user.name}؟',
      body: 'يُطلب منه تسجيل الدخول من جديد على كل أجهزته.',
      action: 'إنهاء الجلسات',
      danger: true,
    );
    if (!ok || !mounted) return;
    await attempt(
      context,
      () => backend.revokeSessions(user),
      done: 'أُنهيت جلسات ${user.name}',
    );
  }

  Future<void> _closeReport(Report r, bool remove) async {
    final ok = await confirmCave(
      context,
      remove ? 'حذف المحتوى المبلّغ عنه؟' : 'إغلاق البلاغ دون حذف؟',
      body: 'يُسجَّل القرار باسمك في سجل الإدارة.',
      danger: remove,
    );
    if (!ok || !mounted) return;
    await attempt(
      context,
      () => backend.closeReport(r, removeContent: remove),
      done: 'أُغلق البلاغ',
    );
  }

  Future<void> _memberMenu(CaveUser user) async {
    final action = await showActions(context, title: user.name, [
      for (final (status, ico, label) in const [
        ('approved', Ico.check, 'اعتماد / إعادة تفعيل'),
        ('suspended', Ico.lock, 'تعليق مؤقت'),
        ('banned', Ico.ban, 'حظر'),
      ])
        if (status != user.status)
          SheetAction(status, ico, label, danger: status == 'banned'),
      const SheetAction('revoke', Ico.logout, 'إنهاء كل جلساته', danger: true),
    ]);
    if (action == null || !mounted) return;
    await (action == 'revoke'
        ? _revokeSessions(user)
        : _setStatus(user, action));
  }

  Future<void> _copy(String code, String done) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) showCaveOk(context, done);
  }

  Future<void> _createInvite() => attempt(context, () async {
    final code = await backend.createInvite(
      maxUses: _maxUses,
      validFor: _days == 0 ? null : Duration(days: _days),
    );
    await _copy(code, 'رمز جديد: $code — نُسخ');
  });

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 5,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('إدارة الدائرة'),
        bottom: const TabBar(
          isScrollable: true,
          tabAlignment: TabAlignment.start,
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

  /// حالات التحميل والخطأ والفراغ موحّدة لكل التبويبات.
  Widget _list<T>(
    Stream<List<T>> stream, {
    required Ico ico,
    required String empty,
    required Widget Function(T) item,
    Widget? header,
  }) => StreamBuilder<List<T>>(
    stream: stream,
    builder: (context, snap) {
      final items = snap.data ?? <T>[];
      return ListView(
        children: [
          ?header,
          if (snap.hasError)
            CaveErrorState(message: '${snap.error}')
          else if (!snap.hasData)
            const CaveLoading(rows: 5)
          else if (items.isEmpty)
            EmptyState(ico: ico, title: empty)
          else
            Material(
              color: context.c.surface,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, e) in items.indexed) ...[
                    if (i > 0) const Divider(indent: 16, endIndent: 16),
                    item(e),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 24),
        ],
      );
    },
  );

  /// أعداد حقيقية من الخادم. القصص والمجموعات خاصة بأصحابها فلا يعدّها المدير.
  Widget _counters() => FutureBuilder<Map<String, int>>(
    future: _counts,
    builder: (context, snap) {
      final counts = snap.data ?? const <String, int>{};
      if (!snap.hasError && counts.isEmpty) return const SizedBox.shrink();
      return Band(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: snap.hasError
              ? const Text('تعذّر جلب الأعداد')
              : Wrap(
                  spacing: 26,
                  runSpacing: 14,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Icon3D(Ico.chart, size: 46),
                    for (final e in counts.entries)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TweenAnimationBuilder<double>(
                            tween: Tween(
                              begin: motionOff(context)
                                  ? e.value.toDouble()
                                  : 0,
                              end: e.value.toDouble(),
                            ),
                            duration: const Duration(milliseconds: 800),
                            curve: Curves.easeOutCubic,
                            builder: (_, v, _) => Text(
                              '${v.round()}',
                              style: const TextStyle(
                                fontSize: 25,
                                height: 1.2,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            e.key,
                            style: TextStyle(
                              color: context.muted,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
        ),
      );
    },
  );

  Widget _requests() => _list<CaveUser>(
    backend.pendingUsers(),
    ico: Ico.check,
    empty: 'لا طلبات معلقة',
    header: _counters(),
    item: (user) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: CaveAvatar(
        name: user.name,
        avatarB64: user.avatarB64,
        radius: 26,
      ),
      title: Text(user.name),
      subtitle: FutureBuilder<String>(
        future: _emails.putIfAbsent(
          user.id,
          () => backend.contactEmail(user.id),
        ),
        builder: (_, snap) => Text(
          snap.hasError ? 'تعذّر جلب البريد' : (snap.data ?? '…'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          Round3D(
            tooltip: 'رفض',
            icon: LucideIcons.x,
            size: 42,
            onPressed: () => _setStatus(user, 'rejected'),
          ),
          Round3D(
            tooltip: 'قبول',
            icon: LucideIcons.check,
            tone: Tone.confirm,
            size: 42,
            onPressed: () => _setStatus(user, 'approved', confirm: false),
          ),
        ],
      ),
    ),
  );

  Widget _members() => _list<CaveUser>(
    backend.allMembers(),
    ico: Ico.users,
    empty: 'لا أعضاء بعد',
    item: (user) => ListTile(
      leading: CaveAvatar(
        name: user.name,
        avatarB64: user.avatarB64,
        radius: 24,
        online: user.isOnline,
      ),
      title: Text(user.name),
      subtitle: Text(
        '${_statusLabels[user.status] ?? user.status}'
        '${user.isAdmin ? ' • مدير' : ''}',
      ),
      trailing: user.id == backend.currentUser?.id
          ? null
          : IconButton(
              tooltip: 'تغيير الحالة',
              icon: const Icon(LucideIcons.ellipsis),
              onPressed: () => _memberMenu(user),
            ),
    ),
  );

  /// الرسائل لا يقرؤها المدير ولا يحذفها: الإجراء على العضو من تبويب الأعضاء.
  Widget _reports() => _list<Report>(
    backend.openReports(),
    ico: Ico.shield,
    empty: 'لا بلاغات مفتوحة',
    item: (r) => Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon3D(Ico.flag, size: 34),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${Report.kinds[r.kind] ?? r.kind} • '
                      '${r.targetAuthorName}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16.5,
                      ),
                    ),
                    Text(
                      '${Report.reasons[r.reason] ?? r.reason} • '
                      'أبلغ ${r.reporterName} ${timeAgo(r.at)}',
                      style: TextStyle(color: context.muted, fontSize: 13.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (r.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('التوضيح: ${r.note}'),
            ),
          if (r.excerpt.isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: context.soft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'النص كما أرسله المبلّغ (لم يتحقق منه الخادم):',
                    style: TextStyle(color: context.muted, fontSize: 13),
                  ),
                  Text('«${r.excerpt}»'),
                ],
              ),
            ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              Button3D(
                'إغلاق دون حذف',
                small: true,
                tone: Tone.plain,
                onPressed: () => _closeReport(r, false),
              ),
              if (const ['post', 'comment', 'story'].contains(r.kind))
                Button3D(
                  'حذف المحتوى',
                  small: true,
                  tone: Tone.danger,
                  onPressed: () => _closeReport(r, true),
                ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _choices(
    String title,
    Map<int, String> options,
    int value,
    ValueChanged<int> onChanged,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      Wrap(
        spacing: 8,
        children: [
          for (final e in options.entries)
            ChoiceChip(
              label: Text(e.value),
              selected: e.key == value,
              onSelected: (_) => setState(() => onChanged(e.key)),
            ),
        ],
      ),
      const SizedBox(height: 10),
    ],
  );

  Widget _invites() => _list<Invite>(
    backend.invites(),
    ico: Ico.key,
    empty: 'لا رموز بعد',
    header: Band(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'من يسجل برمز صالح يدخل فورًا دون انتظار موافقة.',
              style: TextStyle(color: context.muted),
            ),
            const SizedBox(height: 14),
            _choices(
              'عدد الأشخاص',
              const {1: 'شخص', 5: '5', 10: '10'},
              _maxUses,
              (v) => _maxUses = v,
            ),
            _choices(
              'الصلاحية',
              const {1: 'يوم', 7: 'أسبوع', 30: 'شهر', 0: 'بلا انتهاء'},
              _days,
              (v) => _days = v,
            ),
            const SizedBox(height: 4),
            Button3D(
              'أنشئ رمز دعوة وانسخه',
              ico: Ico.key,
              onPressed: _createInvite,
            ),
          ],
        ),
      ),
    ),
    item: (invite) => ListTile(
      leading: Icon3D(Ico.key, size: 32, dim: !invite.isUsable),
      title: Text(
        invite.code,
        style: const TextStyle(fontWeight: FontWeight.w800),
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
                  onPressed: () => _copy(invite.code, 'نُسخ الرمز'),
                ),
                IconButton(
                  tooltip: 'إلغاء الرمز',
                  icon: Icon(LucideIcons.ban, color: context.c.error),
                  onPressed: () => attempt(
                    context,
                    () => backend.revokeInvite(invite.code),
                    done: 'أُلغي الرمز',
                  ),
                ),
              ],
            ),
    ),
  );

  Widget _audit() => _list<AuditEntry>(
    backend.auditLog(),
    ico: Ico.clock,
    empty: 'لا قرارات مسجّلة بعد',
    item: (e) => ListTile(
      leading: const Icon3D(Ico.shield, size: 32),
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
