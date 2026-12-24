import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/links.dart';
import '../community/community_data.dart';
import '../courses/courses_data.dart'; // fournit `sb`

DateTime _dt(dynamic s) => DateTime.parse(s as String).toLocal();
String? _nn(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();

String? _url(String? s) {
  final t = _nn(s);
  if (t == null) return null;
  return RegExp(r'^https?://', caseSensitive: false).hasMatch(t)
      ? t
      : 'https://$t';
}

// ---------- Libellés ----------
const Map<String, String> jobKinds = {
  'job': 'Emploi',
  'internship': 'Stage',
  'pfe': 'Stage de PFE',
  'freelance': 'Freelance',
};
const Map<String, String> jobAppStatuses = {
  'pending': 'En attente',
  'shortlisted': 'Présélectionné',
  'rejected': 'Non retenu',
};
Color jobStatusColor(String s) => switch (s) {
  'shortlisted' => Colors.green,
  'rejected' => Colors.red,
  _ => Colors.orange,
};

// ---------- Modèles ----------
class Job {
  final String id, title, company, kind, description;
  final String? location;
  final bool remote, membersOnly, isActive;
  final DateTime? deadline;
  final DateTime createdAt;
  final int applicants;

  Job.fromMap(Map<String, dynamic> m)
    : id = m['id'],
      title = m['title'],
      company = m['company'],
      kind = m['kind'],
      description = m['description'],
      location = m['location'],
      remote = m['remote'] ?? false,
      membersOnly = m['members_only'] ?? false,
      isActive = m['is_active'] ?? true,
      deadline = m['deadline'] == null ? null : _dt(m['deadline']),
      createdAt = _dt(m['created_at']),
      applicants = _count(m['job_applications']);

  static int _count(dynamic r) =>
      (r is List && r.isNotEmpty) ? (r.first['count'] as int? ?? 0) : 0;

  bool get isOpen =>
      isActive && (deadline == null || deadline!.isAfter(DateTime.now()));
}

class Certificate {
  final String id, code, holderName, courseTitle;
  final DateTime issuedAt;

  Certificate.fromMap(Map<String, dynamic> m)
    : id = m['id'],
      code = m['code'],
      holderName = m['holder_name'],
      courseTitle = m['course_title'],
      issuedAt = _dt(m['issued_at']);

  String get verifyUrl => appLink('/verify/$code');

  Uri get linkedInUrl => Uri.https('www.linkedin.com', '/profile/add', {
    'startTask': 'CERTIFICATION_NAME',
    'name': courseTitle,
    'organizationName': 'doxAcademy',
    'issueYear': '${issuedAt.year}',
    'issueMonth': '${issuedAt.month}',
    'certUrl': verifyUrl,
    'certId': code,
  });
}

class CareerProfile {
  final String? headline, bio, linkedin, portfolio;
  final List<String> skills;
  final bool openToWork, isPublic;

  CareerProfile.fromMap(Map<String, dynamic> m)
    : headline = m['headline'],
      bio = m['bio'],
      linkedin = m['linkedin_url'],
      portfolio = m['portfolio_url'],
      skills = ((m['skills'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      openToWork = m['open_to_work'] ?? false,
      isPublic = m['is_public'] ?? false;
}

// ---------- Providers ----------
final jobsProvider = FutureProvider<List<Job>>((ref) async {
  ref.watch(authUserIdProvider);
  final rows = await sb
      .from('jobs')
      .select('*, job_applications(count)')
      .order('created_at', ascending: false);
  return rows.map<Job>((m) => Job.fromMap(m)).toList();
});

/// {jobId: statut} de mes candidatures
final myJobAppsProvider = FutureProvider<Map<String, String>>((ref) async {
  final uid = ref.watch(authUserIdProvider).value ?? myUserId;
  if (uid == null) return {};
  final rows = await sb
      .from('job_applications')
      .select('job_id, status')
      .eq('user_id', uid);
  return {for (final r in rows) r['job_id'] as String: r['status'] as String};
});

final adminJobAppsProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, jobId) async {
      final rows = await sb
          .from('job_applications')
          .select('*, applicant:profiles(full_name)')
          .eq('job_id', jobId)
          .order('created_at');
      return List<Map<String, dynamic>>.from(rows);
    });

final myCertificatesProvider = FutureProvider<List<Certificate>>((ref) async {
  final uid = ref.watch(authUserIdProvider).value ?? myUserId;
  if (uid == null) return [];
  final rows = await sb
      .from('certificates')
      .select()
      .eq('user_id', uid)
      .order('issued_at', ascending: false);
  return rows.map<Certificate>((m) => Certificate.fromMap(m)).toList();
});

final myCareerProfileProvider = FutureProvider<CareerProfile?>((ref) async {
  final uid = ref.watch(authUserIdProvider).value ?? myUserId;
  if (uid == null) return null;
  final row = await sb
      .from('member_profiles')
      .select()
      .eq('user_id', uid)
      .maybeSingle();
  return row == null ? null : CareerProfile.fromMap(row);
});

final myFullNameProvider = FutureProvider<String>((ref) async {
  final uid = ref.watch(authUserIdProvider).value ?? myUserId;
  if (uid == null) return '';
  final row = await sb
      .from('profiles')
      .select('full_name')
      .eq('id', uid)
      .single();
  return ((row['full_name'] as String?) ?? '').trim();
});

// ----- Pages publiques -----
final verifyProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>?, String>((ref, code) async {
      final r = await sb.rpc('verify_certificate', params: {'p_code': code});
      final list = r as List;
      return list.isEmpty ? null : Map<String, dynamic>.from(list.first as Map);
    });

final publicProfileProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>?, String>((ref, id) async {
      final r = await sb.rpc('public_profile', params: {'p_id': id});
      return r == null ? null : Map<String, dynamic>.from(r as Map);
    });

// ---------- Actions ----------
Future<void> applyToJob(
  String jobId,
  String message,
  String contact,
  String? cv,
) => sb.from('job_applications').insert({
  'job_id': jobId,
  'message': message,
  'contact': contact,
  'cv_url': _url(cv),
});

Future<void> setJobAppStatus(String id, String status) =>
    sb.from('job_applications').update({'status': status}).eq('id', id);

Future<void> saveJob(String? id, Map<String, dynamic> data) => id == null
    ? sb.from('jobs').insert(data)
    : sb.from('jobs').update(data).eq('id', id);

Future<void> deleteJob(String id) => sb.from('jobs').delete().eq('id', id);

Future<void> saveCareerProfile(Map<String, String> v) async {
  final uid = myUserId!;
  final name = (v['full_name'] ?? '').trim();
  if (name.isNotEmpty) {
    await sb.from('profiles').update({'full_name': name}).eq('id', uid);
  }
  final skills = (v['skills'] ?? '')
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .map((e) => e.length > 40 ? e.substring(0, 40) : e)
      .take(15)
      .toList();
  await sb.from('member_profiles').upsert({
    'user_id': uid,
    'headline': _nn(v['headline']),
    'bio': _nn(v['bio']),
    'skills': skills,
    'linkedin_url': _url(v['linkedin']),
    'portfolio_url': _url(v['portfolio']),
    'open_to_work': v['open'] == '1',
    'is_public': v['public'] == '1',
  });
}
