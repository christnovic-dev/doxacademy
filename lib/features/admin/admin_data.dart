import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../courses/courses_data.dart'; // fournit `sb`

typedef Json = Map<String, dynamic>;

final adminStatsProvider = FutureProvider.autoDispose<Json>((ref) async {
  final r = await sb.rpc('admin_stats');
  return Map<String, dynamic>.from(r as Map);
});

final adminCoursesProvider = FutureProvider<List<Json>>((ref) async {
  final rows = await sb
      .from('courses')
      .select()
      .order('created_at', ascending: false);
  return List<Json>.from(rows);
});

final adminCourseProvider = FutureProvider.family<Json, String>((
  ref,
  id,
) async {
  final row = await sb.from('courses').select().eq('id', id).single();
  return Map<String, dynamic>.from(row);
});

final adminLessonsProvider = FutureProvider.family<List<Json>, String>((
  ref,
  courseId,
) async {
  final rows = await sb
      .from('lessons')
      .select()
      .eq('course_id', courseId)
      .order('position');
  return List<Json>.from(rows);
});

final adminRepliesProvider = FutureProvider.autoDispose<List<Json>>((
  ref,
) async {
  final rows = await sb
      .from('replies')
      .select(
        'id, body, created_at, post_id, author:profiles(full_name), post:posts(title)',
      )
      .order('created_at', ascending: false)
      .limit(50);
  return List<Json>.from(rows);
});
