import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../community/community_data.dart';
import '../courses/courses_data.dart'; // fournit `sb`

const _authorSel = 'author:profiles(full_name,avatar_url,role)';
// Pour `ideas` : on précise la clé étrangère à suivre
// (évite l'ambiguïté avec la relation many-to-many via idea_votes)
const _ideaAuthorSel =
    'author:profiles!ideas_author_id_fkey(full_name,avatar_url,role)';

DateTime _dt(dynamic s) => DateTime.parse(s as String).toLocal();
String? blankToNull(String? s) =>
    (s == null || s.trim().isEmpty) ? null : s.trim();

// ---------- Libellés ----------
const Map<String, String> mentorKinds = {
  'career': 'Orientation de carrière',
  'pfe': 'Projet de fin d\'études (PFE)',
  'other': 'Autre',
};
const Map<String, String> mentorStatuses = {
  'pending': 'En attente',
  'in_review': 'À l\'étude',
  'matched': 'Mentor trouvé',
  'closed': 'Clôturée',
};
const Map<String, String> appStatuses = {
  'pending': 'En attente',
  'accepted': 'Acceptée',
  'rejected': 'Refusée',
};
const Map<String, String> ideaCategories = {
  'project': 'Projet',
  'training': 'Formation',
  'feature': 'Plateforme',
  'other': 'Autre',
};
const Map<String, String> ideaStatuses = {
  'submitted': 'Soumise',
  'under_review': 'À l\'étude',
  'in_progress': 'En cours de réalisation',
  'done': 'Réalisée',
  'declined': 'Non retenue',
};

// ---------- Mentorat ----------
class MentorRequest {
  final String id, userId, kind, title, description, status;
  final String? domain, adminNote;
  final DateTime createdAt;
  final Author author;

  MentorRequest.fromMap(Map<String, dynamic> m)
    : id = m['id'],
      userId = m['user_id'],
      kind = m['kind'],
      title = m['title'],
      description = m['description'],
      status = m['status'],
      domain = m['domain'],
      adminNote = m['admin_note'],
      createdAt = _dt(m['created_at']),
      author = Author.fromMap(m['author'] as Map<String, dynamic>?);
}

final myMentorRequestsProvider = FutureProvider<List<MentorRequest>>((
  ref,
) async {
  final uid = ref.watch(authUserIdProvider).value ?? myUserId;
  if (uid == null) return [];
  final rows = await sb
      .from('mentorship_requests')
      .select('*, $_authorSel')
      .eq('user_id', uid)
      .order('created_at', ascending: false);
  return rows.map<MentorRequest>((m) => MentorRequest.fromMap(m)).toList();
});

final adminMentorRequestsProvider =
    FutureProvider.autoDispose<List<MentorRequest>>((ref) async {
      final rows = await sb
          .from('mentorship_requests')
          .select('*, $_authorSel')
          .order('created_at', ascending: false);
      return rows.map<MentorRequest>((m) => MentorRequest.fromMap(m)).toList();
    });

Future<void> createMentorRequest(Map<String, String> v) =>
    sb.from('mentorship_requests').insert({
      'kind': v['kind'],
      'title': v['title'],
      'domain': blankToNull(v['domain']),
      'description': v['description'],
    });

Future<void> deleteMentorRequest(String id) =>
    sb.from('mentorship_requests').delete().eq('id', id);

Future<void> reviewMentorRequest(String id, String status, String? note) => sb
    .from('mentorship_requests')
    .update({'status': status, 'admin_note': note})
    .eq('id', id);

// ---------- Projets ----------
class Project {
  final String id, ownerId, title, description, status;
  final String? domain;
  final List<String> roles;
  final DateTime createdAt;
  final Author author;

  Project.fromMap(Map<String, dynamic> m)
    : id = m['id'],
      ownerId = m['owner_id'],
      title = m['title'],
      description = m['description'],
      status = m['status'],
      domain = m['domain'],
      roles = ((m['roles_needed'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      createdAt = _dt(m['created_at']),
      author = Author.fromMap(m['author'] as Map<String, dynamic>?);

  bool get isOpen => status == 'open';
}

class ProjectApp {
  final String id, projectId, userId, message, contact, status;
  final DateTime createdAt;
  final Author author;

  ProjectApp.fromMap(Map<String, dynamic> m)
    : id = m['id'],
      projectId = m['project_id'],
      userId = m['user_id'],
      message = m['message'],
      contact = m['contact'],
      status = m['status'],
      createdAt = _dt(m['created_at']),
      author = Author.fromMap(m['author'] as Map<String, dynamic>?);
}

final projectsProvider = FutureProvider<List<Project>>((ref) async {
  final rows = await sb
      .from('projects')
      .select('*, $_authorSel')
      .order('created_at', ascending: false);
  return rows.map<Project>((m) => Project.fromMap(m)).toList();
});

final projectProvider = FutureProvider.family<Project, String>((ref, id) async {
  final row = await sb
      .from('projects')
      .select('*, $_authorSel')
      .eq('id', id)
      .single();
  return Project.fromMap(row);
});

/// Le porteur et l'admin voient toutes les candidatures, les autres seulement la leur.
final projectAppsProvider = FutureProvider.family<List<ProjectApp>, String>((
  ref,
  projectId,
) async {
  final rows = await sb
      .from('project_applications')
      .select('*, $_authorSel')
      .eq('project_id', projectId)
      .order('created_at');
  return rows.map<ProjectApp>((m) => ProjectApp.fromMap(m)).toList();
});

Future<String> createProject({
  required String title,
  required String description,
  String? domain,
  required List<String> roles,
}) async {
  final row = await sb
      .from('projects')
      .insert({
        'title': title,
        'description': description,
        'domain': domain,
        'roles_needed': roles,
      })
      .select('id')
      .single();
  return row['id'] as String;
}

Future<void> setProjectStatus(String id, String status) =>
    sb.from('projects').update({'status': status}).eq('id', id);

Future<void> deleteProject(String id) =>
    sb.from('projects').delete().eq('id', id);

Future<void> applyToProject(String projectId, String message, String contact) =>
    sb.from('project_applications').insert({
      'project_id': projectId,
      'message': message,
      'contact': contact,
    });

Future<void> setApplicationStatus(String id, String status) =>
    sb.from('project_applications').update({'status': status}).eq('id', id);

Future<void> withdrawApplication(String id) =>
    sb.from('project_applications').delete().eq('id', id);

// ---------- Idées ----------
class Idea {
  final String id, authorId, title, description, category, status;
  final String? adminFeedback;
  final DateTime createdAt;
  final Author author;
  final int votes;

  Idea.fromMap(Map<String, dynamic> m)
    : id = m['id'],
      authorId = m['author_id'],
      title = m['title'],
      description = m['description'],
      category = m['category'],
      status = m['status'],
      adminFeedback = m['admin_feedback'],
      createdAt = _dt(m['created_at']),
      author = Author.fromMap(m['author'] as Map<String, dynamic>?),
      votes = _count(m['idea_votes']);

  static int _count(dynamic r) =>
      (r is List && r.isNotEmpty) ? (r.first['count'] as int? ?? 0) : 0;
}

final ideasProvider = FutureProvider<List<Idea>>((ref) async {
  final rows = await sb
      .from('ideas')
      .select('*, $_ideaAuthorSel, idea_votes(count)')
      .order('created_at', ascending: false);
  return rows.map<Idea>((m) => Idea.fromMap(m)).toList();
});

final myVotesProvider = FutureProvider<Set<String>>((ref) async {
  final uid = ref.watch(authUserIdProvider).value ?? myUserId;
  if (uid == null) return <String>{};
  final rows = await sb.from('idea_votes').select('idea_id').eq('user_id', uid);
  return rows.map<String>((m) => m['idea_id'] as String).toSet();
});

Future<void> createIdea(String title, String category, String description) => sb
    .from('ideas')
    .insert({'title': title, 'category': category, 'description': description});

Future<void> deleteIdea(String id) => sb.from('ideas').delete().eq('id', id);

Future<void> toggleVote(String ideaId, bool alreadyVoted) async {
  if (alreadyVoted) {
    await sb
        .from('idea_votes')
        .delete()
        .eq('idea_id', ideaId)
        .eq('user_id', myUserId!);
  } else {
    await sb.from('idea_votes').insert({'idea_id': ideaId});
  }
}

Future<void> reviewIdea(String id, String status, String? feedback) => sb
    .from('ideas')
    .update({'status': status, 'admin_feedback': feedback})
    .eq('id', id);
