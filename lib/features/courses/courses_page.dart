import 'package:center_for_biblical_studies/router/routes.dart';
import 'package:go_router/go_router.dart';
import 'package:center_for_biblical_studies/data/controllers/data_controller.dart';
import 'package:center_for_biblical_studies/data/courses/course_data.dart';
import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/responsiveness/breakpoints.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_page_frame.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_ui.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_shell_controller.dart';
import 'package:center_for_biblical_studies/services/recent_access_service.dart';
import 'package:center_for_biblical_studies/services/supabase_service.dart';
import 'package:center_for_biblical_studies/shared/course_card_widget.dart';
import 'package:center_for_biblical_studies/utils/app_colors.dart';
import 'package:center_for_biblical_studies/utils/app_sizes.dart';
import 'package:center_for_biblical_studies/utils/text_styles.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CoursesPage extends StatefulWidget {
  const CoursesPage({super.key});

  @override
  State<CoursesPage> createState() => _CoursesPageState();
}

class _CoursesPageState extends State<CoursesPage>
    with TickerProviderStateMixin {
  final DataController dataController = Get.find<DataController>();
  final SupabaseService apiService = SupabaseService();

  late final TabController _tabController =
      TabController(length: 3, vsync: this);

  Worker? _searchWorker;
  DesktopShellController? _shellController;
  bool _inlineSearchEnabled = false;

  Future<void> fetchData() async {
    try {
      final courses = await apiService.fetchCourses();
      dataController.setCourses(courses);
    } catch (_) {}
  }

  DesktopShellController get _shell => _shellController!;

  @override
  void initState() {
    super.initState();
    _shellController = ensureDesktopShellController();
    fetchData();
    _searchWorker = ever<String>(_shell.searchQuery, (_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    });
  }

  void _configureDesktopSearch(AppLocalizations l10n) {
    if (_inlineSearchEnabled || !Adaptive.isDesktop(context)) return;
    _inlineSearchEnabled = true;
    _shell.enableInlineSearch(l10n.searchHint);
  }

  void _openCourse(CourseData course, AppLocalizations l10n) {
    RecentAccessService.markCourseAccessed(course.id);
    final id = course.id ?? '';
    if (id.isNotEmpty) context.go(Routes.course(id));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!Adaptive.isDesktop(context)) return;
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _configureDesktopSearch(l10n);
    });
  }

  @override
  void dispose() {
    _searchWorker?.dispose();
    if (Get.isRegistered<DesktopShellController>()) {
      _shell.disableInlineSearch();
    }
    _inlineSearchEnabled = false;
    _tabController.dispose();
    super.dispose();
  }

  List<CourseData> _filterCourses(List<CourseData> courses, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return courses;

    return courses.where((course) {
      final title = (course.title ?? '').toLowerCase();
      final description = (course.description ?? '').toLowerCase();
      final teacher = course.teacher;
      final teacherName =
          '${teacher?.firstName ?? ''} ${teacher?.lastName ?? ''}'.trim().toLowerCase();
      return title.contains(q) ||
          description.contains(q) ||
          teacherName.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDesktop = Adaptive.isDesktop(context);

    return Obx(() {
      final filtered = _filterCourses(
        dataController.courses,
        _shell.searchQuery.value,
      );

      return Scaffold(
        backgroundColor:
            isDesktop
            ? DesktopTheme.of(context).canvas
            : (isDark ? CbsColors.darkBg : CbsColors.backgroundColor),
        appBar: isDesktop
            ? null
            : AppBar(
                title: Text(
                  l10n.navCourses,
                  style: smallStyle18.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                centerTitle: false,
                actions: [
                  IconButton(
                    onPressed: fetchData,
                    icon: const Icon(Icons.refresh_rounded),
                    tooltip: l10n.refresh,
                  ),
                ],
              ),
        body: SafeArea(
          child: DesktopPageFrame(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? DesktopTheme.gutter : 20,
              vertical: 8,
            ),
            child: isDesktop
                ? _buildDesktopCoursesBody(context, l10n, filtered)
                : _buildMobileCoursesBody(
                    context,
                    l10n,
                    isDark,
                    dataController.courses,
                  ),
          ),
        ),
      );
    });
  }

  Widget _buildDesktopCoursesBody(
    BuildContext context,
    AppLocalizations l10n,
    List<CourseData> courses,
  ) {
    final t = DesktopTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        DesktopSectionHeader(
          l10n.navCourses,
          large: true,
          detail: '${courses.length}',
          trailing: IconButton(
            onPressed: fetchData,
            tooltip: l10n.refresh,
            icon: const Icon(Icons.refresh_rounded),
            color: t.accent,
          ),
        ),
        Expanded(
          child: courses.isEmpty
              ? Center(
                  child: Text(
                    l10n.noItemsFound,
                    style: t.body(15, color: t.muted),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.only(top: 4, bottom: 32),
                  itemCount: courses.length,
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 310,
                    mainAxisSpacing: 20,
                    crossAxisSpacing: 20,
                    mainAxisExtent: CourseTile.height,
                  ),
                  itemBuilder: (_, i) => CourseTile(
                    course: courses[i],
                    onTap: () => _openCourse(courses[i], l10n),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildMobileCoursesBody(
    BuildContext context,
    AppLocalizations l10n,
    bool isDark,
    List<CourseData> courses,
  ) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: isDark
                ? CbsColors.darkElevated
                : CbsColors.primaryBrown.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark
                  ? CbsColors.darkBorder.withValues(alpha: 0.9)
                  : CbsColors.primaryBrown.withValues(alpha: 0.18),
              width: 1,
            ),
          ),
          child: TabBar(
            tabAlignment: TabAlignment.fill,
            dividerHeight: 0,
            controller: _tabController,
            indicatorSize: TabBarIndicatorSize.tab,
            indicator: BoxDecoration(
              color: isDark ? CbsColors.brandGold : CbsColors.primaryBrown,
              borderRadius: BorderRadius.circular(8),
              boxShadow: isDark
                  ? []
                  : [
                      BoxShadow(
                        color:
                            CbsColors.primaryBrown.withValues(alpha: 0.2),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
            ),
            labelColor: isDark ? CbsColors.brownNight : CbsColors.white,
            unselectedLabelColor: isDark
                ? CbsColors.caramel
                : CbsColors.primaryBrown.withValues(alpha: 0.85),
            labelStyle: smallStyle18.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            unselectedLabelStyle: smallStyle18.copyWith(
              fontWeight: FontWeight.w500,
              fontSize: 12,
              color: isDark
                  ? CbsColors.caramel
                  : CbsColors.primaryBrown.withValues(alpha: 0.85),
            ),
            overlayColor: WidgetStateProperty.all(Colors.transparent),
            labelPadding: const EdgeInsets.symmetric(
              horizontal: 6,
              vertical: 6,
            ),
            padding: EdgeInsets.zero,
            tabs: [
              Tab(text: l10n.tabAll),
              Tab(text: l10n.tabInProgress),
              Tab(text: l10n.tabCompleted),
            ],
          ),
        ),
        gapH10,
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _coursesGrid(courses),
              _coursesGrid(courses),
              _coursesGrid(courses),
            ],
          ),
        ),
      ],
    );
  }

  Widget _coursesGrid(List<CourseData> courses) {
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));

    void open(CourseData course) => _openCourse(course, l10n);

    final columns = Adaptive.courseColumns(context);
    if (columns == 1) {
      return ListView(
        children: courses
            .map(
              (course) => CourseCard(
                courseData: course,
                onPressed: () => open(course),
              ),
            )
            .toList(),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.only(bottom: 8),
      itemCount: courses.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        mainAxisExtent: 243,
      ),
      itemBuilder: (_, i) => CourseCard(
        courseData: courses[i],
        onPressed: () => open(courses[i]),
      ),
    );
  }
}

