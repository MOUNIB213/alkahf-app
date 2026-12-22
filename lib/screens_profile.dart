import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'models.dart';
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

/// إدارة منيب: قبول/رفض طلبات الانضمام + رموز دعوة لمرة واحدة.
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key, required this.backend});
  final CaveBackend backend;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إدارة الدائرة')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'طلبات الانضمام',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          StreamBuilder<List<CaveUser>>(
            stream: backend.pendingUsers(),
            builder: (context, snap) {
              final pending = snap.data ?? [];
              if (pending.isEmpty) {
                return const Card(
                  child: ListTile(
                    leading: Icon(LucideIcons.check, color: CaveColors.confirm),
                    title: Text('لا طلبات معلقة'),
                  ),
                );
              }
              return Column(
                children: [
                  for (final user in pending)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: ListTile(
                          leading: CaveAvatar(
                            name: user.name,
                            avatarB64: user.avatarB64,
                          ),
                          title: Text(
                            user.name,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Text(user.email),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(
                                  LucideIcons.x,
                                  color: CaveColors.danger,
                                ),
                                tooltip: 'رفض',
                                onPressed: () =>
                                    backend.setUserStatus(user.id, 'rejected'),
                              ),
                              IconButton(
                                icon: const Icon(
                                  LucideIcons.check,
                                  color: CaveColors.confirm,
                                ),
                                tooltip: 'قبول',
                                onPressed: () async {
                                  await backend.setUserStatus(
                                    user.id,
                                    'approved',
                                  );
                                  if (context.mounted) {
                                    showCaveOk(
                                      context,
                                      'قُبل ${user.name} في الكهف',
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 26),
          const Text(
            'رموز الدعوة',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'الرمز لمرة واحدة: من يسجل به يدخل فورًا دون انتظار موافقة.',
            style: TextStyle(color: CaveColors.muted),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () async {
              try {
                final code = await backend.createInvite();
                await Clipboard.setData(ClipboardData(text: code));
                if (context.mounted) {
                  showCaveOk(context, 'رمز جديد: $code — نُسخ، أرسله لصديقك');
                }
              } catch (e) {
                if (context.mounted) showCaveError(context, e);
              }
            },
            icon: const Icon(LucideIcons.keyRound),
            label: const Text('أنشئ رمز دعوة وانسخه'),
          ),
          const SizedBox(height: 14),
          StreamBuilder<List<Invite>>(
            stream: backend.invites(),
            builder: (context, snap) {
              final invites = snap.data ?? [];
              if (invites.isEmpty) return const SizedBox.shrink();
              return Column(
                children: [
                  for (final invite in invites)
                    Card(
                      child: ListTile(
                        leading: Icon(
                          invite.usedBy == null
                              ? LucideIcons.keyRound
                              : LucideIcons.check,
                          color: invite.usedBy == null
                              ? CaveColors.accent
                              : CaveColors.confirm,
                        ),
                        title: Text(
                          invite.code,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4,
                          ),
                        ),
                        subtitle: Text(
                          invite.usedBy == null ? 'متاح' : 'استُعمل',
                        ),
                        trailing: invite.usedBy == null
                            ? IconButton(
                                icon: const Icon(LucideIcons.share2),
                                onPressed: () => Clipboard.setData(
                                  ClipboardData(text: invite.code),
                                ),
                              )
                            : null,
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
