import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_ui.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// What the student is asked to do, from the types of its questions.
enum AssignmentKind { quiz, written, pdf, mixed }

/// Where the student stands with an assignment.
enum AssignmentStatus { overdue, todo, awaiting, graded }

bool isOpenQuestion(Object? type) => type == 'open_pdf' || type == 'open_doc';

AssignmentKind assignmentKind(List<Map<String, dynamic>> questions) {
  final types = questions.map((q) => q['type']?.toString()).toSet();
  if (types.length != 1) return AssignmentKind.mixed;
  return switch (types.first) {
    'mcq_single' => AssignmentKind.quiz,
    'open_doc' => AssignmentKind.written,
    'open_pdf' => AssignmentKind.pdf,
    _ => AssignmentKind.mixed,
  };
}

/// [answers] maps a question id to the student's answer. A submission without
/// answers did not go through, so it does not count as handed in.
bool isHandedIn(
  Map<String, dynamic>? submission,
  List<Map<String, dynamic>> questions,
  Map<String, dynamic> answers,
) =>
    submission != null && (questions.isEmpty || answers.isNotEmpty);

AssignmentStatus assignmentStatus({
  required bool handedIn,
  required DateTime? due,
  required List<Map<String, dynamic>> questions,
  required Map<String, dynamic> answers,
}) {
  if (!handedIn) {
    return due != null && due.isBefore(DateTime.now())
        ? AssignmentStatus.overdue
        : AssignmentStatus.todo;
  }
  // Multiple choice is marked at once; files wait for the teacher.
  final waiting = questions.any((q) {
    if (!isOpenQuestion(q['type'])) return false;
    final answer = answers[q['id']?.toString()] as Map<String, dynamic>?;
    return answer?['teacher_points'] == null;
  });
  return waiting ? AssignmentStatus.awaiting : AssignmentStatus.graded;
}

double totalPoints(List<Map<String, dynamic>> questions) => questions.fold(
      0,
      (sum, q) => sum + ((q['points'] as num?)?.toDouble() ?? 0),
    );

/// 3.0 reads as "3", 2.5 stays "2.5".
String formatPoints(num? value) {
  final v = (value ?? 0).toDouble();
  return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
}

DateTime? parseDate(Object? value) =>
    DateTime.tryParse(value?.toString() ?? '')?.toLocal();

String formatDay(BuildContext context, DateTime date) => DateFormat.MMMEd(
      Localizations.localeOf(context).toString(),
    ).format(date);

/// "in 3 days", "tomorrow", "4 days ago".
String relativeDay(AppLocalizations l10n, DateTime date) {
  final now = DateTime.now();
  final days = DateTime.utc(date.year, date.month, date.day)
      .difference(DateTime.utc(now.year, now.month, now.day))
      .inDays;
  if (days == 0) return l10n.translate('a_today');
  if (days == 1) return l10n.translate('a_tomorrow');
  if (days == -1) return l10n.translate('a_yesterday');
  return days > 0
      ? l10n.translateWithParams('a_in_days', {'n': '$days'})
      : l10n.translateWithParams('a_days_ago', {'n': '${-days}'});
}

extension AssignmentKindLook on AssignmentKind {
  IconData get icon => switch (this) {
        AssignmentKind.quiz => Icons.checklist_rounded,
        AssignmentKind.written => Icons.edit_note_rounded,
        AssignmentKind.pdf => Icons.picture_as_pdf_rounded,
        AssignmentKind.mixed => Icons.dashboard_customize_rounded,
      };

  Color get colour => switch (this) {
        AssignmentKind.quiz => const Color(0xFF7A5408),
        AssignmentKind.written => const Color(0xFF1F5650),
        AssignmentKind.pdf => const Color(0xFF2C3F66),
        AssignmentKind.mixed => const Color(0xFF5E2D52),
      };

  String label(AppLocalizations l10n) => l10n.translate('a_kind_$name');
}

extension AssignmentStatusLook on AssignmentStatus {
  Color colour(DesktopTheme t) => switch (this) {
        AssignmentStatus.overdue =>
          t.isDark ? const Color(0xFFFF9B87) : const Color(0xFFB23A2A),
        AssignmentStatus.todo =>
          t.isDark ? DesktopTheme.gold : const Color(0xFF8A5A0B),
        AssignmentStatus.awaiting =>
          t.isDark ? const Color(0xFF9CC3EE) : const Color(0xFF2F5C8C),
        AssignmentStatus.graded =>
          t.isDark ? const Color(0xFF86D7A4) : const Color(0xFF246B43),
      };

  String label(AppLocalizations l10n) => l10n.translate('a_status_$name');
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key});

  final AssignmentStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    final t = DesktopTheme.of(context);
    final colour = status.colour(t);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: colour.withValues(alpha: t.isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label(l10n),
        style: t.body(12.5, color: colour, weight: FontWeight.w700),
      ),
    );
  }
}

class KindTile extends StatelessWidget {
  const KindTile(this.kind, {super.key, this.size = 52});

  final AssignmentKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: kind.colour,
        borderRadius: BorderRadius.circular(size * 0.27),
      ),
      child: Icon(kind.icon, color: Colors.white, size: size * 0.5),
    );
  }
}
