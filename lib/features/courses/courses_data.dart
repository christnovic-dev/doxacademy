import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

SupabaseClient get sb => Supabase.instance.client;

class Course {
  final String id, title;
  final String? description, coverUrl, scheduleText;
  final int priceCents;
  final String currency;
  final bool isLive;
  Course.fromMap(Map<String, dynamic> m)
    : id = m['id'],
      title = m['title'],
      description = m['description'],
      coverUrl = m['cover_url'],
      scheduleText = m['schedule_text'],
      isLive = m['is_live'] ?? false,
      priceCents = m['price_cents'] ?? 0,
      currency = m['currency'] ?? 'USD';

  bool get isFree => priceCents == 0;
  String get priceLabel {
    if (isFree) return 'Gratuit';
    final v = priceCents / 100;
    final s = v == v.roundToDouble()
        ? v.toStringAsFixed(0)
        : v.toStringAsFixed(2);
    return '$s $currency';
  }
}

class OutlineLesson {
  final String id, title;
  final int position;
  final bool isFreePreview;
  OutlineLesson.fromMap(Map<String, dynamic> m)
    : id = m['id'],
      title = m['title'],
      position = m['position'],
      isFreePreview = m['is_free_preview'] ?? false;
}

class Lesson {
  final String id, courseId, title;
  final String? videoUrl, content;
  Lesson.fromMap(Map<String, dynamic> m)
    : id = m['id'],
      courseId = m['course_id'],
      title = m['title'],
      videoUrl = m['video_url'],
      content = m['content'];
}

final coursesProvider = FutureProvider<List<Course>>((ref) async {
  final rows = await sb
      .from('courses')
      .select()
      .eq('is_published', true)
      .order('created_at');
  return rows.map<Course>((m) => Course.fromMap(m)).toList();
});

final courseProvider = FutureProvider.family<Course, String>((ref, id) async {
  final row = await sb.from('courses').select().eq('id', id).single();
  return Course.fromMap(row);
});

final outlineProvider = FutureProvider.family<List<OutlineLesson>, String>((
  ref,
  courseId,
) async {
  final rows = await sb.rpc(
    'course_outline',
    params: {'p_course_id': courseId},
  );
  return (rows as List)
      .map<OutlineLesson>((m) => OutlineLesson.fromMap(m))
      .toList();
});

final enrolledIdsProvider = FutureProvider<Set<String>>((ref) async {
  final uid = sb.auth.currentUser!.id;
  final rows = await sb
      .from('enrollments')
      .select('course_id')
      .eq('user_id', uid);
  return rows.map<String>((m) => m['course_id'] as String).toSet();
});

final completedProvider = FutureProvider<Set<String>>((ref) async {
  final uid = sb.auth.currentUser!.id;
  final rows = await sb
      .from('lesson_progress')
      .select('lesson_id')
      .eq('user_id', uid);
  return rows.map<String>((m) => m['lesson_id'] as String).toSet();
});

final lessonProvider = FutureProvider.family<Lesson, String>((ref, id) async {
  final row = await sb.from('lessons').select().eq('id', id).single();
  return Lesson.fromMap(row);
});

/// Lien Google Meet : renvoie null si pas inscrit (la base refuse la lecture).
final meetUrlProvider = FutureProvider.family<String?, String>((
  ref,
  courseId,
) async {
  final row = await sb
      .from('course_private')
      .select('meet_url')
      .eq('course_id', courseId)
      .maybeSingle();
  return row?['meet_url'] as String?;
});

/// Statut de mes demandes d'inscription : {courseId: pending|approved|rejected}
final myRequestsProvider = FutureProvider<Map<String, String>>((ref) async {
  final uid = sb.auth.currentUser!.id;
  final rows = await sb
      .from('enrollment_requests')
      .select('course_id, status')
      .eq('user_id', uid);
  return {
    for (final r in rows) r['course_id'] as String: r['status'] as String,
  };
});

final whatsappNumberProvider = FutureProvider<String?>((ref) async {
  final row = await sb
      .from('app_settings')
      .select('value')
      .eq('key', 'whatsapp_number')
      .maybeSingle();
  return row?['value'] as String?;
});
