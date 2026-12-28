import 'package:center_for_biblical_studies/features/assignments/assignment_status.dart';
import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_ui.dart';
import 'package:center_for_biblical_studies/shared/open_remote_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

/// One assignment: the questions, with the due date, progress and, once handed
/// in, the score. Wide screens show that summary beside the questions; phones
/// keep the submit button at the bottom.
class AssignmentView extends StatelessWidget {
  const AssignmentView({
    super.key,
    required this.assignment,
    required this.questions,
    required this.submission,
    required this.selected,
    required this.files,
    required this.submitting,
    required this.onSelect,
    required this.onPick,
    required this.onRemove,
    required this.onSubmit,
  });

  final Map<String, dynamic> assignment;
  final List<Map<String, dynamic>> questions;

  /// Null until the student has handed the work in.
  final Map<String, dynamic>? submission;
  final Map<String, String?> selected;
  final Map<String, PlatformFile?> files;
  final bool submitting;
  final void Function(String questionId, String optionId) onSelect;
  final void Function(String questionId, {required bool isDoc}) onPick;
  final void Function(String questionId) onRemove;
  final VoidCallback onSubmit;

  Map<String, dynamic> get _answers =>
      (submission?['answers_by_question_id'] as Map<String, dynamic>?) ??
      const {};

  int get _answered => questions.where((q) {
        final id = q['id'].toString();
        return isOpenQuestion(q['type'])
            ? files[id] != null
            : (selected[id] ?? '').isNotEmpty;
      }).length;

  Future<void> _confirm(BuildContext context, AppLocalizations l10n) async {
    final t = DesktopTheme.of(context);
    final missing = questions
        .where((q) =>
            isOpenQuestion(q['type']) && files[q['id'].toString()] == null)
        .length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: t.surface,
        title: Text(l10n.translate('a_confirm_title'), style: t.serif(20)),
        content: Text(
          [
            l10n.translate('a_confirm_body'),
            if (missing > 0)
              l10n.translateWithParams('a_confirm_missing', {'n': '$missing'}),
          ].join('\n\n'),
          style: t.body(14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            style: TextButton.styleFrom(foregroundColor: t.muted),
            child: Text(l10n.translate('a_cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: t.accent,
              foregroundColor: t.onAccent,
            ),
            child: Text(l10n.submit),
          ),
        ],
      ),
    );
    if (confirmed == true) onSubmit();
  }

  @override
  Widget build(BuildContext context) {
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    final t = DesktopTheme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 560;
        final content = <Widget>[
          _header(context, l10n, t, compact),
          for (var i = 0; i < questions.length; i++) ...[
            const SizedBox(height: 16),
            _question(context, l10n, t, i, compact),
          ],
        ];

        if (constraints.maxWidth >= 820) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(top: 12, bottom: 32),
                  children: content,
                ),
              ),
              const SizedBox(width: 24),
              SizedBox(
                width: 296,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(top: 12, bottom: 32),
                  child: _aside(context, l10n, t),
                ),
              ),
            ],
          );
        }

        final handedIn = submission != null;
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(top: 12, bottom: 24),
                children: [
                  // Once handed in, the score comes first.
                  if (handedIn) ...[
                    _aside(context, l10n, t),
                    const SizedBox(height: 16),
                  ],
                  ...content,
                ],
              ),
            ),
            if (!handedIn) _submitBar(context, l10n, t),
          ],
        );
      },
    );
  }

  Widget _submitBar(
    BuildContext context,
    AppLocalizations l10n,
    DesktopTheme t,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: t.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${l10n.translate('a_answered')}  $_answered / '
                  '${questions.length}',
                  style: t.body(12.5, color: t.muted),
                ),
                const SizedBox(height: 6),
                _progress(t),
              ],
            ),
          ),
          const SizedBox(width: 16),
          _submitButton(context, l10n, t),
        ],
      ),
    );
  }

  Widget _progress(DesktopTheme t) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: LinearProgressIndicator(
          value: questions.isEmpty ? 0 : _answered / questions.length,
          minHeight: 7,
          backgroundColor: t.line,
          color: t.accent,
        ),
      );

  Widget _submitButton(
    BuildContext context,
    AppLocalizations l10n,
    DesktopTheme t,
  ) {
    return SizedBox(
      height: 46,
      child: FilledButton(
        onPressed: submitting
            ? null
            : () {
                // Every multiple choice question needs an answer.
                final blank = questions.any(
                  (q) =>
                      !isOpenQuestion(q['type']) &&
                      (selected[q['id'].toString()] ?? '').isEmpty,
                );
                if (blank) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.assignmentAnswerAllMcq)),
                  );
                  return;
                }
                _confirm(context, l10n);
              },
        style: FilledButton.styleFrom(
          backgroundColor: t.accent,
          foregroundColor: t.onAccent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: submitting
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: t.accent,
                ),
              )
            : Text(l10n.submit),
      ),
    );
  }

  Widget _header(
    BuildContext context,
    AppLocalizations l10n,
    DesktopTheme t,
    bool compact,
  ) {
    final due = parseDate(assignment['due_date']);
    final late = due != null && due.isBefore(DateTime.now());
    final kind = assignmentKind(questions);
    final description = (assignment['description'] ?? '').toString().trim();
    final lesson = (assignment['lesson']?['title'] ?? '').toString().trim();
    final pdfUrl = (assignment['pdf_url'] ?? '').toString();

    return Container(
      padding: EdgeInsets.all(compact ? 16 : 22),
      decoration: t.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              KindTile(kind, size: compact ? 44 : 52),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [kind.label(l10n), if (lesson.isNotEmpty) lesson]
                          .join('  ·  '),
                      style: t.body(12.5, color: t.muted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      (assignment['title'] ?? '').toString(),
                      style: t.serif(compact ? 20 : 24),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (compact && submission == null && due != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.event_rounded, size: 17, color: t.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${formatDay(context, due)}  ·  ${relativeDay(l10n, due)}',
                    style: t.body(
                      13,
                      color: late
                          ? AssignmentStatus.overdue.colour(t)
                          : t.muted,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (description.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(description, style: t.body(15)),
          ],
          if (pdfUrl.isNotEmpty) ...[
            const SizedBox(height: 16),
            _FileRow(
              icon: Icons.picture_as_pdf_rounded,
              title: l10n.translate('a_worksheet'),
              detail: 'PDF',
              actions: [
                _outline(
                  t,
                  icon: Icons.open_in_new_rounded,
                  label: l10n.translate('a_open'),
                  onPressed: () => openRemoteFile(pdfUrl),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _question(
    BuildContext context,
    AppLocalizations l10n,
    DesktopTheme t,
    int index,
    bool compact,
  ) {
    final question = questions[index];
    final id = question['id'].toString();
    final points = (question['points'] as num?)?.toDouble() ?? 0;
    final answer = _answers[id] as Map<String, dynamic>?;

    return Container(
      padding: EdgeInsets.all(compact ? 16 : 22),
      decoration: t.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.translateWithParams(
                    'a_question_n',
                    {'n': '${index + 1}'},
                  ),
                  style: t.body(12.5, color: t.muted, weight: FontWeight.w700),
                ),
              ),
              Text(
                l10n.translateWithParams('a_points', {'n': formatPoints(points)}),
                style: t.body(12.5, color: t.muted),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text((question['prompt'] ?? '').toString(), style: t.serif(17)),
          const SizedBox(height: 14),
          if (isOpenQuestion(question['type']))
            ..._upload(context, l10n, t, question, answer, compact)
          else
            for (final option
                in (question['options'] as List).cast<Map<String, dynamic>>())
              _option(l10n, t, id, option, answer),
        ],
      ),
    );
  }

  Widget _option(
    AppLocalizations l10n,
    DesktopTheme t,
    String questionId,
    Map<String, dynamic> option,
    Map<String, dynamic>? answer,
  ) {
    final optionId = option['id'].toString();
    final locked = submission != null;
    final chosen = locked
        ? (answer?['selected_option_id']?.toString() == optionId)
        : selected[questionId] == optionId;
    // Only the student's own choice is marked; the key stays with the teacher.
    final bool? right =
        locked && chosen ? (answer?['mcq_is_correct'] == true) : null;
    final colour = right == null
        ? t.accent
        : (right ? AssignmentStatus.graded : AssignmentStatus.overdue)
            .colour(t);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: chosen,
        child: Material(
          color: chosen
              ? colour.withValues(alpha: t.isDark ? 0.14 : 0.07)
              : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: chosen ? colour : t.line,
              width: chosen ? 1.5 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: locked || submitting
                ? null
                : () => onSelect(questionId, optionId),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Icon(
                    right == null
                        ? (chosen
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded)
                        : (right
                            ? Icons.check_circle_rounded
                            : Icons.cancel_rounded),
                    size: 20,
                    color: chosen ? colour : t.muted,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      (option['option_text'] ?? '').toString(),
                      style: t.body(14.5),
                    ),
                  ),
                  if (right != null)
                    Text(
                      '${l10n.translate(right ? 'a_correct' : 'a_incorrect')}'
                      '  ·  ${formatPoints(answer?['mcq_points_awarded'] as num?)}',
                      style:
                          t.body(13, color: colour, weight: FontWeight.w700),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _upload(
    BuildContext context,
    AppLocalizations l10n,
    DesktopTheme t,
    Map<String, dynamic> question,
    Map<String, dynamic>? answer,
    bool compact,
  ) {
    final id = question['id'].toString();
    final isDoc = question['type'] == 'open_doc';
    final icon =
        isDoc ? Icons.description_rounded : Icons.picture_as_pdf_rounded;
    final formats = isDoc ? 'DOC, DOCX, ODT, RTF' : 'PDF';

    if (submission != null) {
      final url = (answer?['student_answer_pdf_url'] ?? '').toString();
      final points = answer?['teacher_points'] as num?;
      final feedback = (answer?['teacher_feedback'] ?? '').toString().trim();
      final colour = (points == null
              ? AssignmentStatus.awaiting
              : AssignmentStatus.graded)
          .colour(t);
      return [
        if (url.isEmpty)
          Text(
            l10n.translate('a_no_file_sent'),
            style: t.body(14, color: t.muted),
          )
        else
          _FileRow(
            icon: icon,
            title: l10n.translate('a_your_file'),
            detail: url.split('.').last.toUpperCase(),
            actions: [
              _outline(
                t,
                icon: Icons.open_in_new_rounded,
                label: l10n.translate('a_open'),
                onPressed: () => openRemoteFile(url),
              ),
            ],
          ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colour.withValues(alpha: t.isDark ? 0.14 : 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: points == null
              ? Text(
                  l10n.assignmentWaitingReview,
                  style: t.body(14, color: colour, weight: FontWeight.w600),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${formatPoints(points)} / '
                      '${formatPoints(question['points'] as num?)}',
                      style: t.serif(22, color: colour),
                    ),
                    if (feedback.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        l10n.translate('a_feedback'),
                        style: t.body(12, color: t.muted),
                      ),
                      Text(feedback, style: t.body(14.5)),
                    ],
                  ],
                ),
        ),
      ];
    }

    final file = files[id];
    if (file != null) {
      return [
        _FileRow(
          icon: icon,
          title: file.name,
          detail: _size(file.size),
          actions: [
            if (compact)
              IconButton(
                onPressed: submitting ? null : () => onPick(id, isDoc: isDoc),
                icon: const Icon(Icons.sync_rounded, size: 20),
                color: t.accent,
                tooltip: l10n.translate('a_replace'),
              )
            else
              _outline(
                t,
                icon: Icons.sync_rounded,
                label: l10n.translate('a_replace'),
                onPressed: submitting ? null : () => onPick(id, isDoc: isDoc),
              ),
            IconButton(
              onPressed: submitting ? null : () => onRemove(id),
              icon: const Icon(Icons.close_rounded, size: 20),
              color: t.muted,
              tooltip: l10n.translate('a_remove'),
            ),
          ],
        ),
      ];
    }

    return [
      Material(
        color: t.accent.withValues(alpha: t.isDark ? 0.06 : 0.04),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: t.line, width: 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: submitting ? null : () => onPick(id, isDoc: isDoc),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                children: [
                  Icon(Icons.cloud_upload_outlined, size: 34, color: t.accent),
                  const SizedBox(height: 8),
                  Text(
                    l10n.translate(isDoc ? 'a_add_doc' : 'a_add_pdf'),
                    style: t.body(15, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.translateWithParams(
                      'a_formats',
                      {'formats': formats},
                    ),
                    style: t.body(12.5, color: t.muted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ];
  }

  Widget _aside(BuildContext context, AppLocalizations l10n, DesktopTheme t) {
    final due = parseDate(assignment['due_date']);
    final handedIn = submission != null;
    final status = assignmentStatus(
      handedIn: handedIn,
      due: due,
      questions: questions,
      answers: _answers,
    );
    final total = totalPoints(questions);
    final open = questions.where((q) => isOpenQuestion(q['type'])).toList();
    final mcq = questions.where((q) => !isOpenQuestion(q['type'])).toList();
    final submittedAt = parseDate(submission?['submitted_at']);

    Widget line(String label, String value) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(label, style: t.body(13.5, color: t.muted)),
              ),
              Text(value, style: t.body(13.5, weight: FontWeight.w700)),
            ],
          ),
        );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: t.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusPill(status),
          const SizedBox(height: 16),
          Text(l10n.translate('a_due'), style: t.body(12, color: t.muted)),
          Text(
            due == null ? l10n.translate('a_no_due') : formatDay(context, due),
            style: t.serif(19),
          ),
          if (due != null)
            Text(
              relativeDay(l10n, due),
              style: t.body(
                13,
                color: status == AssignmentStatus.overdue
                    ? status.colour(t)
                    : t.muted,
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1, color: t.line),
          ),
          if (!handedIn) ...[
            line(l10n.translate('a_total'), formatPoints(total)),
            line(
              l10n.translate('a_answered'),
              '$_answered / ${questions.length}',
            ),
            const SizedBox(height: 10),
            _progress(t),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: _submitButton(context, l10n, t),
            ),
          ] else ...[
            Text(
              l10n.translate(
                status == AssignmentStatus.graded ? 'a_score' : 'a_partial',
              ),
              style: t.body(12, color: t.muted),
            ),
            Text(
              '${formatPoints(submission?['final_score_total'] as num?)} / '
              '${formatPoints(total)}',
              style: t.serif(38),
            ),
            if (mcq.isNotEmpty)
              line(
                l10n.translate('a_mcq_part'),
                '${formatPoints(submission?['mcq_score_total'] as num?)} / '
                '${formatPoints(totalPoints(mcq))}',
              ),
            if (open.isNotEmpty)
              line(
                l10n.translate('a_open_part'),
                status == AssignmentStatus.graded
                    ? '${formatPoints(submission?['open_score_total'] as num?)}'
                        ' / ${formatPoints(totalPoints(open))}'
                    : l10n.translate('a_status_awaiting'),
              ),
            if (submittedAt != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(
                  l10n.translateWithParams(
                    'a_submitted_on',
                    {'date': formatDay(context, submittedAt)},
                  ),
                  style: t.body(12.5, color: t.muted),
                ),
              ),
          ],
        ],
      ),
    );
  }

  static String _size(int bytes) => bytes < 1024 * 1024
      ? '${(bytes / 1024).ceil()} Ko'
      : '${(bytes / (1024 * 1024)).toStringAsFixed(1)} Mo';

  static Widget _outline(
    DesktopTheme t, {
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
  }) =>
      OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 17),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: t.accent,
          side: BorderSide(color: t.line),
        ),
      );
}

class _FileRow extends StatelessWidget {
  const _FileRow({
    required this.icon,
    required this.title,
    required this.detail,
    required this.actions,
  });

  final IconData icon;
  final String title;
  final String detail;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final t = DesktopTheme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: t.line),
      ),
      child: Row(
        children: [
          Icon(icon, color: t.accent, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.body(14.5, weight: FontWeight.w700),
                ),
                Text(detail, style: t.body(12.5, color: t.muted)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ...actions,
        ],
      ),
    );
  }
}
