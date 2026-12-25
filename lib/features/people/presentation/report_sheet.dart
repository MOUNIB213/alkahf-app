import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/design/components.dart';
import '../../../core/design/tokens.dart';
import '../../../core/ui/feedback.dart';
import '../../../core/ui/widgets.dart';
import '../../../domain/models.dart';
import '../../../l10n/gen/strings.dart';

String reportKindLabel(CaveStrings s, String kind) => switch (kind) {
  'post' => s.reportPost,
  'comment' => s.reportComment,
  'story' => s.reportStory,
  'message' => s.reportMessage,
  _ => s.reportUser,
};

String reasonLabel(CaveStrings s, String reason) => switch (reason) {
  'abuse' => s.reasonAbuse,
  'privacy' => s.reasonPrivacy,
  'inappropriate' => s.reasonInappropriate,
  'spam' => s.reasonSpam,
  _ => s.reasonOther,
};

Future<void> showReportSheet(
  BuildContext context, {
  required String kind,
  required String targetId,
  required String targetPath,
  required String authorId,
  required String authorName,
  String excerpt = '',
}) => showCaveSheet<void>(
  context,
  (_) => _ReportSheet(
    kind: kind,
    targetId: targetId,
    targetPath: targetPath,
    authorId: authorId,
    authorName: authorName,
    excerpt: excerpt.length > 300 ? excerpt.substring(0, 300) : excerpt,
  ),
);

class _ReportSheet extends ConsumerStatefulWidget {
  const _ReportSheet({
    required this.kind,
    required this.targetId,
    required this.targetPath,
    required this.authorId,
    required this.authorName,
    required this.excerpt,
  });
  final String kind, targetId, targetPath, authorId, authorName, excerpt;

  @override
  ConsumerState<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<_ReportSheet> {
  final _note = TextEditingController();
  String _reason = Report.reasons.first;
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    final ok = await attempt(
      context,
      () => ref
          .read(backendProvider)
          .report(
            kind: widget.kind,
            targetId: widget.targetId,
            targetPath: widget.targetPath,
            authorId: widget.authorId,
            authorName: widget.authorName,
            reason: _reason,
            note: _note.text.trim(),
            excerpt: widget.excerpt,
          ),
      done: CaveStrings.of(context).reportDone,
    );
    if (!mounted) return;
    ok ? Navigator.pop(context) : setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.cave;
    final s = CaveStrings.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            s.reportTitle(reportKindLabel(s, widget.kind)),
            style: CaveType.heading.copyWith(color: t.ink),
          ),
          const SizedBox(height: 14),
          CaveChoices(
            options: [for (final r in Report.reasons) (r, reasonLabel(s, r))],
            value: _reason,
            onChanged: (v) => setState(() => _reason = v),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _note,
            maxLength: 300,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: s.reportNote,
              counterText: '',
            ),
          ),
          const SizedBox(height: 10),
          Text(
            s.reportPrivacy,
            style: CaveType.caption.copyWith(color: t.inkSoft),
          ),
          const SizedBox(height: 16),
          CaveButton(s.reportSend, busy: _busy, onTap: _send),
        ],
      ),
    );
  }
}
