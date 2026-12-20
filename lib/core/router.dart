import 'dart:async';

import 'package:doxacademy/features/colab/colab_page.dart';
import 'package:doxacademy/features/colab/project_detail_page.dart';
import 'package:doxacademy/features/membership/membership_page.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/admin/admin_courses.dart';
import '../features/admin/admin_page.dart';
import '../features/announcements/announcements_page.dart';
import '../features/auth/login_page.dart';
import '../features/community/community_page.dart';
import '../features/community/post_detail_page.dart';
import '../features/courses/course_detail_page.dart';
import '../features/courses/courses_page.dart';
import '../features/courses/lesson_page.dart';
import '../features/home/home_page.dart';
import '../features/webinars/webinars_page.dart';
import 'animations.dart';
import 'app_shell.dart';

class _AuthRefresh extends ChangeNotifier {
  late final StreamSubscription _sub;
  _AuthRefresh() {
    _sub = Supabase.instance.client.auth.onAuthStateChange.listen(
      (_) => notifyListeners(),
    );
  }
  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

final appRouter = GoRouter(
  initialLocation: '/',
  refreshListenable: _AuthRefresh(),
  redirect: (context, state) {
    final loggedIn = Supabase.instance.client.auth.currentSession != null;
    final goingToLogin = state.matchedLocation == '/login';
    if (!loggedIn && !goingToLogin) return '/login';
    if (loggedIn && goingToLogin) return '/';
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
    ShellRoute(
      builder: (_, __, child) => AppShell(child: child),
      routes: [
        GoRoute(
          path: '/',
          pageBuilder: (_, s) => fadePage(s, const HomePage()),
        ),
        GoRoute(
          path: '/courses',
          pageBuilder: (_, s) => fadePage(s, const CoursesPage()),
        ),
        GoRoute(
          path: '/courses/:id',
          pageBuilder: (_, s) =>
              fadePage(s, CourseDetailPage(courseId: s.pathParameters['id']!)),
        ),
        GoRoute(
          path: '/courses/:id/lessons/:lessonId',
          pageBuilder: (_, s) => fadePage(
            s,
            LessonPage(
              courseId: s.pathParameters['id']!,
              lessonId: s.pathParameters['lessonId']!,
            ),
          ),
        ),
        GoRoute(
          path: '/webinars',
          pageBuilder: (_, s) => fadePage(s, const WebinarsPage()),
        ),
        GoRoute(
          path: '/announcements',
          pageBuilder: (_, s) => fadePage(s, const AnnouncementsPage()),
        ),
        GoRoute(
          path: '/community',
          pageBuilder: (_, s) => fadePage(s, const CommunityPage()),
        ),
        GoRoute(
          path: '/community/:id',
          pageBuilder: (_, s) =>
              fadePage(s, PostDetailPage(postId: s.pathParameters['id']!)),
        ),
        GoRoute(
          path: '/admin',
          pageBuilder: (_, s) => fadePage(s, const AdminPage()),
        ),
        GoRoute(
          path: '/admin/courses/:id',
          pageBuilder: (_, s) =>
              fadePage(s, AdminCoursePage(courseId: s.pathParameters['id']!)),
        ),
        GoRoute(
          path: '/collab',
          pageBuilder: (_, s) => fadePage(
            s,
            CollabPage(
              initialTab: int.tryParse(s.uri.queryParameters['tab'] ?? '') ?? 0,
            ),
          ),
        ),
        GoRoute(
          path: '/collab/projects/:id',
          pageBuilder: (_, s) => fadePage(
            s,
            ProjectDetailPage(projectId: s.pathParameters['id']!),
          ),
        ),
        GoRoute(
          path: '/membership',
          pageBuilder: (_, s) => fadePage(s, const MembershipPage()),
        ),
      ],
    ),
  ],
);
