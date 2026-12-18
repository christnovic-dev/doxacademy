import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

SupabaseClient get _sb => Supabase.instance.client;

class Webinar {
  final String id, title;
  final String? description, joinUrl, replayUrl;
  final DateTime startsAt;
  final int durationMinutes;

  Webinar.fromMap(Map<String, dynamic> m)
    : id = m['id'],
      title = m['title'],
      description = m['description'],
      joinUrl = m['join_url'],
      replayUrl = m['replay_url'],
      startsAt = DateTime.parse(m['starts_at']).toLocal(),
      durationMinutes = m['duration_minutes'] ?? 60;

  DateTime get endsAt => startsAt.add(Duration(minutes: durationMinutes));
  bool get isUpcoming => DateTime.now().isBefore(startsAt);
  bool get isLive {
    final n = DateTime.now();
    return !n.isBefore(startsAt) && n.isBefore(endsAt);
  }

  bool get isPast => !isUpcoming && !isLive;
}

class Announcement {
  final String id, title;
  final String? body, imageUrl;
  final DateTime createdAt;

  Announcement.fromMap(Map<String, dynamic> m)
    : id = m['id'],
      title = m['title'],
      body = m['body'],
      imageUrl = m['image_url'],
      createdAt = DateTime.parse(m['created_at']).toLocal();
}

final webinarsProvider = FutureProvider<List<Webinar>>((ref) async {
  final rows = await _sb.from('webinars').select().order('starts_at');
  return rows.map<Webinar>((m) => Webinar.fromMap(m)).toList();
});

final announcementsProvider = FutureProvider<List<Announcement>>((ref) async {
  final rows = await _sb
      .from('announcements')
      .select()
      .order('created_at', ascending: false);
  return rows.map<Announcement>((m) => Announcement.fromMap(m)).toList();
});
