import 'package:center_for_biblical_studies/router/routes.dart';
import 'package:go_router/go_router.dart';
import 'package:center_for_biblical_studies/features/assignments/assignments_list.dart';
import 'package:center_for_biblical_studies/responsiveness/breakpoints.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_ui.dart';
import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/services/supabase_service.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_page_frame.dart';
import 'package:flutter/material.dart';

/// Raised when work is handed in, so the list behind shows it.
final assignmentsChanged = ValueNotifier<int>(0);

class CourseAssignmentsPage extends StatefulWidget {
  final String courseId;
  final bool embedded;

  const CourseAssignmentsPage({
    super.key,
    required this.courseId,
    this.embedded = false,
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
    assignmentsChanged.addListener(_reload);
  }

  Future<void> _reload() async {
    setState(() {
      _future =
          _apiService.fetchPublishedAssignmentsForCourse(widget.courseId);
    });
  }

  void _open(String assignmentId) =>
      context.go(Routes.assignment(widget.courseId, assignmentId));

  @override
  void dispose() {
    assignmentsChanged.removeListener(_reload);
    super.dispose();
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
