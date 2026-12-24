import 'dart:math';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'media.dart';
import 'motion.dart';
import 'theme.dart';
import 'three_d.dart';

export 'media.dart';
export 'motion.dart';
export 'theme.dart';
export 'three_d.dart';

Future<T?> go<T>(BuildContext context, Widget screen, {bool up = false}) =>
    Navigator.push<T>(
      context,
      MaterialPageRoute(builder: (_) => screen, fullscreenDialog: up),
    );

/// ينفّذ عملية ويعرض خطأها، أو [done] عند نجاحها. تعيد true عند النجاح.
Future<bool> attempt(
  BuildContext context,
  Future<void> Function() action, {
  String? done,
}) async {
  try {
    await action();
    if (done != null && context.mounted) showCaveOk(context, done);
    return true;
  } catch (e) {
    if (context.mounted) showCaveError(context, e);
    return false;
  }
}

class CaveAvatar extends StatelessWidget {
  const CaveAvatar({
    super.key,
    required this.name,
    this.avatarB64,
    this.radius = 22,
    this.online = false,
  });
  final String name;
  final String? avatarB64;
  final double radius;
  final bool online;

  static const _fills = [
    [Color(0xFF5CB8FF), Color(0xFF1B6FE8)],
    [Color(0xFF55DDC2), Color(0xFF178F78)],
    [Color(0xFF4A6FAE), Color(0xFF0A1F44)],
    [Color(0xFF7FA6C9), Color(0xFF3C6087)],
  ];

  @override
  Widget build(BuildContext context) {
    final bytes = b64Bytes(avatarB64);
    // لا تكبر النقطة مع الصور الكبيرة، وتبقى على حافة الدائرة.
    final dot = (radius * .58).clamp(12.0, 24.0);
    final edge = max(0.0, radius * .29 - dot / 2);
    final trimmed = name.trim();
    final initial = trimmed.isEmpty ? '؟' : trimmed.characters.first;
    final fill = _fills[trimmed.runes.fold(0, (a, b) => a + b) % _fills.length];
    return Semantics(
      label: online ? 'متصل الآن' : null,
      child: Stack(
        children: [
          Container(
            width: radius * 2,
            height: radius * 2,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: fill,
              ),
              image: bytes == null
                  ? null
                  : DecorationImage(
                      image: MemoryImage(bytes),
                      fit: BoxFit.cover,
                    ),
            ),
            child: bytes == null
                ? ExcludeSemantics(
                    child: Text(
                      initial,
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: radius * .85,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  )
                : null,
          ),
          if (online)
            PositionedDirectional(
              end: edge,
              bottom: edge,
              child: Container(
                width: dot,
                height: dot,
                decoration: BoxDecoration(
                  color: CaveColors.mint,
                  shape: BoxShape.circle,
                  border: Border.all(color: context.c.surface, width: 2.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String timeAgo(int ms) {
  if (ms == 0) return '';
  final minutes = (DateTime.now().millisecondsSinceEpoch - ms) ~/ 60000;
  if (minutes < 1) return 'الآن';
  if (minutes < 60) return 'قبل $minutes د';
  final hours = minutes ~/ 60;
  if (hours < 24) return 'قبل $hours س';
  return switch (hours ~/ 24) {
    1 => 'أمس',
    2 => 'قبل يومين',
    final d && <= 10 => 'قبل $d أيام',
    final d => 'قبل $d يومًا',
  };
}

String membersLabel(int n) => switch (n) {
  0 => '…',
  1 => 'عضو واحد',
  2 => 'عضوان',
  <= 10 => '$n أعضاء',
  _ => '$n عضوًا',
};

void _toast(BuildContext context, Ico ico, String text) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon3D(ico, size: 28),
              const SizedBox(width: 12),
              Expanded(child: Text(text)),
            ],
          ),
        ),
      );

void showCaveError(BuildContext context, Object error) => _toast(
  context,
  Ico.warning,
  error.toString().replaceFirst('Exception: ', ''),
);

void showCaveOk(BuildContext context, String text) =>
    _toast(context, Ico.check, text);

/// حالة فارغة: أيقونة طافية وجملة، وزر إن كان هناك ما يُفعل.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.ico,
    required this.title,
    this.subtitle,
    this.action,
    this.onAction,
  });
  final Ico ico;
  final String title;
  final String? subtitle, action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Appear(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FloatingIcon3D(ico),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(color: context.muted, height: 1.6),
              ),
            ],
            if (onAction != null) ...[
              const SizedBox(height: 18),
              Button3D(action!, onPressed: onAction),
            ],
          ],
        ),
      ),
    ),
  );
}

class CaveErrorState extends StatelessWidget {
  const CaveErrorState({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => EmptyState(
    ico: Ico.warning,
    title: 'حدث خطأ',
    subtitle: message,
    action: 'إعادة المحاولة',
    onAction: onRetry,
  );
}

/// هيكل لامع بشكل المحتوى القادم.
class CaveLoading extends StatelessWidget {
  const CaveLoading({super.key, this.label = 'جارٍ التحميل…', this.rows = 0});
  final String label;

  /// أكبر من صفر: هيكل قائمة بهذا العدد بدل هيكل منشور.
  final int rows;
  @override
  Widget build(BuildContext context) {
    Widget bar(double? w, double h, [double r = 8]) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: context.isDark ? context.soft : const Color(0xFFE1E8F1),
        borderRadius: BorderRadius.circular(r),
      ),
    );
    Widget row(double name, double sub) => Row(
      children: [
        bar(48, 48, 24),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [bar(name, 13), const SizedBox(height: 8), bar(sub, 11)],
        ),
      ],
    );
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Shimmer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: rows > 0
                    ? [
                        for (var i = 0; i < rows; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 20),
                            child: row(110 + i % 3 * 28, 190 - i % 2 * 50),
                          ),
                      ]
                    : [
                        row(130, 80),
                        const SizedBox(height: 16),
                        bar(double.infinity, 13),
                        const SizedBox(height: 9),
                        bar(210, 13),
                        const SizedBox(height: 16),
                        bar(double.infinity, 190, 4),
                      ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: Text(
              label,
              style: TextStyle(color: context.muted, fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(16, 18, 10, 8),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// سطح ممتد من الحافة إلى الحافة، تفصل بين الأسطح خلفية الشاشة.
class Band extends StatelessWidget {
  const Band({super.key, required this.child, this.gap = 8});
  final Widget child;
  final double gap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: gap),
    child: Material(color: context.c.surface, child: child),
  );
}

/// سطر قائمة بأيقونة ثلاثية الأبعاد.
class Row3D extends StatelessWidget {
  const Row3D({
    super.key,
    required this.ico,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
    this.danger = false,
  });
  final Ico ico;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool danger;
  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon3D(ico, size: 32),
    title: Text(
      title,
      style: danger ? TextStyle(color: context.c.error) : null,
    ),
    subtitle: subtitle == null ? null : Text(subtitle!),
    trailing:
        trailing ??
        (onTap == null
            ? null
            : Icon(LucideIcons.chevronLeft, size: 20, color: context.muted)),
    onTap: onTap,
  );
}

class Switch3D extends StatelessWidget {
  const Switch3D({
    super.key,
    required this.ico,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });
  final Ico ico;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  @override
  Widget build(BuildContext context) => SwitchListTile(
    secondary: Icon3D(ico, size: 32, dim: !value),
    title: Text(title),
    subtitle: subtitle == null ? null : Text(subtitle!),
    value: value,
    onChanged: onChanged,
  );
}

class SheetAction {
  const SheetAction(this.key, this.ico, this.label, {this.danger = false});
  final String key, label;
  final Ico ico;
  final bool danger;
}

/// قائمة خيارات من أسفل الشاشة. [reactions] صف التفاعلات أعلاها، وتعيد
/// «react:الرمز» عند اختياره.
Future<String?> showActions(
  BuildContext context,
  List<SheetAction> actions, {
  String? title,
  bool reactions = false,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  builder: (context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          if (reactions)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: ReactionRow(
                onPick: (e) => Navigator.pop(context, 'react:$e'),
              ),
            ),
          for (final a in actions)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 22),
              leading: Icon3D(a.ico, size: 32),
              title: Text(
                a.label,
                style: a.danger ? TextStyle(color: context.c.error) : null,
              ),
              onTap: () => Navigator.pop(context, a.key),
            ),
        ],
      ),
    ),
  ),
);

/// التفاعلات الخمسة، تقفز واحدة بعد أخرى.
class ReactionRow extends StatelessWidget {
  const ReactionRow({super.key, required this.onPick, this.size = 40});
  final ValueChanged<String> onPick;
  final double size;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (i, e) in caveReactions.keys.indexed)
        Appear(
          order: i,
          dy: 26,
          scale: .3,
          curve: Curves.easeOutBack,
          child: InkResponse(
            onTap: () => onPick(e),
            radius: size * .8,
            child: Padding(
              padding: EdgeInsets.all(size * .2),
              child: ReactionIcon(e, size: size),
            ),
          ),
        ),
    ],
  );
}

/// شريط تفاعلات يطفو فوق الزر الذي ضُغط مطوّلًا.
Future<String?> pickReaction(BuildContext anchor) {
  final box = anchor.findRenderObject()! as RenderBox;
  final at = box.localToGlobal(Offset.zero);
  return showGeneralDialog<String>(
    context: anchor,
    barrierDismissible: true,
    barrierLabel: 'إغلاق',
    barrierColor: Colors.black12,
    transitionDuration: const Duration(milliseconds: 180),
    transitionBuilder: (_, a, _, child) =>
        FadeTransition(opacity: a, child: child),
    pageBuilder: (context, _, _) => SafeArea(
      child: CustomSingleChildLayout(
        delegate: _AboveAnchor(at),
        child: Material(
          color: context.c.surface,
          elevation: 10,
          shadowColor: Colors.black54,
          shape: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: ReactionRow(onPick: (e) => Navigator.pop(context, e)),
          ),
        ),
      ),
    ),
  );
}

class _AboveAnchor extends SingleChildLayoutDelegate {
  _AboveAnchor(this.at);
  final Offset at;
  @override
  BoxConstraints getConstraintsForChild(BoxConstraints c) => c.loosen();
  @override
  Offset getPositionForChild(Size size, Size child) => Offset(
    (size.width - child.width) / 2,
    (at.dy - child.height - 34).clamp(8, size.height - child.height - 8),
  );
  @override
  bool shouldRelayout(_AboveAnchor old) => old.at != at;
}

Future<bool> confirmCave(
  BuildContext context,
  String title, {
  String? body,
  String action = 'تأكيد',
  bool danger = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon3D(danger ? Ico.warning : Ico.check, size: 58),
        title: Text(title, textAlign: TextAlign.center),
        content: body == null ? null : Text(body, textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          Button3D(
            'إلغاء',
            small: true,
            tone: Tone.plain,
            onPressed: () => Navigator.pop(context, false),
          ),
          Button3D(
            action,
            small: true,
            tone: danger ? Tone.danger : Tone.primary,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    ) ??
    false;

/// نافذة سؤال بحقل واحد. تعيد null عند الإلغاء.
Future<String?> askText(
  BuildContext context, {
  required String title,
  String initial = '',
  String? hint,
  String action = 'حفظ',
  int? maxLength,
  bool code = false,
}) => showDialog<String>(
  context: context,
  builder: (_) => _AskDialog(title, initial, hint, action, maxLength, code),
);

class _AskDialog extends StatefulWidget {
  const _AskDialog(
    this.title,
    this.initial,
    this.hint,
    this.action,
    this.maxLength,
    this.code,
  );
  final String title, initial, action;
  final String? hint;
  final int? maxLength;
  final bool code;
  @override
  State<_AskDialog> createState() => _AskDialogState();
}

class _AskDialogState extends State<_AskDialog> {
  late final _text = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: _text,
      autofocus: true,
      maxLength: widget.maxLength,
      minLines: 1,
      maxLines: widget.code ? 1 : 4,
      textDirection: widget.code ? TextDirection.ltr : null,
      decoration: InputDecoration(hintText: widget.hint),
    ),
    actions: [
      Button3D(
        'إلغاء',
        small: true,
        tone: Tone.plain,
        onPressed: () => Navigator.pop(context),
      ),
      Button3D(
        widget.action,
        small: true,
        onPressed: () => Navigator.pop(context, _text.text),
      ),
    ],
  );
}

/// صورة بملء الشاشة مع تكبير، تطير إليها من مكانها.
void openPhoto(BuildContext context, String? b64, {Object? hero}) {
  final bytes = b64Bytes(b64);
  if (bytes == null) return;
  Navigator.push(
    context,
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black,
      pageBuilder: (context, _, _) {
        Widget image = Image.memory(bytes);
        if (hero != null) image = Hero(tag: hero, child: image);
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  maxScale: 5,
                  child: Center(child: image),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Round3D(
                    tooltip: 'إغلاق',
                    icon: LucideIcons.x,
                    tone: Tone.glass,
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),
            ],
          ),
        );
      },
      transitionsBuilder: (_, a, _, child) =>
          FadeTransition(opacity: a, child: child),
    ),
  );
}

/// شريط الكتابة السفلي المشترك: التعليقات والمحادثة والقريب.
class ComposerBar extends StatelessWidget {
  const ComposerBar({super.key, required this.children, this.above});
  final List<Widget> children;
  final Widget? above;
  @override
  Widget build(BuildContext context) => Material(
    color: context.c.surface,
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Divider(),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: above ?? const SizedBox(width: double.infinity),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: children,
            ),
          ),
        ],
      ),
    ),
  );
}

/// سطر «رد على…» فوق حقل الكتابة.
class ReplyStrip extends StatelessWidget {
  const ReplyStrip({super.key, required this.title, this.body, this.onCancel});
  final String title;
  final String? body;
  final VoidCallback? onCancel;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 16, top: 6, end: 4),
    child: Row(
      children: [
        Icon(LucideIcons.reply, size: 19, color: context.c.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: context.c.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                ),
              ),
              if (body != null)
                Text(
                  body!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: context.muted, fontSize: 13.5),
                ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'إلغاء الرد',
          icon: const Icon(LucideIcons.x, size: 19),
          onPressed: onCancel,
        ),
      ],
    ),
  );
}
