import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../community/community_data.dart';
import '../courses/courses_data.dart'; // fournit `sb`

DateTime _dt(dynamic s) => DateTime.parse(s as String).toLocal();
String? _nn(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();

const _holderSel = 'holder:profiles(full_name,avatar_url,role)';

const Map<String, String> applicantKinds = {
  'student': 'Étudiant',
  'graduate': 'Jeune diplômé',
  'professional': 'Professionnel',
  'entrepreneur': 'Entrepreneur',
  'other': 'Autre',
};
const Map<String, String> perkKinds = {
  'discount': 'Réduction',
  'access': 'Accès privilégié',
  'event': 'Événement',
  'resource': 'Ressource',
  'partner': 'Offre partenaire',
};

class Tier {
  final String id, label;
  final int discount, position;
  Tier.fromMap(Map<String, dynamic> m)
    : id = m['id'],
      label = m['label'],
      discount = m['discount_percent'] ?? 0,
      position = m['position'] ?? 0;
}

class Membership {
  final String userId, cardNumber, tier;
  final DateTime issuedAt, validUntil;
  final Author holder;
  Membership.fromMap(Map<String, dynamic> m)
    : userId = m['user_id'],
      cardNumber = m['card_number'],
      tier = m['tier'],
      issuedAt = _dt(m['issued_at']),
      validUntil = _dt(m['valid_until']),
      holder = Author.fromMap(m['holder'] as Map<String, dynamic>?);

  bool get isValid => validUntil.isAfter(DateTime.now());
}

class MembershipApp {
  final String id, userId, fullName, phone, kind, goals, motivation, status;
  final String? organization, domain, adminNote;
  final DateTime createdAt;
  MembershipApp.fromMap(Map<String, dynamic> m)
    : id = m['id'],
      userId = m['user_id'],
      fullName = m['full_name'],
      phone = m['phone'],
      kind = m['kind'],
      goals = m['goals'],
      motivation = m['motivation'],
      status = m['status'],
      organization = m['organization'],
      domain = m['domain'],
      adminNote = m['admin_note'],
      createdAt = _dt(m['created_at']);
}

class Perk {
  final String id, title, kind, minTier;
  final String? description, promoCode, linkUrl;
  final bool isActive;
  Perk.fromMap(Map<String, dynamic> m)
    : id = m['id'],
      title = m['title'],
      kind = m['kind'],
      minTier = m['min_tier'],
      description = m['description'],
      isActive = m['is_active'] ?? true,
      promoCode = _secret(m['perk_secrets'])?['promo_code'] as String?,
      linkUrl = _secret(m['perk_secrets'])?['link_url'] as String?;

  static Map<String, dynamic>? _secret(dynamic r) {
    if (r is List) {
      return r.isEmpty ? null : Map<String, dynamic>.from(r.first as Map);
    }
    if (r is Map) return Map<String, dynamic>.from(r);
    return null;
  }
}

// ---------- Providers ----------
final tiersProvider = FutureProvider<List<Tier>>((ref) async {
  final rows = await sb.from('membership_tiers').select().order('position');
  return rows.map<Tier>((m) => Tier.fromMap(m)).toList();
});

final myMembershipProvider = FutureProvider<Membership?>((ref) async {
  final uid = ref.watch(authUserIdProvider).value ?? myUserId;
  if (uid == null) return null;
  final row = await sb
      .from('memberships')
      .select('*, $_holderSel')
      .eq('user_id', uid)
      .maybeSingle();
  return row == null ? null : Membership.fromMap(row);
});

final myApplicationProvider = FutureProvider<MembershipApp?>((ref) async {
  final uid = ref.watch(authUserIdProvider).value ?? myUserId;
  if (uid == null) return null;
  final row = await sb
      .from('membership_applications')
      .select()
      .eq('user_id', uid)
      .maybeSingle();
  return row == null ? null : MembershipApp.fromMap(row);
});

/// Les secrets (code, lien) ne reviennent que si la base autorise la lecture.
final perksProvider = FutureProvider<List<Perk>>((ref) async {
  ref.watch(authUserIdProvider);
  final rows = await sb
      .from('perks')
      .select('*, perk_secrets(promo_code, link_url)')
      .order('created_at');
  return rows.map<Perk>((m) => Perk.fromMap(m)).toList();
});

final myDiscountProvider = FutureProvider<int>((ref) async {
  ref.watch(authUserIdProvider);
  final r = await sb.rpc('my_discount');
  return (r as num?)?.toInt() ?? 0;
});

final adminMembershipAppsProvider =
    FutureProvider.autoDispose<List<MembershipApp>>((ref) async {
      final rows = await sb
          .from('membership_applications')
          .select()
          .order('created_at', ascending: false);
      return rows.map<MembershipApp>((m) => MembershipApp.fromMap(m)).toList();
    });

final adminMembersProvider = FutureProvider.autoDispose<List<Membership>>((
  ref,
) async {
  final rows = await sb
      .from('memberships')
      .select('*, $_holderSel')
      .order('issued_at', ascending: false);
  return rows.map<Membership>((m) => Membership.fromMap(m)).toList();
});

// ---------- Actions ----------
Future<void> submitApplication(Map<String, String> v) =>
    sb.from('membership_applications').insert({
      'full_name': v['full_name'],
      'phone': v['phone'],
      'kind': v['kind'],
      'organization': _nn(v['organization']),
      'domain': _nn(v['domain']),
      'goals': v['goals'],
      'motivation': v['motivation'],
    });

Future<void> deleteApplication(String id) =>
    sb.from('membership_applications').delete().eq('id', id);

Future<void> reviewApplication(
  String id,
  bool approve,
  String tier,
  int months,
  String? note,
) => sb.rpc(
  'review_membership',
  params: {
    'p_id': id,
    'p_approve': approve,
    'p_tier': tier,
    'p_months': months,
    'p_note': note,
  },
);

Future<void> extendMembership(String userId, int months) =>
    sb.rpc('extend_membership', params: {'p_user': userId, 'p_months': months});

Future<Map<String, dynamic>?> verifyCard(String number) async {
  final r = await sb.rpc('verify_card', params: {'p_number': number});
  final list = r as List;
  return list.isEmpty ? null : Map<String, dynamic>.from(list.first as Map);
}

Future<void> savePerk({
  String? id,
  required Map<String, dynamic> data,
  String? promo,
  String? link,
}) async {
  final String pid;
  if (id == null) {
    final row = await sb.from('perks').insert(data).select('id').single();
    pid = row['id'] as String;
  } else {
    await sb.from('perks').update(data).eq('id', id);
    pid = id;
  }
  if (promo == null && link == null) {
    await sb.from('perk_secrets').delete().eq('perk_id', pid);
  } else {
    await sb.from('perk_secrets').upsert({
      'perk_id': pid,
      'promo_code': promo,
      'link_url': link,
    });
  }
}

Future<void> deletePerk(String id) => sb.from('perks').delete().eq('id', id);

/// Prix d'une formation après réduction membre.
String discountedLabel(Course c, int percent) {
  final cents = (c.priceCents * (100 - percent)) ~/ 100;
  final v = cents / 100;
  final s = v == v.roundToDouble()
      ? v.toStringAsFixed(0)
      : v.toStringAsFixed(2);
  return '$s ${c.currency}';
}
