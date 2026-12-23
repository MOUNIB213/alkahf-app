import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'backend.dart';
import 'models.dart';
import 'theme.dart';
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
}) => Navigator.push<List<CaveUser>>(
  context,
  MaterialPageRoute(
    builder: (_) => _MemberPicker(
      backend: backend,
      title: title,
      selected: selected,
      exclude: exclude,
      single: single,
    ),
  ),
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
  late final _selected = {...widget.selected};
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final myId = widget.backend.currentUser?.id;
    return StreamBuilder<List<CaveUser>>(
      stream: widget.backend.users(),
      builder: (context, snap) {
        final all = [
          for (final u in snap.data ?? const <CaveUser>[])
            if (u.id != myId && !widget.exclude.contains(u.id)) u,
        ];
        final shown = all.where((u) => u.name.contains(_query.trim())).toList();
        return Scaffold(
          appBar: AppBar(
            title: Text(widget.title),
            actions: [
              if (!widget.single)
                TextButton(
                  onPressed: () => Navigator.pop(context, [
                    for (final u in all)
                      if (_selected.contains(u.id)) u,
                  ]),
                  child: Text('تم (${_selected.length})'),
                ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'ابحث بالاسم…',
                    prefixIcon: Icon(LucideIcons.search),
                  ),
                ),
              ),
              Expanded(
                child: snap.hasError
                    ? const CaveErrorState(message: 'تعذّر تحميل الأعضاء')
                    : !snap.hasData
                    ? const CaveLoading(label: 'جارٍ تحميل الأعضاء…')
                    : shown.isEmpty
                    ? const EmptyState(
                        icon: LucideIcons.users,
                        title: 'لا أحد هنا',
                      )
                    : ListView.builder(
                        itemCount: shown.length,
                        itemBuilder: (context, i) {
                          final u = shown[i];
                          final avatar = CaveAvatar(
                            name: u.name,
                            avatarB64: u.avatarB64,
                          );
                          final name = Text(
                            u.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          );
                          if (widget.single) {
                            return ListTile(
                              leading: avatar,
                              title: name,
                              onTap: () => Navigator.pop(context, [u]),
                            );
                          }
                          return CheckboxListTile(
                            value: _selected.contains(u.id),
                            onChanged: (v) => setState(
                              () => v == true
                                  ? _selected.add(u.id)
                                  : _selected.remove(u.id),
                            ),
                            secondary: avatar,
                            title: name,
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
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
  if (picked == null) return;
  try {
    await backend.setPrivateList(list, [for (final u in picked) u.id]);
    if (context.mounted) showCaveOk(context, 'حُفظت القائمة');
  } catch (e) {
    if (context.mounted) showCaveError(context, e);
  }
}

/// اختيار رمز تفاعل.
Future<String?> pickReaction(BuildContext context) =>
    showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final e in caveReactions)
                IconButton(
                  icon: Text(e, style: const TextStyle(fontSize: 28)),
                  onPressed: () => Navigator.pop(context, e),
                ),
            ],
          ),
        ),
      ),
    );

const caveReactions = ['❤️', '😂', '👍', '😮', '😢'];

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
        title: Text(title),
        content: body == null ? null : Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: danger
                ? FilledButton.styleFrom(backgroundColor: CaveColors.danger)
                : null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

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
      if (mounted) {
        setState(() {
          _busy = false;
          _error = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        18,
        18,
        18,
        18 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'الإبلاغ عن ${Report.kinds[widget.kind] ?? 'محتوى'}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              for (final e in Report.reasons.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: _reason == e.key,
                  onSelected: (_) => setState(() => _reason = e.key),
                ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _note,
            maxLength: 500,
            maxLines: 2,
            decoration: const InputDecoration(hintText: 'توضيح (اختياري)'),
          ),
          const Text(
            'يُرسل إلى المدير اسمك ونسخة قصيرة من النص. لا يُخبَر الطرف الآخر.',
            style: TextStyle(color: CaveColors.muted, fontSize: 12.5),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                style: const TextStyle(color: CaveColors.danger),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _busy ? null : _send,
            child: Text(_busy ? 'جارٍ الإرسال…' : 'أرسل البلاغ'),
          ),
        ],
      ),
    ),
  );
}
