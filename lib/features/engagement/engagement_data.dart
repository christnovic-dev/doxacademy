import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../community/community_data.dart';
import '../courses/courses_data.dart'; // fournit `sb`

DateTime _dt(dynamic s) => DateTime.parse(s as String).toLocal();

// ---------- Niveaux ----------
int levelStart(int level) => 40 * (level - 1) * (level - 1);

int levelFor(int points) {
  var l = 1;
  while (points >= levelStart(l + 1)) {
    l++;
  }
  return l;
}

const _levelTitles = [
  'Novice',
  'Apprenti',
  'Explorateur',
  'Confirmé',
  'Expert',
  'Maître',
  'Légende',
];

String levelTitle(int level) {
  final i = level - 1;
  return _levelTitles[i < _levelTitles.length ? i : _levelTitles.length - 1];
}

// ---------- Libellés ----------
const Map<String, String> pointReasons = {
  'lesson': 'Leçon terminée',
  'course': 'Formation terminée',
  'post': 'Question posée',
  'reply': 'Réponse donnée',
  'best_answer': 'Meilleure réponse',
  'idea': 'Idée proposée',
  'project': 'Projet publié',
  'project_joined': 'Projet rejoint',
  'daily': 'Connexion du jour',
  'streak_bonus': 'Bonus de série',
  'challenge': 'Défi relevé',
};

IconData badgeIcon(String key) => switch (key) {
  'school' => Icons.school_rounded,
  'book' => Icons.menu_book_rounded,
  'diploma' => Icons.workspace_premium_rounded,
  'help' => Icons.help_outline_rounded,
  'helper' => Icons.volunteer_activism_rounded,
  'verified' => Icons.verified_rounded,
  'idea' => Icons.lightbulb_rounded,
  'rocket' => Icons.rocket_launch_rounded,
  'team' => Icons.handshake_rounded,
  'fire' => Icons.local_fire_department_rounded,
  'flame' => Icons.whatshot_rounded,
  'trophy' => Icons.emoji_events_rounded,
  'medal' => Icons.military_tech_rounded,
  'star' => Icons.stars_rounded,
  'diamond' => Icons.diamond_rounded,
  _ => Icons.emoji_events_rounded,
};

// ---------- Modèles ----------
class Stats {
  final int total, month, streak, best;
  Stats.fromMap(Map<String, dynamic> m)
    : total = (m['total'] as num).toInt(),
      month = (m['month'] as num).toInt(),
      streak = (m['streak'] as num).toInt(),
      best = (m['best'] as num).toInt();
}

class BadgeDef {
  final String id, title, description, icon;
  BadgeDef.fromMap(Map<String, dynamic> m)
    : id = m['id'],
      title = m['title'],
      description = m['description'],
      icon = m['icon'];
}

class PointEvent {
  final int points;
  final String reason;
  final DateTime createdAt;
  PointEvent.fromMap(Map<String, dynamic> m)
    : points = (m['points'] as num).toInt(),
      reason = m['reason'],
      createdAt = _dt(m['created_at']);
}

class LeaderRow {
  final String userId, name;
  final String? avatarUrl;
  final int points, place;
  LeaderRow.fromMap(Map<String, dynamic> m)
    : userId = m['member_id'],
      name = ((m['member_name'] as String?)?.trim().isNotEmpty ?? false)
          ? (m['member_name'] as String).trim()
          : 'Membre',
      avatarUrl = m['member_avatar'],
      points = (m['total_points'] as num).toInt(),
      place = (m['place'] as num).toInt();
}

class Challenge {
  final String id, title;
  final String? description;
  final int points;
  final DateTime endsAt;
  final bool isActive;
  Challenge.fromMap(Map<String, dynamic> m)
    : id = m['id'],
      title = m['title'],
      description = m['description'],
      points = (m['points'] as num).toInt(),
      endsAt = _dt(m['ends_at']),
      isActive = m['is_active'] ?? true;

  bool get isOpen => isActive && endsAt.isAfter(DateTime.now());
}

// ---------- Providers ----------
/// Appelé une fois par session : met à jour la série et donne les points du jour.
final activityProvider = FutureProvider<void>((ref) async {
  ref.watch(authUserIdProvider);
  if (myUserId == null) return;
  try {
    await sb.rpc('touch_activity');
  } catch (_) {}
});

final myStatsProvider = FutureProvider.autoDispose<Stats>((ref) async {
  ref.watch(authUserIdProvider);
  await ref.watch(activityProvider.future);
  final r = await sb.rpc('my_stats');
  return Stats.fromMap(Map<String, dynamic>.from(r as Map));
});

final badgesProvider = FutureProvider<List<BadgeDef>>((ref) async {
  final rows = await sb.from('badges').select().order('position');
  return rows.map<BadgeDef>((m) => BadgeDef.fromMap(m)).toList();
});

final myBadgesProvider = FutureProvider.autoDispose<Map<String, DateTime>>((
  ref,
) async {
  final uid = ref.watch(authUserIdProvider).value ?? myUserId;
  if (uid == null) return {};
  await ref.watch(activityProvider.future);
  final rows = await sb
      .from('user_badges')
      .select('badge_id, earned_at')
      .eq('user_id', uid);
  return {for (final r in rows) r['badge_id'] as String: _dt(r['earned_at'])};
});

final myEventsProvider = FutureProvider.autoDispose<List<PointEvent>>((
  ref,
) async {
  final uid = ref.watch(authUserIdProvider).value ?? myUserId;
  if (uid == null) return [];
  await ref.watch(activityProvider.future);
  final rows = await sb
      .from('point_events')
      .select()
      .eq('user_id', uid)
      .order('created_at', ascending: false)
      .limit(15);
  return rows.map<PointEvent>((m) => PointEvent.fromMap(m)).toList();
});

final leaderboardProvider = FutureProvider.autoDispose
    .family<List<LeaderRow>, String>((ref, period) async {
      ref.watch(authUserIdProvider);
      final r = await sb.rpc('leaderboard', params: {'p_period': period});
      return (r as List)
          .map<LeaderRow>(
            (m) => LeaderRow.fromMap(Map<String, dynamic>.from(m)),
          )
          .toList();
    });

final challengesProvider = FutureProvider.autoDispose<List<Challenge>>((
  ref,
) async {
  final rows = await sb.from('challenges').select().order('ends_at');
  return rows.map<Challenge>((m) => Challenge.fromMap(m)).toList();
});

/// {challengeId: statut} de mes soumissions
final mySubmissionsProvider = FutureProvider.autoDispose<Map<String, String>>((
  ref,
) async {
  final uid = ref.watch(authUserIdProvider).value ?? myUserId;
  if (uid == null) return {};
  final rows = await sb
      .from('challenge_submissions')
      .select('challenge_id, status')
      .eq('user_id', uid);
  return {
    for (final r in rows) r['challenge_id'] as String: r['status'] as String,
  };
});

// ---------- Actions ----------
Future<void> submitChallenge(String challengeId, String answer) => sb
    .from('challenge_submissions')
    .insert({'challenge_id': challengeId, 'answer': answer});

// ---------- Admin ----------
final adminSubmissionsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
      final rows = await sb
          .from('challenge_submissions')
          .select(
            'id, answer, status, created_at, user:profiles(full_name), challenge:challenges(title, points)',
          )
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(rows);
    });

Future<void> saveChallenge(String? id, Map<String, dynamic> data) => id == null
    ? sb.from('challenges').insert(data)
    : sb.from('challenges').update(data).eq('id', id);

Future<void> deleteChallenge(String id) =>
    sb.from('challenges').delete().eq('id', id);

Future<void> reviewChallenge(String submissionId, bool approve) => sb.rpc(
  'review_challenge',
  params: {'p_id': submissionId, 'p_approve': approve},
);
