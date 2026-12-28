import 'package:center_for_biblical_studies/features/assignments/assignment_status.dart';
import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_ui.dart';
import 'package:flutter/material.dart';

class _Entry {
  _Entry(this.row) {
    questions =
        (row['questions'] as List? ?? const []).cast<Map<String, dynamic>>();
    final submissions = (row['submissions'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    final submission = submissions.isEmpty ? null : submissions.first;
    final answers = <String, dynamic>{
      for (final a in (submission?['answers'] as List? ?? const []))
        (a as Map)['question_id'].toString(): Map<String, dynamic>.from(a),
    };
    final handedIn = isHandedIn(submission, questions, answers);
    due = parseDate(row['due_date']);
    status = assignmentStatus(
      handedIn: handedIn,
      due: due,
      questions: questions,
      answers: answers,
    );
    score = handedIn
        ? (submission?['final_score_total'] as num?)?.toDouble()
        : null;
  }

  final Map<String, dynamic> row;
  late final List<Map<String, dynamic>> questions;
  late final DateTime? due;
  late final AssignmentStatus status;
  late final double? score;
}

/// The assignments of a course: what is left to do first, then what waits for
/// marking, then marked work with its score.
class AssignmentsList extends StatefulWidget {
  const AssignmentsList({
    super.key,
    required this.items,
    required this.onOpen,
    required this.onRefresh,
  });

  final List<Map<String, dynamic>> items;
  final void Function(String assignmentId) onOpen;
  final Future<void> Function() onRefresh;

  @override
  State<AssignmentsList> createState() => _AssignmentsListState();
}

class _AssignmentsListState extends State<AssignmentsList> {
  AssignmentStatus? _filter;

  int _compare(_Entry a, _Entry b) {
    if (a.status != b.status) return a.status.index - b.status.index;
    final left = a.due ?? DateTime(9999);
    final right = b.due ?? DateTime(9999);
    // Soonest first while there is work to do, latest first once handed in.
    return a.status.index <= AssignmentStatus.todo.index
        ? left.compareTo(right)
        : right.compareTo(left);
  }

  @override
  Widget build(BuildContext context) {
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    final t = DesktopTheme.of(context);
    final entries = widget.items.map(_Entry.new).toList()..sort(_compare);
    final shown = entries
        .where((e) => _filter == null || e.status == _filter)
        .toList();

    Widget chip(AssignmentStatus? status, String label) {
      final count = status == null
          ? entries.length
          : entries.where((e) => e.status == status).length;
      final selected = _filter == status;
      return ChoiceChip(
        label: Text('$label  $count'),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => setState(() => _filter = status),
        labelStyle: t.body(
          13,
          color: selected ? t.onAccent : t.ink,
          weight: FontWeight.w600,
        ),
        selectedColor: t.accent,
        backgroundColor: t.surface,
        side: BorderSide(color: selected ? t.accent : t.line),
        shape: const StadiumBorder(),
      );
    }

    final chips = [
      chip(null, l10n.translate('a_all')),
      for (final status in AssignmentStatus.values)
        chip(status, status.label(l10n)),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 560;
        return RefreshIndicator(
          color: t.accent,
          onRefresh: widget.onRefresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: 12, bottom: 32),
            children: [
              if (compact)
                // One swipeable line; pulling down refreshes.
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final c in chips)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: c,
                        ),
                    ],
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: Wrap(spacing: 8, runSpacing: 8, children: chips),
                    ),
                    IconButton(
                      onPressed: widget.onRefresh,
                      icon: const Icon(Icons.refresh_rounded),
                      color: t.accent,
                      tooltip: l10n.refresh,
                    ),
                  ],
                ),
              SizedBox(height: compact ? 12 : 18),
              if (shown.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: Text(
                    l10n.translate('a_nothing_here'),
                    textAlign: TextAlign.center,
                    style: t.body(14, color: t.muted),
                  ),
                ),
              for (final entry in shown) ...[
                _AssignmentRow(entry: entry, onOpen: widget.onOpen),
                const SizedBox(height: 12),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _AssignmentRow extends StatelessWidget {
  const _AssignmentRow({required this.entry, required this.onOpen});

  final _Entry entry;
  final void Function(String assignmentId) onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    final t = DesktopTheme.of(context);
    final row = entry.row;
    final kind = assignmentKind(entry.questions);
    final lesson = (row['lesson_title'] as String?)?.trim() ?? '';
    final hasFile = (row['pdf_url']?.toString() ?? '').isNotEmpty;
    final count = entry.questions.length;
    final due = entry.due;

    final meta = [
      kind.label(l10n),
      count == 1
          ? l10n.translate('a_one_question')
          : l10n.translateWithParams('a_questions', {'n': '$count'}),
      l10n.translateWithParams(
        'a_points',
        {'n': formatPoints(totalPoints(entry.questions))},
      ),
      if (lesson.isNotEmpty) lesson,
    ].join('  ·  ');

    final dueColour = entry.status == AssignmentStatus.overdue
        ? entry.status.colour(t)
        : t.muted;

    return Material(
      color: t.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: t.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => onOpen(row['id'].toString()),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final roomy = constraints.maxWidth >= 640;
              final dueText = due == null
                  ? l10n.translate('a_no_due')
                  : '${formatDay(context, due)}  ·  ${relativeDay(l10n, due)}';
              final score = entry.status == AssignmentStatus.graded
                  ? '${formatPoints(entry.score)} / '
                      '${formatPoints(totalPoints(entry.questions))}'
                  : null;
              if (constraints.maxWidth < 480) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        KindTile(kind, size: 42),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (row['title'] ?? '').toString(),
                                style: t.serif(16),
                              ),
                              const SizedBox(height: 3),
                              Text(meta, style: t.body(12.5, color: t.muted)),
                            ],
                          ),
                        ),
                        if (hasFile)
                          Icon(
                            Icons.attach_file_rounded,
                            size: 16,
                            color: t.muted,
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            dueText,
                            style: t.body(
                              12.5,
                              color: dueColour,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (score != null) ...[
                          Text(score, style: t.serif(18)),
                          const SizedBox(width: 10),
                        ],
                        StatusPill(entry.status),
                      ],
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  KindTile(kind),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                (row['title'] ?? '').toString(),
                                style: t.serif(18),
                              ),
                            ),
                            if (hasFile) ...[
                              const SizedBox(width: 8),
                              Tooltip(
                                message: l10n.translate('a_attachment'),
                                child: Icon(
                                  Icons.attach_file_rounded,
                                  size: 17,
                                  color: t.muted,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(meta, style: t.body(13, color: t.muted)),
                        if (!roomy) ...[
                          const SizedBox(height: 4),
                          Text(dueText, style: t.body(13, color: dueColour)),
                        ],
                      ],
                    ),
                  ),
                  if (roomy) ...[
                    const SizedBox(width: 16),
                    SizedBox(
                      width: 170,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.translate('a_due'),
                            style: t.body(11.5, color: t.muted),
                          ),
                          Text(
                            due == null
                                ? l10n.translate('a_no_due')
                                : formatDay(context, due),
                            style: t.body(13.5, weight: FontWeight.w600),
                          ),
                          if (due != null)
                            Text(
                              relativeDay(l10n, due),
                              style: t.body(12.5, color: dueColour),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 124,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (entry.status == AssignmentStatus.graded) ...[
                          Text(
                            '${formatPoints(entry.score)} / '
                            '${formatPoints(totalPoints(entry.questions))}',
                            style: t.serif(22),
                          ),
                          const SizedBox(height: 4),
                        ],
                        StatusPill(entry.status),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right_rounded, color: t.muted),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
