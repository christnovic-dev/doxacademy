import 'dart:async';

import 'package:doxacademy/features/career/career_page.dart';
import 'package:doxacademy/features/career/publics_pages.dart';
import 'package:doxacademy/features/colab/colab_page.dart';
import 'package:doxacademy/features/colab/project_detail_page.dart';
import 'package:doxacademy/features/discover/article_page.dart';
import 'package:doxacademy/features/discover/discover_page.dart';
import 'package:doxacademy/features/engagement/engagement_page.dart';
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
    final loc = state.matchedLocation;
    if (loc.startsWith('/verify/') || loc.startsWith('/u/')) return null;
    final loggedIn = Supabase.instance.client.auth.currentSession != null;
    final goingToLogin = loc == '/login';
    if (!loggedIn && !goingToLogin) return '/login';
    if (loggedIn && goingToLogin) return '/';
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
    GoRoute(
      path: '/verify/:code',
      builder: (_, s) => VerifyCertificatePage(code: s.pathParameters['code']!),
    ),
    GoRoute(
      path: '/u/:id',
      builder: (_, s) => PublicProfilePage(userId: s.pathParameters['id']!),
    ),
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
        GoRoute(
          path: '/progress',
          pageBuilder: (_, s) => fadePage(s, const EngagementPage()),
        ),
        GoRoute(
          path: '/career',
          pageBuilder: (_, s) => fadePage(
            s,
            CareerPage(
              initialTab: int.tryParse(s.uri.queryParameters['tab'] ?? '') ?? 0,
            ),
          ),
        ),
        GoRoute(
          path: '/discover',
          pageBuilder: (_, s) => fadePage(s, const DiscoverPage()),
        ),
        GoRoute(
          path: '/discover/:id',
          pageBuilder: (_, s) =>
              fadePage(s, ArticlePage(articleId: s.pathParameters['id']!)),
        ),
      ],
    ),
  ],
);
