import 'package:center_for_biblical_studies/data/controllers/data_controller.dart';
import 'package:center_for_biblical_studies/data/authentication/register_data.dart';
import 'package:center_for_biblical_studies/data/courses/course_data.dart';
import 'package:center_for_biblical_studies/data/group/group_data.dart';
import 'package:center_for_biblical_studies/data/library/library_data.dart';
import 'package:center_for_biblical_studies/features/courses/lesson_page.dart';
import 'package:center_for_biblical_studies/features/courses/video_viewer_screen.dart';
import 'package:center_for_biblical_studies/features/dashboard/dashboard_page.dart';
import 'package:center_for_biblical_studies/features/forum/group_chat_page.dart';
import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/responsiveness/breakpoints.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_page_frame.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_ui.dart';
import 'package:center_for_biblical_studies/router/routes.dart';
import 'package:center_for_biblical_studies/services/supabase_service.dart';
import 'package:center_for_biblical_studies/shared/resolve_storage_view_url.dart';
import 'package:center_for_biblical_studies/utils/app_colors.dart';
import 'package:center_for_biblical_studies/utils/text_styles.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';

// A page opened from its address has only an id: these load what it names.

/// Shows [builder] once the record an address names has been found.
class RouteLoader<T> extends StatefulWidget {
  const RouteLoader({
    super.key,
    required this.cached,
    required this.fetch,
    required this.builder,
  });

  /// What is already loaded, if anything.
  final T? Function() cached;
  final Future<T?> Function() fetch;
  final Widget Function(BuildContext context, T value) builder;

  @override
  State<RouteLoader<T>> createState() => _RouteLoaderState<T>();
}

class _RouteLoaderState<T> extends State<RouteLoader<T>> {
  T? _value;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _value = widget.cached();
    if (_value == null) _load();
  }

  Future<void> _load() async {
    _loading = true;
    T? value;
    try {
      value = await widget.fetch();
    } catch (e) {
      debugPrint('Could not open this page: $e');
    }
    if (!mounted) return;
    setState(() {
      _value = value;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final value = _value;
    if (value != null) return widget.builder(context, value);
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return const NotFoundPage();
  }
}

/// An address that names nothing this person can see.
class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.noItemsFound),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.go(Routes.home),
              child: Text(l10n.navHome),
            ),
          ],
        ),
      ),
    );
  }
}

DataController get _data => Get.find<DataController>();

class CourseRoute extends StatelessWidget {
  const CourseRoute({super.key, required this.courseId});

  final String courseId;

  CourseData? _find() =>
      _data.courses.firstWhereOrNull((c) => c.id == courseId);

  @override
  Widget build(BuildContext context) {
    return RouteLoader<CourseData>(
      key: ValueKey(courseId),
      cached: _find,
      fetch: () async {
        _data.setCourses(await const SupabaseService().fetchCourses());
        return _find();
      },
      builder: (context, course) => Adaptive.isDesktop(context)
          ? DesktopDetail(
              child: LessonPage(key: ValueKey(course.id), courseData: course),
            )
          : CourseDetailsPage(course: course),
    );
  }
}

/// A course on a phone: its own screen with a back button.
class CourseDetailsPage extends StatelessWidget {
  const CourseDetailsPage({super.key, required this.course});

  final CourseData course;

  @override
  Widget build(BuildContext context) {
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final title = (course.title ?? '').trim();
    return Scaffold(
      backgroundColor: isDark ? CbsColors.darkBg : CbsColors.backgroundColor,
      appBar: AppBar(
        title: Text(
          title.isNotEmpty ? title : l10n.courseDefault,
          style: smallStyle18.copyWith(fontWeight: FontWeight.w600),
        ),
        centerTitle: false,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: LessonPage(courseData: course),
        ),
      ),
    );
  }
}

/// A page shown beside the desktop menu, under the shell's back button.
class DesktopDetail extends StatelessWidget {
  const DesktopDetail({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DesktopTheme.of(context).canvas,
      body: SafeArea(
        child: DesktopPageFrame(
          padding: const EdgeInsets.symmetric(
            horizontal: DesktopTheme.gutter,
            vertical: 8,
          ),
          child: child,
        ),
      ),
    );
  }
}

class TeacherRoute extends StatelessWidget {
  const TeacherRoute({super.key, required this.teacherId});

  final String teacherId;

  RegisterData? _find() =>
      _data.teachers.firstWhereOrNull((t) => t.id == teacherId);

  @override
  Widget build(BuildContext context) {
    return RouteLoader<RegisterData>(
      key: ValueKey(teacherId),
      cached: _find,
      fetch: () async {
        _data.setTeachers(await const SupabaseService().fetchTeachers());
        return _find();
      },
      builder: (context, teacher) => TeacherDetailsPage(
        teacher: teacher,
        onContact: () => openTeacherWhatsAppContact(
          context: context,
          supabase: const SupabaseService(),
          teacher: teacher,
        ),
      ),
    );
  }
}

class BookRoute extends StatelessWidget {
  const BookRoute({super.key, required this.bookId});

  final String bookId;

  LibraryData? _find() => _data.books.firstWhereOrNull((b) => b.id == bookId);

  @override
  Widget build(BuildContext context) {
    return RouteLoader<LibraryData>(
      key: ValueKey(bookId),
      cached: _find,
      fetch: () async {
        _data.setBooks(await const SupabaseService().fetchBooks());
        return _find();
      },
      builder: (context, book) => BookDetailsPage(book: book),
    );
  }
}

/// A discussion room on a phone.
class ChatRoute extends StatelessWidget {
  const ChatRoute({super.key, required this.roomId});

  final String roomId;

  GroupData? _find() => _data.groups.firstWhereOrNull((g) => g.uuid == roomId);

  @override
  Widget build(BuildContext context) {
    return RouteLoader<GroupData>(
      key: ValueKey(roomId),
      cached: _find,
      fetch: () async {
        _data.setGroups(await const SupabaseService().fetchGroups());
        return _find();
      },
      builder: (context, group) => GroupChatPage(group: group),
    );
  }
}

class VideoRoute extends StatelessWidget {
  const VideoRoute({super.key, required this.url, this.title});

  final String url;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return RouteLoader<String>(
      key: ValueKey(url),
      cached: () => null,
      fetch: () => resolveStorageViewUrl(url),
      builder: (context, signed) =>
          VideoViewerScreen(url: signed, originalUrl: url, title: title),
    );
  }
}
