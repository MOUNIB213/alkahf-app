import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'models.dart';
import 'ui.dart';

/// اختيار أعضاء: الجمهور المحدد، المقربون، إخفاء القصص، إشارة، إضافة لمجموعة.
/// تعيد null عند الإلغاء. [single] تعيد العضو فور لمسه.
Future<List<CaveUser>?> pickMembers(
  BuildContext context,
  CaveBackend backend, {
  required String title,
  Set<String> selected = const {},
  Set<String> exclude = const {},
  bool single = false,
}) => go<List<CaveUser>>(
  context,
  _MemberPicker(
    backend: backend,
    title: title,
    selected: selected,
    exclude: exclude,
    single: single,
  ),
  up: true,
);

class _MemberPicker extends StatefulWidget {
  const _MemberPicker({
    required this.backend,
    required this.title,
    required this.selected,
    required this.exclude,
    required this.single,
  });
  final CaveBackend backend;
  final String title;
  final Set<String> selected, exclude;
  final bool single;
  @override
  State<_MemberPicker> createState() => _MemberPickerState();
}

class _MemberPickerState extends State<_MemberPicker> {
  late Set<String> _selected = widget.selected;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<CaveUser>>(
    stream: widget.backend.users(),
    builder: (context, snap) {
      final myId = widget.backend.currentUser?.id;
      final all = [
        for (final u in snap.data ?? const <CaveUser>[])
          if (u.id != myId && !widget.exclude.contains(u.id)) u,
      ];
      return Scaffold(
        backgroundColor: context.c.surface,
        appBar: AppBar(
          title: Text(widget.title),
          actions: [
            if (!widget.single)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 12),
                child: Button3D(
                  'تم (${_selected.length})',
                  small: true,
                  onPressed: () => Navigator.pop(context, [
                    for (final u in all)
                      if (_selected.contains(u.id)) u,
                  ]),
                ),
              ),
          ],
        ),
        body: snap.hasError
            ? const CaveErrorState(message: 'تعذّر تحميل الأعضاء')
            : !snap.hasData
            ? const CaveLoading(label: 'جارٍ تحميل الأعضاء…', rows: 6)
            : MemberChooser(
                users: all,
                selected: _selected,
                onTap: widget.single
                    ? (u) => Navigator.pop(context, [u])
                    : null,
                onChanged: (s) => setState(() => _selected = s),
              ),
      );
    },
  );
}

/// قائمة أعضاء مع بحث، والمختارون في صف أعلاها.
class MemberChooser extends StatefulWidget {
  const MemberChooser({
    super.key,
    required this.users,
    required this.selected,
    required this.onChanged,
    this.onTap,
  });
  final List<CaveUser> users;
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  /// اختيار عضو واحد فورًا بدل التحديد.
  final ValueChanged<CaveUser>? onTap;
  @override
  State<MemberChooser> createState() => _MemberChooserState();
}

class _MemberChooserState extends State<MemberChooser> {
  String _query = '';

  void _toggle(String id) {
    final next = {...widget.selected};
    next.contains(id) ? next.remove(id) : next.add(id);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final u in widget.users)
        if (u.name.contains(_query.trim())) u,
    ];
    final chosen = [
      for (final u in widget.users)
        if (widget.selected.contains(u.id)) u,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              hintText: 'ابحث بالاسم…',
              prefixIcon: Icon(LucideIcons.search),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: widget.onTap != null || chosen.isEmpty
              ? const SizedBox(width: double.infinity)
              : SizedBox(
                  height: 66,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      for (final u in chosen)
                        Appear(
                          key: ValueKey(u.id),
                          scale: .5,
                          dy: 0,
                          curve: Curves.easeOutBack,
                          child: IconButton(
                            tooltip: 'إزالة ${u.name}',
                            onPressed: () => _toggle(u.id),
                            icon: CaveAvatar(
                              name: u.name,
                              avatarB64: u.avatarB64,
                              radius: 24,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
        Expanded(
          child: shown.isEmpty
              ? const EmptyState(ico: Ico.users, title: 'لا أحد هنا')
              : ListView.builder(
                  itemCount: shown.length,
                  itemBuilder: (context, i) {
                    final u = shown[i];
                    final avatar = CaveAvatar(
                      name: u.name,
                      avatarB64: u.avatarB64,
                      radius: 24,
                      online: u.isOnline,
                    );
                    if (widget.onTap != null) {
                      return ListTile(
                        leading: avatar,
                        title: Text(u.name),
                        onTap: () => widget.onTap!(u),
                      );
                    }
                    return CheckboxListTile(
                      value: widget.selected.contains(u.id),
                      onChanged: (_) => _toggle(u.id),
                      secondary: avatar,
                      title: Text(u.name),
                      checkboxShape: const CircleBorder(),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// يعدّل إحدى قوائمي الخاصة (المقربون، إخفاء القصص، كتم القصص).
Future<void> editPrivateList(
  BuildContext context,
  CaveBackend backend, {
  required String list,
  required String title,
  required List<String> current,
}) async {
  final picked = await pickMembers(
    context,
    backend,
    title: title,
    selected: current.toSet(),
  );
  if (picked == null || !context.mounted) return;
  await attempt(
    context,
    () => backend.setPrivateList(list, [for (final u in picked) u.id]),
    done: 'حُفظت القائمة',
  );
}

/// بلاغ إلى المدير. لا يعرف المبلَّغ عنه من أبلغ.
Future<void> showReportSheet(
  BuildContext context,
  CaveBackend backend, {
  required String kind,
  required String targetId,
  required String targetPath,
  required String authorId,
  required String authorName,
  String excerpt = '',
}) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ReportSheet(
      kind: kind,
      onSend: (reason, note) => backend.report(
        kind: kind,
        targetId: targetId,
        targetPath: targetPath,
        authorId: authorId,
        authorName: authorName,
        reason: reason,
        note: note,
        excerpt: excerpt,
      ),
    ),
  );
  if (sent == true && context.mounted) {
    showCaveOk(context, 'وصل بلاغك إلى المدير');
  }
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet({required this.kind, required this.onSend});
  final String kind;
  final Future<void> Function(String reason, String note) onSend;
  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final _note = TextEditingController();
  String _reason = 'abuse';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSend(_reason, _note.text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        18 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon3D(Ico.flag, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'الإبلاغ عن ${Report.kinds[widget.kind] ?? 'محتوى'}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final e in Report.reasons.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: _reason == e.key,
                  onSelected: (_) => setState(() => _reason = e.key),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            maxLength: 500,
            maxLines: 2,
            decoration: const InputDecoration(hintText: 'توضيح (اختياري)'),
          ),
          Text(
            'يُرسل إلى المدير اسمك ونسخة قصيرة من النص. لا يُخبَر الطرف الآخر.',
            style: TextStyle(color: context.muted, fontSize: 13),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: TextStyle(color: context.c.error)),
            ),
          const SizedBox(height: 14),
          Button3D(
            _busy ? 'جارٍ الإرسال…' : 'أرسل البلاغ',
            busy: _busy,
            onPressed: _send,
          ),
        ],
      ),
    ),
  );
}
