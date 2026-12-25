import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/arch.dart';
import '../../../core/design/components.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/gen/strings.dart';

/// الانتظار عند الباب. ليست طريقًا مسدودًا: رمز دعوة، تحديث، إعادة إرسال، خروج.
class PendingScreen extends StatefulWidget {
  const PendingScreen({
    super.key,
    required this.emailVerified,
    required this.onRefresh,
    required this.onRedeem,
    required this.onResend,
    required this.onSignOut,
    this.resendIn = 0,
    this.busy = false,
    this.note,
  });
  final bool emailVerified;
  final VoidCallback onRefresh, onResend, onSignOut;
  final ValueChanged<String> onRedeem;

  /// ثوانٍ متبقية قبل السماح بإعادة الإرسال.
  final int resendIn;
  final bool busy;

  /// ما حدث للطلب ويهم صاحبه: أُرسل من جديد، أو رُفض رمز الدعوة.
  final String? note;

  @override
  State<PendingScreen> createState() => _PendingScreenState();
}

class _PendingScreenState extends State<PendingScreen> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _redeem() {
    final code = _code.text.trim();
    if (code.isNotEmpty) widget.onRedeem(code);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: t.surface,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // الباب من بعيد: مضاء، لكنك لم تدخل بعد.
            SizedBox(
              height: top + 176,
              width: double.infinity,
              child: ClipRect(
                child: LayoutBuilder(
                  builder: (_, b) => CustomPaint(
                    painter: CavePainter(
                      tokens: t,
                      opening: Rect.fromLTWH(
                        b.maxWidth / 2 - 56,
                        top + 58,
                        112,
                        140,
                      ),
                      depth: 13,
                      lantern: 24,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RisingText(
                      s.pendingTitle,
                      style: CaveType.heading.copyWith(color: t.ink),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.pendingBody,
                      style: CaveType.body.copyWith(
                        color: t.inkSoft,
                        fontSize: 15,
                      ),
                    ),
                    if (widget.note != null)
                      Container(
                        margin: const EdgeInsets.only(top: 14),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: t.amberTint,
                          borderRadius: BorderRadius.circular(
                            CaveSpace.rControl,
                          ),
                        ),
                        child: Text(
                          widget.note!,
                          style: CaveType.body.copyWith(
                            color: t.amberInk,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    _Step(done: true, title: s.pendingStepSent),
                    _Step(
                      done: widget.emailVerified,
                      title: s.pendingStepEmail,
                      note: widget.emailVerified
                          ? null
                          : s.pendingStepEmailTodo,
                      action: widget.emailVerified
                          ? null
                          : widget.resendIn > 0
                          ? s.resendIn(widget.resendIn)
                          : s.resendEmail,
                      onAction: widget.resendIn > 0 ? null : widget.onResend,
                    ),
                    _Step(
                      done: false,
                      title: s.pendingStepReview,
                      note: s.pendingStepReviewTodo,
                      last: true,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.haveInvite,
                      style: CaveType.title.copyWith(color: t.ink),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _code,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.end,
                            style: CaveType.body.copyWith(
                              color: t.ink,
                              height: 1.4,
                            ),
                            decoration: InputDecoration(
                              hintText: s.inviteCode,
                              hintTextDirection: TextDirection.rtl,
                              prefixIcon: const Icon(
                                LucideIcons.ticket,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 84,
                          child: CaveButton(
                            s.useInvite,
                            onTap: widget.busy ? null : _redeem,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    CaveButton(
                      s.refreshStatus,
                      icon: LucideIcons.refreshCw,
                      tone: CaveTone.quiet,
                      busy: widget.busy,
                      onTap: widget.onRefresh,
                    ),
                    const SizedBox(height: 4),
                    LabeledIcon(
                      icon: LucideIcons.logOut,
                      label: s.signOut,
                      width: 120,
                      color: t.inkSoft,
                      onTap: widget.onSignOut,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.done,
    required this.title,
    this.note,
    this.action,
    this.onAction,
    this.last = false,
  });
  final bool done, last;
  final String title;
  final String? note, action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? t.goTint : t.amberTint,
                ),
                child: Icon(
                  done ? LucideIcons.check : LucideIcons.clock,
                  size: 16,
                  color: done ? t.go : t.amberInk,
                ),
              ),
              if (!last) Expanded(child: Container(width: 2, color: t.line)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: CaveType.title.copyWith(color: t.ink)),
                  if (note != null)
                    Text(
                      note!,
                      style: CaveType.caption.copyWith(color: t.inkMute),
                    ),
                  if (action != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: IntrinsicWidth(
                        child: CaveButton(
                          action!,
                          dense: true,
                          icon: LucideIcons.mail,
                          tone: CaveTone.quiet,
                          onTap: onAction,
                        ),
                      ),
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
