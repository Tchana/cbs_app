import 'package:center_for_biblical_studies/data/authentication/register_data.dart';
import 'package:center_for_biblical_studies/data/controllers/data_controller.dart';
import 'package:center_for_biblical_studies/data/courses/course_data.dart';
import 'package:center_for_biblical_studies/data/library/library_data.dart';
import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_shell_controller.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_ui.dart';
import 'package:center_for_biblical_studies/services/recent_access_service.dart';
import 'package:center_for_biblical_studies/shared/cached_remote_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Section indexes of the main page, for the "see all" links.
const _libraryTab = 1;
const _coursesTab = 2;

class DesktopHomeView extends StatelessWidget {
  const DesktopHomeView({
    super.key,
    required this.greeting,
    required this.today,
    required this.unreadAnnouncements,
    required this.latestAnnouncement,
    required this.announcements,
    required this.verseText,
    required this.verseRef,
    required this.verseLoading,
    required this.recentAccess,
    required this.onRefresh,
    required this.onSearch,
    required this.onOpenAnnouncements,
    required this.onOpenCourse,
    required this.onOpenBook,
    required this.onOpenTeacher,
    required this.onSeeAllTeachers,
    required this.onContactTeacher,
  });

  final String greeting;
  final String today;
  final int unreadAnnouncements;
  final Map<String, dynamic>? latestAnnouncement;
  final List<Map<String, dynamic>> announcements;
  final String? verseText;
  final String? verseRef;
  final bool verseLoading;
  final List<RecentAccessItem> recentAccess;
  final Future<void> Function() onRefresh;
  final VoidCallback onSearch;
  final VoidCallback onOpenAnnouncements;
  final void Function(CourseData course) onOpenCourse;
  final void Function(LibraryData book) onOpenBook;
  final void Function(RegisterData teacher) onOpenTeacher;
  final VoidCallback onSeeAllTeachers;
  final void Function(RegisterData teacher) onContactTeacher;

  @override
  Widget build(BuildContext context) {
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    final t = DesktopTheme.of(context);

    return ColoredBox(
      color: t.canvas,
      child: Obx(() {
        final dc = Get.find<DataController>();
        final courses = dc.courses.toList(growable: false);
        final teachers = dc.teachers.toList(growable: false);
        final books = _recentBooks(dc.books.toList(growable: false));
        final current = _currentCourse(courses);

        return RefreshIndicator(
          color: t.accent,
          onRefresh: onRefresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Center(
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: DesktopTheme.maxWidth),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    DesktopTheme.gutter,
                    28,
                    DesktopTheme.gutter,
                    48,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 940;
                      final verse = _VerseCard(
                        label: l10n.verseOfTheDay,
                        text: verseText,
                        reference: verseRef,
                        loading: verseLoading,
                      );
                      final next = current == null
                          ? null
                          : _ContinueCard(
                              course: current,
                              l10n: l10n,
                              onOpen: () => onOpenCourse(current),
                            );
                      final shelf = _BookShelf(
                        l10n: l10n,
                        books: books,
                        onOpen: onOpenBook,
                      );
                      final side = Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Teachers(
                            l10n: l10n,
                            teachers: teachers,
                            onOpen: onOpenTeacher,
                            onSeeAll: onSeeAllTeachers,
                          ),
                          const SizedBox(height: 32),
                          _Announcements(
                            l10n: l10n,
                            announcements: announcements,
                            onViewAll: onOpenAnnouncements,
                          ),
                        ],
                      );

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(today, style: t.body(14, color: t.muted)),
                          const SizedBox(height: 2),
                          Text(greeting, style: t.serif(34)),
                          const SizedBox(height: 22),
                          if (next == null)
                            SizedBox(height: 236, child: verse)
                          else if (wide)
                            SizedBox(
                              height: 236,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(flex: 6, child: verse),
                                  const SizedBox(width: 20),
                                  Expanded(flex: 5, child: next),
                                ],
                              ),
                            )
                          else ...[
                            SizedBox(height: 236, child: next),
                            const SizedBox(height: 16),
                            SizedBox(height: 210, child: verse),
                          ],
                          const SizedBox(height: 40),
                          DesktopSectionHeader(
                            l10n.navCourses,
                            actionLabel: l10n.seeAll,
                            onAction: () => ensureDesktopShellController()
                                .requestedTab
                                .value = _coursesTab,
                          ),
                          _CourseRow(
                            l10n: l10n,
                            courses: courses,
                            onOpen: onOpenCourse,
                          ),
                          const SizedBox(height: 40),
                          if (wide)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 8, child: shelf),
                                const SizedBox(width: 32),
                                Expanded(flex: 4, child: side),
                              ],
                            )
                          else ...[
                            shelf,
                            const SizedBox(height: 32),
                            side,
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  /// The course the student opened last, or the first one.
  CourseData? _currentCourse(List<CourseData> all) {
    final courses = all.where((c) => c.locked != true).toList();
    for (final entry in recentAccess) {
      if (entry.kind != RecentAccessKind.course) continue;
      for (final course in courses) {
        if (course.id == entry.id) return course;
      }
    }
    return courses.isEmpty ? null : courses.first;
  }

  /// Books opened recently first, then the rest.
  List<LibraryData> _recentBooks(List<LibraryData> all) {
    final byId = {
      for (final b in all)
        if ((b.id ?? '').trim().isNotEmpty) b.id!.trim(): b,
    };
    final picked = <LibraryData>[];
    for (final entry in recentAccess) {
      if (entry.kind != RecentAccessKind.book) continue;
      final book = byId[entry.id];
      if (book != null) picked.add(book);
    }
    for (final book in all) {
      if (!picked.any((b) => b.id == book.id)) picked.add(book);
    }
    return picked.take(6).toList();
  }
}

class _VerseCard extends StatelessWidget {
  const _VerseCard({
    required this.label,
    required this.text,
    required this.reference,
    required this.loading,
  });

  final String label;
  final String? text;
  final String? reference;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final t = DesktopTheme.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4A2C0A), Color(0xFF241405)],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(28, 22, 28, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: t
                .body(12, color: DesktopTheme.gold, weight: FontWeight.w700)
                .copyWith(letterSpacing: 1.2),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: loading
                ? const Center(
                    child:
                        CircularProgressIndicator(color: DesktopTheme.gold),
                  )
                : Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      text ?? '',
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: t
                          .serif(18, color: Colors.white, weight: FontWeight.w400)
                          .copyWith(fontStyle: FontStyle.italic, height: 1.5),
                    ),
                  ),
          ),
          if ((reference ?? '').isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              reference!,
              style: t.body(14,
                  color: DesktopTheme.gold, weight: FontWeight.w700),
            ),
          ],
        ],
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({
    required this.course,
    required this.l10n,
    required this.onOpen,
  });

  final CourseData course;
  final AppLocalizations l10n;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = DesktopTheme.of(context);
    final teacher =
        '${course.teacher?.firstName ?? ''} ${course.teacher?.lastName ?? ''}'
            .trim();
    final lessons = course.lessons?.length ?? 0;

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: t.card(radius: 20),
        clipBehavior: Clip.antiAlias,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 156,
              child: CourseCover(course: course, showTitle: false),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.continueLearning.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t
                          .body(12, color: t.accent, weight: FontWeight.w700)
                          .copyWith(letterSpacing: 1.2),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      course.title ?? l10n.courseDefault,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.serif(22),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      [
                        if (teacher.isNotEmpty) teacher,
                        '$lessons ${l10n.lessonsLabel}',
                      ].join('  ·  '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.body(13, color: t.muted),
                    ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: onOpen,
                      icon: const Icon(Icons.play_arrow_rounded, size: 20),
                      label: Text(l10n.openCourse),
                      style: FilledButton.styleFrom(
                        backgroundColor: t.accent,
                        foregroundColor: t.onAccent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CourseRow extends StatelessWidget {
  const _CourseRow({
    required this.l10n,
    required this.courses,
    required this.onOpen,
  });

  final AppLocalizations l10n;
  final List<CourseData> courses;
  final void Function(CourseData) onOpen;

  @override
  Widget build(BuildContext context) {
    final t = DesktopTheme.of(context);
    if (courses.isEmpty) {
      return Text(l10n.noItemsFound, style: t.body(14, color: t.muted));
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = (constraints.maxWidth / 250).floor().clamp(2, 4);
        return Row(
          children: [
            for (var i = 0; i < columns; i++) ...[
              if (i > 0) const SizedBox(width: 18),
              Expanded(
                child: i < courses.length
                    ? CourseTile(
                        course: courses[i],
                        onTap: () => onOpen(courses[i]),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _BookShelf extends StatelessWidget {
  const _BookShelf({
    required this.l10n,
    required this.books,
    required this.onOpen,
  });

  final AppLocalizations l10n;
  final List<LibraryData> books;
  final void Function(LibraryData) onOpen;

  @override
  Widget build(BuildContext context) {
    final t = DesktopTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DesktopSectionHeader(
          l10n.library,
          actionLabel: l10n.seeAll,
          onAction: () =>
              ensureDesktopShellController().requestedTab.value = _libraryTab,
        ),
        if (books.isEmpty)
          Text(l10n.noItemsFound, style: t.body(14, color: t.muted))
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = (constraints.maxWidth / 150).floor().clamp(3, 6);
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < columns; i++) ...[
                    if (i > 0) const SizedBox(width: 18),
                    Expanded(
                      child: i < books.length
                          ? BookTile(
                              book: books[i],
                              onTap: () => onOpen(books[i]),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              );
            },
          ),
      ],
    );
  }
}

class _Teachers extends StatelessWidget {
  const _Teachers({
    required this.l10n,
    required this.teachers,
    required this.onOpen,
    required this.onSeeAll,
  });

  final AppLocalizations l10n;
  final List<RegisterData> teachers;
  final void Function(RegisterData) onOpen;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final t = DesktopTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DesktopSectionHeader(
          l10n.teachersSection,
          actionLabel: l10n.seeAll,
          onAction: onSeeAll,
        ),
        if (teachers.isEmpty)
          Text(l10n.noItemsFound, style: t.body(14, color: t.muted))
        else
          Material(
            color: t.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: t.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final teacher in teachers.take(4))
                  _TeacherRow(teacher: teacher, onTap: () => onOpen(teacher)),
              ],
            ),
          ),
      ],
    );
  }
}

class _TeacherRow extends StatelessWidget {
  const _TeacherRow({required this.teacher, required this.onTap});

  final RegisterData teacher;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = DesktopTheme.of(context);
    final photo = (teacher.pImage ?? '').trim();
    final name =
        '${teacher.firstName ?? ''} ${teacher.lastName ?? ''}'.trim();

    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        radius: 21,
        backgroundColor: t.line,
        backgroundImage:
            photo.isNotEmpty ? cachedRemoteImageProvider(photo) : null,
        child: photo.isNotEmpty || name.isEmpty
            ? null
            : Text(name[0].toUpperCase(), style: t.body(15)),
      ),
      title: Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: t.body(14, weight: FontWeight.w600),
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: t.muted),
    );
  }
}

class _Announcements extends StatelessWidget {
  const _Announcements({
    required this.l10n,
    required this.announcements,
    required this.onViewAll,
  });

  final AppLocalizations l10n;
  final List<Map<String, dynamic>> announcements;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final t = DesktopTheme.of(context);
    final items = announcements.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DesktopSectionHeader(
          l10n.notificationsTitle,
          actionLabel: items.isEmpty ? null : l10n.viewAll,
          onAction: items.isEmpty ? null : onViewAll,
        ),
        if (items.isEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: t.card(),
            child: Text(
              l10n.noAnnouncementsYet,
              style: t.body(14, color: t.muted),
            ),
          )
        else
          Material(
            color: t.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: t.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final item in items)
                  ListTile(
                    onTap: onViewAll,
                    leading: Icon(Icons.campaign_outlined, color: t.accent),
                    title: Text(
                      (item['title'] ?? l10n.announcementFallback).toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.body(14, weight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      (item['body'] ?? '').toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.body(12, color: t.muted),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
