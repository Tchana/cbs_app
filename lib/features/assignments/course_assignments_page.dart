import 'package:center_for_biblical_studies/features/assignments/assignment_page.dart';
import 'package:center_for_biblical_studies/features/assignments/assignments_list.dart';
import 'package:center_for_biblical_studies/responsiveness/breakpoints.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_ui.dart';
import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/services/supabase_service.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_page_frame.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CourseAssignmentsPage extends StatefulWidget {
  final String courseId;
  final bool embedded;
  final void Function(String assignmentId)? onOpenAssignment;

  const CourseAssignmentsPage({
    super.key,
    required this.courseId,
    this.embedded = false,
    this.onOpenAssignment,
  });

  @override
  State<CourseAssignmentsPage> createState() => _CourseAssignmentsPageState();
}

class _CourseAssignmentsPageState extends State<CourseAssignmentsPage> {
  final SupabaseService _apiService = SupabaseService();

  Future<List<Map<String, dynamic>>>? _future;

  @override
  void initState() {
    super.initState();
    _future = _apiService.fetchPublishedAssignmentsForCourse(widget.courseId);
  }

  Future<void> _reload() async {
    setState(() {
      _future =
          _apiService.fetchPublishedAssignmentsForCourse(widget.courseId);
    });
  }

  Future<void> _open(String assignmentId) async {
    final openInShell = widget.onOpenAssignment;
    if (openInShell != null) {
      openInShell(assignmentId);
      return;
    }
    await Get.to(() => AssignmentPage(assignmentId: assignmentId));
    // The work may have been handed in meanwhile.
    if (mounted) await _reload();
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
              title: Text(l10n.assignmentsTitle),
              centerTitle: false,
            ),
      body: SafeArea(
        child: DesktopPageFrame(
          padding: EdgeInsets.zero,
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(color: t.accent),
                );
              }

              final items = snapshot.data ?? [];
              if (items.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.assignmentsEmpty,
                      textAlign: TextAlign.center,
                      style: t.body(14, color: t.muted),
                    ),
                  ),
                );
              }

              return Padding(
                padding:
                    EdgeInsets.symmetric(horizontal: widget.embedded ? 0 : side),
                child: AssignmentsList(
                  items: items,
                  onOpen: _open,
                  onRefresh: _reload,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
