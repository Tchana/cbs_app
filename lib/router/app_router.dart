import 'dart:async';

import 'package:center_for_biblical_studies/features/announcements/announcements_page.dart';
import 'package:center_for_biblical_studies/features/assignments/assignment_page.dart';
import 'package:center_for_biblical_studies/features/assignments/course_assignments_page.dart';
import 'package:center_for_biblical_studies/features/authentication/change_password_page.dart';
import 'package:center_for_biblical_studies/features/authentication/forgot_password_page.dart';
import 'package:center_for_biblical_studies/features/authentication/login_page.dart';
import 'package:center_for_biblical_studies/features/courses/courses_page.dart';
import 'package:center_for_biblical_studies/features/dashboard/dashboard_page.dart';
import 'package:center_for_biblical_studies/features/forum/forum_pages.dart';
import 'package:center_for_biblical_studies/features/library/Library_page.dart';
import 'package:center_for_biblical_studies/features/reader/document_reader_screen.dart';
import 'package:center_for_biblical_studies/features/settings/settings.dart';
import 'package:center_for_biblical_studies/features/splash_screens/splash_screens.dart';
import 'package:center_for_biblical_studies/page/main_page.dart';
import 'package:center_for_biblical_studies/responsiveness/breakpoints.dart';
import 'package:center_for_biblical_studies/router/route_pages.dart';
import 'package:center_for_biblical_studies/router/routes.dart';
import 'package:center_for_biblical_studies/services/auth_service.dart';
import 'package:center_for_biblical_studies/services/password_reset_service.dart';
import 'package:center_for_biblical_studies/services/settings_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';

/// The running app's router, for code with no screen of its own. Null when a
/// test shows a single page.
GoRouter? appRouter;

/// Where a visitor is sent instead of [uri], or null to let them through.
String? redirectFor(
  Uri uri, {
  required bool signedIn,
  required bool mustChangePassword,
}) {
  final path = uri.path;
  // Resetting a password signs the person in half-way through.
  if (path == Routes.forgotPassword) return null;

  if (!signedIn) {
    if (path == Routes.splash ||
        path == Routes.welcome ||
        path == Routes.login) {
      return null;
    }
    if (path == Routes.home) return Routes.login;
    return Uri(
      path: Routes.login,
      queryParameters: {'next': uri.toString()},
    ).toString();
  }
  if (mustChangePassword) {
    return path == Routes.changePassword ? null : Routes.changePassword;
  }
  if (path == Routes.changePassword) return Routes.home;
  if (path == Routes.login || path == Routes.welcome) {
    return Routes.afterSignIn(uri.queryParameters['next']);
  }
  return null;
}

GoRouter createAppRouter({String? initialLocation}) {
  // Pages opened on top of another (a file, a teacher) get an address too.
  GoRouter.optionURLReflectsImperativeAPIs = true;

  final router = GoRouter(
    navigatorKey: Get.key,
    initialLocation: initialLocation,
    redirect: _redirect,
    errorBuilder: (_, __) => const NotFoundPage(),
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (context, _) => Adaptive.isDesktop(context)
            ? const LoginPage()
            : const SplashScreen(),
      ),
      GoRoute(
        path: Routes.welcome,
        builder: (_, __) => const OnboardingScreen(),
      ),
      GoRoute(
        path: Routes.login,
        builder: (_, state) =>
            LoginPage(next: state.uri.queryParameters['next']),
        routes: [
          GoRoute(
            path: 'forgot-password',
            builder: (_, state) => ForgotPasswordPage(
              initialEmail: state.extra as String? ?? '',
            ),
          ),
        ],
      ),
      GoRoute(
        path: Routes.changePassword,
        builder: (context, _) =>
            ChangePasswordPage(onDone: () => context.go(Routes.home)),
      ),
      ShellRoute(
        builder: (_, state, child) =>
            MainPage(path: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: Routes.home,
            pageBuilder: (_, state) => _tab(state, DashboardPage()),
            routes: [
              _full('announcements', (_) => AnnouncementsPage()),
              _full(
                'teachers',
                (_) => const AllTeachersPage(),
                routes: [
                  _full(
                    ':teacherId',
                    (state) => TeacherRoute(
                      teacherId: state.pathParameters['teacherId']!,
                    ),
                  ),
                ],
              ),
              _full(
                'books/:bookId',
                (state) => BookRoute(bookId: state.pathParameters['bookId']!),
              ),
              _full('file/:kind/:bucket/:path(.*)', (state) {
                final url = Routes.storedUrl(state.uri);
                if (url == null) return const NotFoundPage();
                return DocumentReaderScreen(
                  key: ValueKey(url),
                  url: url,
                  title: state.uri.queryParameters['title'],
                  bookId: state.uri.queryParameters['book'],
                );
              }),
              _full('video/:kind/:bucket/:path(.*)', (state) {
                final url = Routes.storedUrl(state.uri);
                if (url == null) return const NotFoundPage();
                return VideoRoute(
                  url: url,
                  title: state.uri.queryParameters['title'],
                );
              }),
              _full('video', (state) {
                final link = state.uri.queryParameters['link'] ?? '';
                if (!Routes.isVideoSite(link)) return const NotFoundPage();
                return VideoRoute(
                  url: link,
                  title: state.uri.queryParameters['title'],
                );
              }),
            ],
          ),
          GoRoute(
            path: Routes.library,
            pageBuilder: (_, state) => _tab(state, LibraryPage()),
          ),
          GoRoute(
            path: Routes.courses,
            pageBuilder: (_, state) => _tab(state, const CoursesPage()),
            routes: [
              GoRoute(
                path: ':courseId',
                pageBuilder: (context, state) => _inTab(
                  context,
                  state,
                  CourseRoute(courseId: state.pathParameters['courseId']!),
                ),
                routes: [
                  GoRoute(
                    path: 'assignments',
                    pageBuilder: (context, state) {
                      final courseId = state.pathParameters['courseId']!;
                      final desktop = Adaptive.isDesktop(context);
                      final list = CourseAssignmentsPage(
                        key: ValueKey(courseId),
                        courseId: courseId,
                        embedded: desktop,
                      );
                      return _inTab(
                        context,
                        state,
                        desktop ? DesktopDetail(child: list) : list,
                      );
                    },
                    routes: [
                      GoRoute(
                        path: ':assignmentId',
                        pageBuilder: (context, state) {
                          final id = state.pathParameters['assignmentId']!;
                          final desktop = Adaptive.isDesktop(context);
                          final page = AssignmentPage(
                            key: ValueKey(id),
                            assignmentId: id,
                            embedded: desktop,
                          );
                          return _inTab(
                            context,
                            state,
                            desktop ? DesktopDetail(child: page) : page,
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: Routes.forum,
            pageBuilder: (context, state) {
              // On desktop an open room replaces this page: keep one forum.
              final covered = Adaptive.isDesktop(context) &&
                  state.uri.path.startsWith('${Routes.forum}/');
              return _tab(
                state,
                covered ? const SizedBox.shrink() : ForumPage(),
              );
            },
            routes: [
              GoRoute(
                path: ':roomId',
                pageBuilder: (context, state) {
                  final id = state.pathParameters['roomId']!;
                  return Adaptive.isDesktop(context)
                      ? _tab(state, ForumPage(roomId: id))
                      : _inTab(context, state, ChatRoute(roomId: id));
                },
              ),
            ],
          ),
          GoRoute(
            path: Routes.settings,
            pageBuilder: (_, state) => _tab(state, const Settings()),
          ),
        ],
      ),
    ],
  );
  router.routerDelegate.addListener(() => _tidyHome(router));
  return appRouter = router;
}

/// Closing a file that was opened from its address would otherwise leave its
/// title behind on the home page's address.
void _tidyHome(GoRouter router) {
  final uri = router.routerDelegate.currentConfiguration.uri;
  if (uri.path == Routes.home && uri.hasQuery) {
    scheduleMicrotask(() => router.replace<void>(Routes.home));
  }
}

Future<String?> _redirect(BuildContext context, GoRouterState state) async {
  final target = redirectFor(
    state.uri,
    signedIn: AuthService.currentSession != null,
    mustChangePassword: PasswordResetService().mustChangePassword,
  );
  // A first visit on a phone's browser starts with the welcome screens.
  if (kIsWeb && target == Routes.login && state.uri.path == Routes.home) {
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    final narrow =
        view.physicalSize.width / view.devicePixelRatio < Breakpoints.compact;
    if (narrow && !await SettingsService.hasSeenOnboarding()) {
      return Routes.welcome;
    }
  }
  return target;
}

/// A page on top of everything, menu included.
GoRoute _full(
  String path,
  Widget Function(GoRouterState state) page, {
  List<RouteBase> routes = const [],
}) =>
    GoRoute(
      path: path,
      parentNavigatorKey: Get.key,
      builder: (_, state) => page(state),
      routes: routes,
    );

/// A tab itself: no animation when switching.
Page<void> _tab(GoRouterState state, Widget child) =>
    NoTransitionPage<void>(key: state.pageKey, child: child);

/// A page inside a tab: it slides in on a phone only.
Page<void> _inTab(BuildContext context, GoRouterState state, Widget child) =>
    Adaptive.isDesktop(context)
        ? _tab(state, child)
        : MaterialPage<void>(key: state.pageKey, child: child);
