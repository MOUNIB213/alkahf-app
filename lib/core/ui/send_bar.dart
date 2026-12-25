import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/strings.dart';
import '../design/motion.dart';
import '../design/pressable.dart';
import '../design/tokens.dart';

/// شريط الكتابة أسفل المحادثة والتعليقات. الأخضر يعني شيئًا واحدًا: يُرسل.
class SendBar extends StatelessWidget {
  const SendBar({
    super.key,
    required this.controller,
    required this.hint,
    required this.onSend,
    this.focus,
    this.busy = false,
    this.maxLength = 4000,
    this.onChanged,
    this.leading,
    this.above,
    this.onRecord,
    this.enabled = true,
  });
  final TextEditingController controller;
  final FocusNode? focus;
  final String hint;
  final VoidCallback onSend;
  final ValueChanged<String>? onChanged;
  final bool busy, enabled;
  final int maxLength;
  final Widget? leading, above;

  /// حين يكون الحقل فارغًا يصير الزر ميكروفونًا.
  final VoidCallback? onRecord;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    return SendBarFrame(
      above: above,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final writing = controller.text.trim().isNotEmpty;
          final record = !writing && onRecord != null;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 4)],
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focus,
                  enabled: enabled,
                  minLines: 1,
                  maxLines: 5,
                  maxLength: maxLength,
                  onChanged: onChanged,
                  style: CaveType.body.copyWith(color: t.ink, height: 1.4),
                  decoration: InputDecoration(hintText: hint, counterText: ''),
                ),
              ),
              const SizedBox(width: 8),
              SendButton(
                icon: record ? LucideIcons.mic : LucideIcons.send,
                label: record ? s.recordVoice : s.send,
                go: writing,
                busy: busy,
                onTap: !enabled || busy
                    ? null
                    : record
                    ? onRecord
                    : writing
                    ? onSend
                    : null,
              ),
            ],
          );
        },
      ),
    );
  }
}

class SendBarFrame extends StatelessWidget {
  const SendBarFrame({super.key, required this.child, this.above});
  final Widget child;
  final Widget? above;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: t.surface,
          border: Border(top: BorderSide(color: t.line)),
        ),
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [?above, child],
          ),
        ),
      ),
    );
  }
}

class SendButton extends StatelessWidget {
  const SendButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.go = true,
    this.busy = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool go, busy;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final fg = go ? t.onGo : t.inkSoft;
    return CavePressable(
      onTap: onTap,
      label: label,
      ink: fg,
      child: AnimatedContainer(
        duration: CaveMotion.off(context) ? Duration.zero : CaveMotion.press,
        curve: CaveMotion.curve,
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: go ? t.go : t.sunken,
          borderRadius: BorderRadius.circular(CaveSpace.rControl),
        ),
        child: busy
            ? Center(
                child: SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: fg),
                ),
              )
            : Icon(icon, size: 22, color: fg),
      ),
    );
  }
}

/// ما تردّ عليه، فوق حقل الكتابة.
class ReplyStrip extends StatelessWidget {
  const ReplyStrip({
    super.key,
    required this.title,
    required this.body,
    required this.onCancel,
  });
  final String title, body;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsetsDirectional.only(start: 14),
      decoration: BoxDecoration(
        color: t.canvas,
        borderRadius: BorderRadius.circular(CaveSpace.rControl),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.reply, size: 18, color: t.steel),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: CaveType.label.copyWith(color: t.ink)),
                Text(
                  body,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CaveType.caption.copyWith(color: t.inkSoft),
                ),
              ],
            ),
          ),
          CavePressable(
            onTap: onCancel,
            label: CaveStrings.of(context).replyCancel,
            child: SizedBox.square(
              dimension: 48,
              child: Icon(LucideIcons.x, size: 20, color: t.inkSoft),
            ),
          ),
        ],
      ),
    );
  }
}
