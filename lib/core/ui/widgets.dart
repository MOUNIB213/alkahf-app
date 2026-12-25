import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lucide_icons_flutter/lucide_icons_600.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../l10n/gen/strings.dart';
import '../design/components.dart';
import '../design/motion.dart';
import '../design/pressable.dart';
import '../design/tokens.dart';
import '../errors.dart';
import '../media.dart';

/// حالات كل قراءة: هيكل، ثم خطأ معه إعادة محاولة، ثم المحتوى.
/// خطأ بعد وصول بيانات لا يمحوها.
class CaveAsync<T> extends StatelessWidget {
  const CaveAsync({
    super.key,
    required this.value,
    required this.builder,
    required this.onRetry,
    this.loading = const RowBones(),
    this.errorTitle,
  });
  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;
  final Widget loading;
  final String? errorTitle;

  @override
  Widget build(BuildContext context) {
    final s = CaveStrings.of(context);
    if (value.hasValue) return builder(value.requireValue);
    if (value.hasError) {
      return Center(
        child: SingleChildScrollView(
          child: CaveNotice(
            error: true,
            icon: LucideIcons.cloudOff,
            title: errorTitle ?? s.errorTitle,
            body: caveErrorText(s, value.error!),
            action: s.retry,
            actionIcon: LucideIcons.refreshCw,
            onAction: onRetry,
          ),
        ),
      );
    }
    return CaveSkeleton(label: s.loading, child: loading);
  }
}

class RowBones extends StatelessWidget {
  const RowBones({super.key, this.rows = 6});
  final int rows;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    physics: const NeverScrollableScrollPhysics(),
    child: Column(
      children: [
        for (var i = 0; i < rows; i++)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(
              children: [
                const Bone(width: 48, height: 54, arch: true),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Bone(width: 90 + (i * 37) % 70, height: 14),
                    const SizedBox(height: 9),
                    Bone(width: 140 + (i * 53) % 60),
                  ],
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

/// قائمة فارغة وسط ما بقي من الشاشة.
class CaveEmpty extends StatelessWidget {
  const CaveEmpty({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.actionIcon,
    this.onAction,
  });
  final IconData icon;
  final String title, body;
  final String? action;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: CaveNotice(
        icon: icon,
        title: title,
        body: body,
        action: action,
        actionIcon: actionIcon,
        onAction: onAction,
      ),
    ),
  );
}

/// قوس عضو بصورته الحيّة: تتغير في كل مكان حين يغيّرها صاحبها.
class MemberAvatar extends ConsumerWidget {
  const MemberAvatar({
    super.key,
    required this.id,
    required this.name,
    this.size = 44,
    this.rim,
    this.showOnline = true,
  });
  final String id, name;
  final double size;
  final Color? rim;
  final bool showOnline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final u = ref.watch(memberProvider(id));
    return ExcludeSemantics(
      child: CaveAvatar(
        name: u?.name ?? name,
        image: b64Image(u?.avatarB64),
        size: size,
        rim: rim,
        online:
            showOnline &&
            (u?.isOnline ?? false) &&
            id != ref.watch(myIdProvider),
      ),
    );
  }
}

/// صف عريض: شخص أو إعداد أو سجل.
class CaveRow extends StatelessWidget {
  const CaveRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.label,
    this.selected,
    this.titleColor,
    this.subtitleLines = 1,
  });
  final Widget? leading, trailing;
  final String title;
  final String? subtitle, label;
  final VoidCallback? onTap, onLongPress;
  final bool? selected;
  final Color? titleColor;
  final int subtitleLines;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final body = Container(
      constraints: const BoxConstraints(minHeight: 58),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: CaveType.title.copyWith(
                    color: titleColor ?? t.ink,
                    height: 1.4,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty)
                  Text(
                    subtitle!,
                    maxLines: subtitleLines,
                    overflow: TextOverflow.ellipsis,
                    style: CaveType.caption.copyWith(color: t.inkMute),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 10), trailing!],
        ],
      ),
    );
    if (onTap == null && onLongPress == null) return body;
    return CavePressable(
      onTap: onTap,
      onLongPress: onLongPress,
      label: label,
      selected: selected,
      tilt: .01,
      shape: const RoundedRectangleBorder(),
      child: body,
    );
  }
}

class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
  });
  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    return MergeSemantics(
      child: CaveRow(
        leading: icon == null ? null : Icon(icon, size: 22, color: t.inkSoft),
        title: title,
        subtitle: subtitle,
        subtitleLines: 3,
        trailing: Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: t.onPrimary,
          activeTrackColor: t.primary,
          inactiveThumbColor: t.inkSoft,
          inactiveTrackColor: t.sunken,
        ),
      ),
    );
  }
}

/// عنوان قسم فوق صفوفه.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              text,
              style: CaveType.title.copyWith(color: context.cave.ink),
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// تبويبات نصية داخل شاشة؛ الخط المنعناعي تحت الحالي.
class CaveTabs extends StatelessWidget {
  const CaveTabs({
    super.key,
    required this.index,
    required this.labels,
    required this.onChanged,
  });
  final int index;
  final List<String> labels;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: t.surface,
        border: Border(bottom: BorderSide(color: t.line)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            for (final (i, l) in labels.indexed)
              CavePressable(
                onTap: () => onChanged(i),
                selected: i == index,
                tilt: 0,
                child: AnimatedContainer(
                  duration: CaveMotion.off(context)
                      ? Duration.zero
                      : CaveMotion.press,
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        width: 3,
                        color: i == index ? t.mint : Colors.transparent,
                      ),
                    ),
                  ),
                  child: Text(
                    l,
                    style: CaveType.label.copyWith(
                      color: i == index ? t.ink : t.inkMute,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// خيارات قصيرة متجاورة؛ واحد مختار.
class CaveChoices<T> extends StatelessWidget {
  const CaveChoices({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (v, label) in options)
          CavePressable(
            onTap: () => onChanged(v),
            selected: v == value,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 56),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: v == value ? t.primary : t.surface,
                border: Border.all(
                  color: v == value ? t.primary : t.lineStrong,
                  width: 1.2,
                ),
                borderRadius: BorderRadius.circular(CaveSpace.rControl),
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  label,
                  style: CaveType.label.copyWith(
                    color: v == value ? t.onPrimary : t.ink,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// التفاعلات الستة. تُحفظ في الخادم رمزًا كما كانت، وتُعرض أيقونة وكلمة.
const reactionKeys = ['❤️', '👍', '😂', '😮', '😢', '🔥'];

IconData reactionIcon(String key, {bool on = false}) => switch (key) {
  '👍' => on ? LucideIcons600.thumbsUp : LucideIcons.thumbsUp,
  '😂' => on ? LucideIcons600.laugh : LucideIcons.laugh,
  '😮' => on ? LucideIcons600.sparkles : LucideIcons.sparkles,
  '😢' => on ? LucideIcons600.frown : LucideIcons.frown,
  '🔥' => on ? LucideIcons600.flame : LucideIcons.flame,
  _ => on ? LucideIcons600.heart : LucideIcons.heart,
};

String reactionLabel(CaveStrings s, String key) => switch (key) {
  '👍' => s.reactLike,
  '😂' => s.reactLaugh,
  '😮' => s.reactWow,
  '😢' => s.reactSad,
  '🔥' => s.reactFire,
  _ => s.reactHeart,
};

class ReactionBar extends StatelessWidget {
  const ReactionBar({
    super.key,
    required this.onPick,
    this.current,
    this.color,
  });
  final ValueChanged<String> onPick;
  final String? current;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    return Row(
      children: [
        for (final k in reactionKeys)
          Expanded(
            child: LabeledIcon(
              icon: reactionIcon(k, on: k == current),
              label: reactionLabel(s, k),
              color: k == current ? t.steel : color ?? t.inkSoft,
              onTap: () => onPick(k),
            ),
          ),
      ],
    );
  }
}

Widget caveTitle(BuildContext context, String text) => Semantics(
  header: true,
  child: Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: CaveType.heading.copyWith(color: context.cave.ink),
  ),
);

/// شاشة داخلية عادية: رأس برجوع، ومحتوى بعرض مقروء على اللوحي.
class CavePage extends StatelessWidget {
  const CavePage({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
    this.bottom,
    this.surface = true,
  });
  final String title;
  final Widget body;
  final List<Widget> actions;
  final Widget? bottom;
  final bool surface;

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    return Scaffold(
      backgroundColor: surface ? t.surface : t.canvas,
      appBar: CaveTopBar(
        backLabel: CaveStrings.of(context).back,
        onBack: () => Navigator.maybePop(context),
        title: caveTitle(context, title),
        actions: actions,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: body,
        ),
      ),
      bottomNavigationBar: bottom,
    );
  }
}
