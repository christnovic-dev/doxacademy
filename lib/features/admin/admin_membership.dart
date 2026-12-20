import 'package:doxacademy/features/colab/colab_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../community/community_widgets.dart';
import '../membership/membership_data.dart';
import 'admin_widgets.dart';

class AdminMembershipTab extends ConsumerStatefulWidget {
  const AdminMembershipTab({super.key});
  @override
  ConsumerState<AdminMembershipTab> createState() => _AdminMembershipTabState();
}

class _AdminMembershipTabState extends ConsumerState<AdminMembershipTab> {
  final _number = TextEditingController();

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final n = _number.text.trim();
    if (n.isEmpty) return;
    await guard(context, () async {
      final r = await verifyCard(n);
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(
            r == null
                ? 'Carte introuvable'
                : (r['is_valid'] == true ? 'Carte valide ✓' : 'Carte expirée'),
          ),
          content: Text(
            r == null
                ? 'Aucune carte ne porte le numéro $n.'
                : '${r['full_name'] ?? 'Membre'}\nNiveau : ${r['tier']}\nValable jusqu\'au ${formatDay(DateTime.parse(r['valid_until']).toLocal())}',
          ),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
              onPressed: () => Navigator.pop(c),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    });
  }

  Future<void> _review(MembershipApp a, List<Tier> tiers) async {
    if (tiers.isEmpty) {
      msg(context, 'Aucun niveau défini.');
      return;
    }
    final v = await showFormDialog(
      context,
      title: 'Candidature de ${a.fullName}',
      intro:
          '${applicantKinds[a.kind]} · ${a.organization ?? 'établissement non précisé'} · ${a.domain ?? 'domaine non précisé'}\nTél : ${a.phone}\n\nObjectifs :\n${a.goals}\n\nMotivation :\n${a.motivation}',
      fields: [
        const Fld(
          'decision',
          'Décision',
          options: {'approve': 'Accepter', 'reject': 'Refuser'},
        ),
        Fld(
          'tier',
          'Niveau de carte (si accepté)',
          options: {
            for (final t in tiers) t.id: '${t.label} (-${t.discount} %)',
          },
        ),
        const Fld(
          'months',
          'Validité',
          options: {'6': '6 mois', '12': '12 mois', '24': '24 mois'},
        ),
        const Fld('note', 'Message au membre (optionnel)', lines: 3),
      ],
      initial: const {'months': '12'},
      submitLabel: 'Enregistrer',
    );
    if (v == null || !mounted) return;
    await guard(context, () async {
      await reviewApplication(
        a.id,
        v['decision'] == 'approve',
        v['tier']!,
        int.parse(v['months']!),
        nn(v['note']),
      );
      ref.invalidate(adminMembershipAppsProvider);
      ref.invalidate(adminMembersProvider);
      if (mounted) {
        msg(
          context,
          v['decision'] == 'approve' ? 'Carte accordée ✓' : 'Demande refusée',
        );
      }
    });
  }

  Future<void> _extend(Membership m) async {
    await guard(context, () async {
      await extendMembership(m.userId, 12);
      ref.invalidate(adminMembersProvider);
      if (mounted) msg(context, 'Carte prolongée de 12 mois ✓');
    });
  }

  Future<void> _editPerk(List<Tier> tiers, [Perk? p]) async {
    if (tiers.isEmpty) {
      msg(context, 'Aucun niveau défini.');
      return;
    }
    final v = await showFormDialog(
      context,
      title: p == null ? 'Nouvel avantage' : 'Modifier l\'avantage',
      fields: [
        const Fld(
          'title',
          'Titre',
          required: true,
          minLength: 3,
          maxLength: 120,
        ),
        const Fld('description', 'Description', lines: 3),
        const Fld('kind', 'Type', options: perkKinds),
        Fld(
          'min_tier',
          'Niveau minimum',
          options: {for (final t in tiers) t.id: t.label},
        ),
        const Fld('promo_code', 'Code promo (visible aux membres éligibles)'),
        const Fld('link_url', 'Lien (visible aux membres éligibles)'),
        const Fld(
          'active',
          'Visibilité',
          options: {'1': 'Visible', '0': 'Masqué'},
        ),
      ],
      initial: p == null
          ? const {}
          : {
              'title': p.title,
              'description': p.description ?? '',
              'kind': p.kind,
              'min_tier': p.minTier,
              'promo_code': p.promoCode ?? '',
              'link_url': p.linkUrl ?? '',
              'active': p.isActive ? '1' : '0',
            },
      submitLabel: 'Enregistrer',
    );
    if (v == null || !mounted) return;
    await guard(context, () async {
      await savePerk(
        id: p?.id,
        data: {
          'title': v['title'],
          'description': nn(v['description']),
          'kind': v['kind'],
          'min_tier': v['min_tier'],
          'is_active': v['active'] == '1',
        },
        promo: nn(v['promo_code']),
        link: nn(v['link_url']),
      );
      ref.invalidate(perksProvider);
    });
  }

  Future<void> _deletePerk(Perk p) async {
    if (!await confirmDelete(context, 'Supprimer « ${p.title} » ?')) return;
    if (!mounted) return;
    await guard(context, () async {
      await deletePerk(p.id);
      ref.invalidate(perksProvider);
    });
  }

  Widget _h(String t) => Text(t, style: Theme.of(context).textTheme.titleLarge);

  @override
  Widget build(BuildContext context) {
    final apps = ref.watch(adminMembershipAppsProvider);
    final members = ref.watch(adminMembersProvider);
    final perks = ref.watch(perksProvider);
    final tiers = ref.watch(tiersProvider).value ?? <Tier>[];
    final labels = {for (final t in tiers) t.id: t.label};

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _h('Vérifier une carte'),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _number,
                      textCapitalization: TextCapitalization.characters,
                      onSubmitted: (_) => _verify(),
                      decoration: const InputDecoration(
                        labelText: 'Numéro de carte (ex. DOX-2026-00001)',
                        prefixIcon: Icon(Icons.qr_code_2_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(130, 52),
                    ),
                    onPressed: _verify,
                    child: const Text('Vérifier'),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              _h('Candidatures'),
              const SizedBox(height: 14),
              apps.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Erreur : $e'),
                data: (list) => list.isEmpty
                    ? const Text('Aucune candidature.')
                    : Column(
                        children: [
                          for (final a in list)
                            AdminTile(
                              leading: const Icon(
                                Icons.card_membership_rounded,
                                color: AppColors.primary,
                              ),
                              title:
                                  '${a.fullName} · ${applicantKinds[a.kind]}',
                              subtitle:
                                  '${timeAgo(a.createdAt)} · ${a.domain ?? 'domaine non précisé'}',
                              onTap: a.status == 'pending'
                                  ? () => _review(a, tiers)
                                  : null,
                              actions: a.status == 'pending'
                                  ? [
                                      actionIcon(
                                        Icons.rate_review_rounded,
                                        'Examiner',
                                        () => _review(a, tiers),
                                        color: AppColors.primary,
                                      ),
                                    ]
                                  : [
                                      StatusBadge(
                                        text: a.status == 'approved'
                                            ? 'Acceptée'
                                            : 'Refusée',
                                        color: a.status == 'approved'
                                            ? Colors.green
                                            : Colors.red,
                                      ),
                                    ],
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 32),
              _h('Membres'),
              const SizedBox(height: 14),
              members.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Erreur : $e'),
                data: (list) => list.isEmpty
                    ? const Text('Aucune carte émise.')
                    : Column(
                        children: [
                          for (final m in list)
                            AdminTile(
                              leading: const Icon(
                                Icons.verified_rounded,
                                color: AppColors.primary,
                              ),
                              title: '${m.holder.name} · ${m.cardNumber}',
                              subtitle:
                                  '${labels[m.tier] ?? m.tier} · ${m.isValid ? 'valable' : 'expirée'} jusqu\'au ${formatDay(m.validUntil)} ${m.validUntil.year}',
                              actions: [
                                actionIcon(
                                  Icons.update_rounded,
                                  'Prolonger de 12 mois',
                                  () => _extend(m),
                                ),
                              ],
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(child: _h('Avantages')),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(190, 46),
                    ),
                    onPressed: () => _editPerk(tiers),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Ajouter'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              perks.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Erreur : $e'),
                data: (list) => list.isEmpty
                    ? const Text('Aucun avantage.')
                    : Column(
                        children: [
                          for (final p in list)
                            AdminTile(
                              leading: const Icon(
                                Icons.card_giftcard_rounded,
                                color: AppColors.primary,
                              ),
                              title: p.title,
                              subtitle:
                                  '${perkKinds[p.kind]} · ${labels[p.minTier] ?? p.minTier}+ · ${p.isActive ? 'visible' : 'masqué'}',
                              actions: [
                                actionIcon(
                                  Icons.edit_rounded,
                                  'Modifier',
                                  () => _editPerk(tiers, p),
                                ),
                                actionIcon(
                                  Icons.delete_outline_rounded,
                                  'Supprimer',
                                  () => _deletePerk(p),
                                  color: Colors.red,
                                ),
                              ],
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
