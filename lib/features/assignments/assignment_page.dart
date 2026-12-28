import 'package:center_for_biblical_studies/features/assignments/course_assignments_page.dart';
import 'package:center_for_biblical_studies/features/assignments/assignment_drafts.dart';
import 'package:center_for_biblical_studies/features/assignments/assignment_status.dart';
import 'package:center_for_biblical_studies/features/assignments/assignment_view.dart';
import 'package:center_for_biblical_studies/responsiveness/breakpoints.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_ui.dart';
import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/services/supabase_service.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_page_frame.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

class AssignmentPage extends StatefulWidget {
  final String assignmentId;
  final bool embedded;

  const AssignmentPage({
    super.key,
    required this.assignmentId,
    this.embedded = false,
  });

  @override
  State<AssignmentPage> createState() => _AssignmentPageState();
}

class _AssignmentPageState extends State<AssignmentPage> {
  final SupabaseService _apiService = SupabaseService();

  late Future<List<Map<String, dynamic>?>> _future;

  Map<String, dynamic>? _details;

  // Answers state (only used when submission doesn't exist yet).
  final _selectedOptionByQuestionId = <String, String?>{};
  final _fileByQuestionId = <String, PlatformFile?>{};

  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    // Kept in state: building a new future on each rebuild would flash the
    // spinner every time an answer is picked.
    _future = _load();
  }

  Future<List<Map<String, dynamic>?>> _load() async {
    // Put back what was started earlier, before the questions are shown.
    _selectedOptionByQuestionId
        .addAll(await AssignmentDrafts.choices(widget.assignmentId));
    _fileByQuestionId.addAll(AssignmentDrafts.files(widget.assignmentId));
    return Future.wait<Map<String, dynamic>?>([
      _apiService.fetchAssignmentDetails(widget.assignmentId),
      _apiService.fetchMySubmissionForAssignment(widget.assignmentId),
    ]);
  }

  void _select(String questionId, String optionId) {
    setState(() => _selectedOptionByQuestionId[questionId] = optionId);
    AssignmentDrafts.saveChoices(
      widget.assignmentId,
      _selectedOptionByQuestionId,
    );
  }

  void _setFile(String questionId, PlatformFile? file) {
    setState(() => _fileByQuestionId[questionId] = file);
    AssignmentDrafts.files(widget.assignmentId)[questionId] = file;
  }

  void _initAnswerStateIfNeeded(List<Map<String, dynamic>> questions) {
    for (final q in questions) {
      final qid = q['id']?.toString();
      if (qid == null) continue;

      if (!_selectedOptionByQuestionId.containsKey(qid)) {
        _selectedOptionByQuestionId[qid] = null;
      }
      if (!_fileByQuestionId.containsKey(qid)) {
        _fileByQuestionId[qid] = null;
      }
    }
  }

  Future<void> _pickOpenFile(String questionId, {required bool isDoc}) async {
    final res = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: isDoc
          ? ['doc', 'docx', 'odt', 'rtf']
          : ['pdf'],
      withData: true,
    );

    if (res == null || res.files.isEmpty) return;
    final file = res.files.single;
    if (file.bytes == null || !mounted) return;

    _setFile(questionId, file);
  }

  Future<void> _submit() async {
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    if (_details == null) return;
    final questions = (_details!['questions'] as List).cast<Map<String, dynamic>>();

    // Validate MCQ answers (single-choice).
    for (final q in questions) {
      final qid = q['id']?.toString();
      final type = (q['type'] ?? '').toString();
      if (qid == null) continue;

      if (type == 'mcq_single') {
        final selected = _selectedOptionByQuestionId[qid];
        if (selected == null || selected.toString().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.assignmentAnswerAllMcq)),
          );
          return;
        }
      }
    }

    setState(() => _submitting = true);
    try {
      await _apiService.submitAssignment(
        assignmentId: widget.assignmentId,
        questions: questions,
        selectedOptionByQuestionId: _selectedOptionByQuestionId,
        fileByQuestionId: _fileByQuestionId,
      );
      await AssignmentDrafts.clear(widget.assignmentId);
      assignmentsChanged.value++;
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.translate('a_sent'))));
      setState(_reload);
    } catch (e) {
      debugPrint('Assignment submission failed: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.translate('a_failed'))));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    final t = DesktopTheme.of(context);
    final side = Adaptive.isDesktop(context) ? DesktopTheme.gutter : 16.0;

    return Scaffold(
      backgroundColor: t.canvas,
      appBar: widget.embedded
          ? null
          : AppBar(
              title: Text(l10n.assignmentTitleFallback),
              centerTitle: false,
            ),
      body: SafeArea(
        child: DesktopPageFrame(
          padding: EdgeInsets.zero,
          child: FutureBuilder<List<Map<String, dynamic>?>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(color: t.accent),
                );
              }

              final details = snapshot.data?[0];
              var submission = snapshot.data?[1];

              if (details == null) {
                return Center(
                  child: Text(
                    l10n.assignmentNotFound,
                    style: t.body(15, color: t.muted),
                  ),
                );
              }

              _details = details;
              final assignment = details['assignment'] as Map<String, dynamic>;
              final questions = (details['questions'] as List)
                  .cast<Map<String, dynamic>>();
              _initAnswerStateIfNeeded(questions);

              final answers = (submission?['answers_by_question_id']
                      as Map<String, dynamic>?) ??
                  <String, dynamic>{};
              if (!isHandedIn(submission, questions, answers)) {
                submission = null;
              }

              return Padding(
                // Inside the shell the courses page already sets the margins.
                padding:
                    EdgeInsets.symmetric(horizontal: widget.embedded ? 0 : side),
                child: AssignmentView(
                  assignment: assignment,
                  questions: questions,
                  submission: submission,
                  selected: _selectedOptionByQuestionId,
                  files: _fileByQuestionId,
                  submitting: _submitting,
                  onSelect: _select,
                  onPick: _pickOpenFile,
                  onRemove: (question) => _setFile(question, null),
                  onSubmit: _submit,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
