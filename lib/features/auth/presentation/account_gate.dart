import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/providers.dart';
import '../../../core/design/arch.dart';
import '../../../core/design/components.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/tokens.dart';
import '../../../core/errors.dart';
import '../../../core/ui/feedback.dart';
import '../../../data/config.dart';
import '../../../domain/session.dart';
import '../../../l10n/gen/strings.dart';
import 'pending_screen.dart';

Future<void> contactSupport(BuildContext context) => attempt(context, () async {
  final ok = await launchUrl(
    Uri(scheme: 'mailto', path: CaveConfig.supportEmail),
  );
  if (!ok) throw CaveError.openFailed;
});

/// كل من له حساب ولم يُفتح له الباب: تجهيز، تعثر، انتظار، رفض، إيقاف، حظر.
/// لكل حالة سببها وفعلها، ولا واحدة منها طريق مسدود.
class AccountGate extends ConsumerStatefulWidget {
  const AccountGate({super.key});

  @override
  ConsumerState<AccountGate> createState() => _AccountGateState();
}

class _AccountGateState extends ConsumerState<AccountGate> {
  Timer? _tick;
  int _resendIn = 0;
  bool _busy = false;

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _signOut() =>
      attempt(context, () => ref.read(backendProvider).signOut());

  Future<void> _resend(String email) async {
    final sent = await attempt(
      context,
      () => ref.read(backendProvider).resendEmailVerification(),
      done: CaveStrings.of(context).resendDone(email),
    );
    if (!sent || !mounted) return;
    setState(() => _resendIn = 60);
    _tick = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendIn <= 1) timer.cancel();
      setState(() => _resendIn--);
    });
  }

  Future<void> _once(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    await attempt(context, action);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = CaveStrings.of(context);
    final b = ref.read(backendProvider);
    final async = ref.watch(sessionProvider);
    final session = async.value;
    final error = session?.error ?? (session == null ? async.error : null);
    if (error != null) {
      return _DoorMessage(
        title: s.failedTitle,
        body: caveErrorText(s, error),
        dark: true,
        action: s.retry,
        actionIcon: LucideIcons.refreshCw,
        onAction: () => session == null
            ? ref.invalidate(sessionProvider)
            : b.retrySession(),
        onSignOut: _signOut,
      );
    }
    final user = session?.user;
    if (user == null) {
      return _Preparing(
        canLeave: session?.stage == SessionStage.preparing,
        onRetry: b.retrySession,
        onSignOut: _signOut,
      );
    }
    if (user.status == 'pending') {
      return PendingScreen(
        emailVerified: session!.emailVerified,
        note: switch (session.note) {
          SessionNote.requestRecreated => s.pendingRecreated,
          SessionNote.inviteRejected => s.pendingInviteRejected,
          null => null,
        },
        busy: _busy,
        resendIn: _resendIn,
        onResend: () => _resend(session.email),
        onRedeem: (code) => _once(() => b.redeemInvite(code)),
        onRefresh: () => _once(() async {
          await b.refreshAccount();
          // إن بقي معلقًا فالضغطة وصلت، والقرار لم يصدر بعد.
          if (context.mounted && ref.read(meProvider)?.status == 'pending') {
            showCaveToast(context, s.pendingStill);
          }
        }),
        onSignOut: _signOut,
      );
    }
    final (title, body) = switch (user.status) {
      'rejected' => (s.rejectedTitle, s.rejectedBody),
      'suspended' => (s.suspendedTitle, s.suspendedBody),
      'banned' => (s.bannedTitle, s.bannedBody),
      // معتمد: حارس المسارات ينقله إلى الداخل في الإطار التالي.
      _ => ('', ''),
    };
    if (title.isEmpty) return const _Preparing();
    return _DoorMessage(
      title: title,
      body: body,
      dark: true,
      action: s.contactSupport,
      actionIcon: LucideIcons.mail,
      onAction: () => contactSupport(context),
      onSignOut: _signOut,
    );
  }
}

/// أول ثوانٍ بعد الفتح. إن طالت (شبكة ضعيفة) يظهر مخرج.
class _Preparing extends StatefulWidget {
  const _Preparing({this.canLeave = false, this.onRetry, this.onSignOut});
  final bool canLeave;
  final VoidCallback? onRetry, onSignOut;

  @override
  State<_Preparing> createState() => _PreparingState();
}

class _PreparingState extends State<_Preparing> {
  bool _slow = false;
  late final Timer _timer = Timer(const Duration(seconds: 6), () {
    if (mounted) setState(() => _slow = true);
  });

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = CaveStrings.of(context);
    final slow = _slow && widget.canLeave;
    return _DoorMessage(
      title: s.preparingTitle,
      body: slow ? s.errOffline : s.preparingBody,
      action: slow ? s.retry : null,
      actionIcon: LucideIcons.refreshCw,
      onAction: widget.onRetry,
      onSignOut: slow ? widget.onSignOut : null,
    );
  }
}

class _DoorMessage extends StatelessWidget {
  const _DoorMessage({
    required this.title,
    required this.body,
    this.action,
    this.actionIcon,
    this.onAction,
    this.onSignOut,
    this.dark = false,
  });
  final String title, body;
  final String? action;
  final IconData? actionIcon;
  final VoidCallback? onAction, onSignOut;

  /// الباب مغلق: الفانوس مطفأ.
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    return Scaffold(
      backgroundColor: t.surface,
      body: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Column(
              children: [
                SizedBox(
                  height: (box.maxHeight * .44).clamp(230, 420),
                  width: double.infinity,
                  child: ClipRect(
                    child: LayoutBuilder(
                      builder: (_, b) => CustomPaint(
                        painter: CavePainter(
                          tokens: t,
                          opening: Rect.fromLTWH(
                            b.maxWidth / 2 - 72,
                            b.maxHeight - 176,
                            144,
                            230,
                          ),
                          lantern: dark ? 0 : 26,
                          light: dark ? 0 : 1,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: Column(
                      children: [
                        Semantics(
                          liveRegion: true,
                          child: RisingText(
                            title,
                            align: TextAlign.center,
                            style: CaveType.heading.copyWith(color: t.ink),
                          ),
                        ),
                        const SizedBox(height: 8),
                        BalancedText(
                          body,
                          style: CaveType.body.copyWith(color: t.inkSoft),
                        ),
                        if (action != null) ...[
                          const SizedBox(height: 24),
                          CaveButton(
                            action!,
                            icon: actionIcon,
                            onTap: onAction,
                          ),
                        ],
                        if (onSignOut != null) ...[
                          const SizedBox(height: 8),
                          LabeledIcon(
                            icon: LucideIcons.logOut,
                            label: s.signOut,
                            width: 120,
                            color: t.inkSoft,
                            onTap: onSignOut,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
