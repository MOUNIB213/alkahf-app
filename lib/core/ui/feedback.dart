import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/strings.dart';
import '../design/components.dart';
import '../design/motion.dart';
import '../design/pressable.dart';
import '../design/tokens.dart';
import '../errors.dart';

/// رسالة قصيرة أسفل الشاشة: ما حدث، بكلمة الزر نفسها.
void showCaveToast(BuildContext context, String text, {bool error = false}) {
  final t = context.cave;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: t.rail,
        elevation: 0,
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CaveSpace.rControl),
          side: BorderSide(color: t.isDark ? t.lineStrong : t.rail),
        ),
        duration: Duration(seconds: error ? 5 : 3),
        content: Row(
          children: [
            Icon(
              error ? LucideIcons.triangleAlert : LucideIcons.check,
              size: 20,
              color: error ? t.amber : t.mint,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: CaveType.body.copyWith(
                  color: t.railInk,
                  fontSize: 15,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}

void showCaveError(BuildContext context, Object error) {
  if (kDebugMode) debugPrint('$error');
  showCaveToast(
    context,
    caveErrorText(CaveStrings.of(context), error),
    error: true,
  );
}

/// ينفّذ فعلًا، ويترجم فشله إلى جملة عربية. true عند النجاح.
Future<bool> attempt(
  BuildContext context,
  Future<void> Function() action, {
  String? done,
}) async {
  try {
    await action();
  } catch (e) {
    if (context.mounted) showCaveError(context, e);
    return false;
  }
  if (done != null && context.mounted) showCaveToast(context, done);
  return true;
}

Future<T?> showCaveSheet<T>(BuildContext context, WidgetBuilder builder) {
  final t = context.cave;
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: t.surface,
    elevation: 0,
    barrierColor: const Color(0x99030812),
    constraints: const BoxConstraints(maxWidth: 560),
    sheetAnimationStyle: CaveMotion.off(context)
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: CaveMotion.sheet,
            reverseDuration: CaveMotion.move,
          ),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(CaveSpace.rSheet),
      ),
    ),
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(top: false, child: builder(context)),
    ),
  );
}

class SheetAction<T> {
  const SheetAction(this.value, this.icon, this.label, {this.danger = false});
  final T value;
  final IconData icon;
  final String label;
  final bool danger;
}

/// قائمة أفعال بأسمائها؛ الخطر آخرها دائمًا.
Future<T?> showCaveActions<T>(
  BuildContext context,
  List<SheetAction<T>> actions, {
  Widget? header,
}) => showCaveSheet<T>(context, (context) {
  final t = context.cave;
  return SingleChildScrollView(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ?header,
        for (final a in actions)
          CavePressable(
            onTap: () => Navigator.pop(context, a.value),
            tilt: 0,
            shape: const RoundedRectangleBorder(),
            child: Container(
              constraints: const BoxConstraints(minHeight: 54),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Icon(
                    a.icon,
                    size: 22,
                    color: a.danger ? t.stopInk : t.inkSoft,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      a.label,
                      style: CaveType.body.copyWith(
                        color: a.danger ? t.stopInk : t.ink,
                        height: 1.4,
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
});

/// تأكيد باسم الفعل نفسه، لا «نعم» و«لا».
Future<bool> confirmCave(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  bool danger = true,
}) async =>
    await showCaveSheet<bool>(context, (context) {
      final t = context.cave;
      final s = CaveStrings.of(context);
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: CaveType.heading.copyWith(color: t.ink)),
            const SizedBox(height: 6),
            Text(body, style: CaveType.body.copyWith(color: t.inkSoft)),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: CaveButton(
                    action,
                    tone: danger ? CaveTone.stop : CaveTone.primary,
                    onTap: () => Navigator.pop(context, true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: CaveButton(
                    s.cancel,
                    tone: CaveTone.quiet,
                    onTap: () => Navigator.pop(context, false),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }) ??
    false;

/// سؤال بحقل واحد. null عند الإلغاء أو الفراغ.
Future<String?> askCave(
  BuildContext context, {
  required String title,
  required String action,
  String? body,
  String? hint,
  String initial = '',
  int maxLength = 80,
  int maxLines = 1,
  bool ltr = false,
  TextInputType? keyboard,
}) => showCaveSheet<String>(
  context,
  (_) => _AskSheet(
    title: title,
    body: body,
    hint: hint,
    action: action,
    initial: initial,
    maxLength: maxLength,
    maxLines: maxLines,
    ltr: ltr,
    keyboard: keyboard,
  ),
);

class _AskSheet extends StatefulWidget {
  const _AskSheet({
    required this.title,
    required this.action,
    required this.initial,
    required this.maxLength,
    required this.maxLines,
    required this.ltr,
    this.body,
    this.hint,
    this.keyboard,
  });
  final String title, action, initial;
  final String? body, hint;
  final int maxLength, maxLines;
  final bool ltr;
  final TextInputType? keyboard;

  @override
  State<_AskSheet> createState() => _AskSheetState();
}

class _AskSheetState extends State<_AskSheet> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _done() {
    final v = _text.text.trim();
    if (v.isNotEmpty) Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.title, style: CaveType.heading.copyWith(color: t.ink)),
          if (widget.body != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                widget.body!,
                style: CaveType.body.copyWith(color: t.inkSoft, fontSize: 15),
              ),
            ),
          const SizedBox(height: 14),
          TextField(
            controller: _text,
            autofocus: true,
            maxLines: widget.maxLines,
            minLines: 1,
            maxLength: widget.maxLength,
            keyboardType: widget.keyboard,
            textDirection: widget.ltr ? TextDirection.ltr : null,
            onSubmitted: widget.maxLines == 1 ? (_) => _done() : null,
            decoration: InputDecoration(
              hintText: widget.hint,
              counterText: '',
              hintTextDirection: TextDirection.rtl,
            ),
          ),
          const SizedBox(height: 12),
          ListenableBuilder(
            listenable: _text,
            builder: (_, _) => CaveButton(
              widget.action,
              onTap: _text.text.trim().isEmpty ? null : _done,
            ),
          ),
        ],
      ),
    );
  }
}
