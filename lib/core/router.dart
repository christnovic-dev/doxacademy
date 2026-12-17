import 'dart:async';

import 'package:doxacademy/core/app_shell.dart';
import 'package:doxacademy/features/announcements/announcements_page.dart';
import 'package:doxacademy/features/community/community_page.dart';
import 'package:doxacademy/features/community/post_detail_page.dart';
import 'package:doxacademy/features/courses/course_detail_page.dart';
import 'package:doxacademy/features/courses/courses_page.dart';
import 'package:doxacademy/features/courses/lesson_page.dart';
import 'package:doxacademy/features/webinars/webinars_page.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/auth/login_page.dart';
import '../features/home/home_page.dart';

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
        GoRoute(path: '/', builder: (_, __) => const HomePage()),
        GoRoute(path: '/courses', builder: (_, __) => const CoursesPage()),
        GoRoute(
          path: '/courses/:id',
          builder: (_, s) =>
              CourseDetailPage(courseId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/courses/:id/lessons/:lessonId',
          builder: (_, s) => LessonPage(
            courseId: s.pathParameters['id']!,
            lessonId: s.pathParameters['lessonId']!,
          ),
        ),
        GoRoute(path: '/webinars', builder: (_, __) => const WebinarsPage()),
        GoRoute(
          path: '/announcements',
          builder: (_, __) => const AnnouncementsPage(),
        ),
        GoRoute(path: '/community', builder: (_, __) => const CommunityPage()),
        GoRoute(
          path: '/community/:id',
          builder: (_, s) => PostDetailPage(postId: s.pathParameters['id']!),
        ),
      ],
    ),
  ],
);
