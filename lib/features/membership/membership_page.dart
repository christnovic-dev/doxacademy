import 'package:doxacademy/features/colab/colab_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/animations.dart';
import '../../core/theme.dart';
import '../courses/courses_data.dart';
import 'membership_card.dart';
import 'membership_data.dart';

class MembershipPage extends ConsumerWidget {
  const MembershipPage({super.key});

  Future<void> _apply(BuildContext context, WidgetRef ref) async {
    final user = sb.auth.currentUser;
    final v = await showFormDialog(
      context,
      title: 'Demander ma carte de membre',
      intro: 'Présente-toi en quelques lignes. L\'équipe étudie chaque demande et te répond ici.',
      fields: const [
        Fld(
          'full_name',
          'Nom complet',
          required: true,
          minLength: 3,
          maxLength: 100,
        ),
        Fld(
          'phone',
          'Téléphone / WhatsApp',
          required: true,
          minLength: 6,
          maxLength: 30,
        ),
        Fld('kind', 'Je suis', options: applicantKinds),
        Fld('organization', 'Établissement / entreprise', maxLength: 150),
        Fld(
          'domain',
          'Domaine d\'intérêt',
          hint: 'Ex. Développement, marketing, data…',
          maxLength: 100,
        ),
        Fld(
          'goals',
          'Tes objectifs',
          lines: 3,
          required: true,
          minLength: 10,
          maxLength: 1000,
        ),
        Fld(
          'motivation',
          'Pourquoi veux-tu rejoindre le cercle des membres ?',
          lines: 4,
          required: true,
          minLength: 20,
          maxLength: 2000,
        ),
      ],
      initial: {
        'full_name': (user?.userMetadata?['full_name'] as String?) ?? '',
      },
      submitLabel: 'Envoyer ma demande',
    );
    if (v == null || !context.mounted) return;
    await guard(context, () async {
      await submitApplication(v);
      ref.invalidate(myApplicationProvider);
      if (context.mounted) msg(context, 'Demande envoyée ✓');
    });
  }

  Future<void> _reapply(
    BuildContext context,
    WidgetRef ref,
    MembershipApp a,
  ) async {
    await guard(context, () async {
      await deleteApplication(a.id);
      ref.invalidate(myApplicationProvider);
    });
    if (context.mounted) await _apply(context, ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(myMembershipProvider).value;
    final app = ref.watch(myApplicationProvider).value;
    final tiers = ref.watch(tiersProvider).value ?? <Tier>[];
    final perks = ref.watch(perksProvider);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    final pos = {for (final t in tiers) t.id: t.position};
    final labels = {for (final t in tiers) t.id: t.label};
    final discount = {for (final t in tiers) t.id: t.discount};

    bool unlocked(Perk p) =>
        m != null && m.isValid && (pos[m.tier] ?? 0) >= (pos[p.minTier] ?? 99);

    Widget top;
    if (m != null) {
      top = Column(
        children: [
          FadeSlideIn(
            child: MembershipCard(
              membership: m,
              tierLabel: labels[m.tier] ?? m.tier,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Touche la carte pour la retourner',
            style: TextStyle(color: muted, fontSize: 12.5),
          ),
          const SizedBox(height: 18),
          if (!m.isValid)
            const InfoCard(
              icon: Icons.event_busy_rounded,
              title: 'Ta carte a expiré',
              text: 'Contacte l\'équipe pour la renouveler et retrouver tes avantages.',
            )
          else if ((discount[m.tier] ?? 0) > 0)
            InfoCard(
              icon: Icons.local_offer_rounded,
              title: '-${discount[m.tier]} % sur les formations',
              text: 'Ta réduction membre est appliquée automatiquement quand tu t\'inscris à une formation payante.',
            ),
        ],
      );
    } else if (app != null && app.status == 'pending') {
      top = const InfoCard(
        icon: Icons.hourglass_top_rounded,
        title: 'Demande en cours d\'étude',
        text: 'L\'équipe examine ta candidature. Tu verras ta carte ici dès qu\'elle sera acceptée.',
      );
    } else if (app != null && app.status == 'rejected') {
      top = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InfoCard(
            icon: Icons.info_outline_rounded,
            title: 'Ta demande n\'a pas été retenue',
            text: app.adminNote ?? 'Tu peux faire une nouvelle demande.',
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(260, 50)),
            onPressed: () => _reapply(context, ref, app),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Refaire une demande'),
          ),
        ],
      );
    } else {
      top = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              gradient: AppColors.gradient,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.35),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rejoins le cercle des membres',
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 8),
                Text(
                  'Obtiens ta carte doxAcademy Pass : réductions, offres partenaires et accès privilégiés.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primary,
                    minimumSize: const Size(240, 50),
                  ),
                  onPressed: () => _apply(context, ref),
                  icon: const Icon(Icons.card_membership_rounded),
                  label: const Text('Demander ma carte'),
                ),
              ],
            ),
          ),
          if (tiers.isNotEmpty) ...[
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final t in tiers)
                  SizedBox(
                    width: 200,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 36,
                              height: 6,
                              decoration: BoxDecoration(
                                gradient: tierGradient(t.id),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              t.label,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '-${t.discount} % sur les formations',
                              style: TextStyle(color: muted, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(myMembershipProvider);
        ref.invalidate(myApplicationProvider);
        ref.invalidate(myDiscountProvider);
        await ref.refresh(perksProvider.future);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ma carte',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  'Ton pass membre et tes avantages exclusifs.',
                  style: TextStyle(color: muted),
                ),
                const SizedBox(height: 24),
                top,
                const SizedBox(height: 32),
                Text(
                  'Avantages membres',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 14),
                perks.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('Erreur : $e'),
                  data: (list) => list.isEmpty
                      ? const EmptyBox(
                          icon: Icons.card_giftcard_rounded,
                          text: 'Les avantages arrivent bientôt.',
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < list.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: FadeSlideIn(
                                  delay: Duration(milliseconds: 60 * i),
                                  child: _PerkCard(
                                    perk: list[i],
                                    unlocked: unlocked(list[i]),
                                    tierLabel:
                                        labels[list[i].minTier] ??
                                        list[i].minTier,
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

IconData _perkIcon(String kind) => switch (kind) {
  'discount' => Icons.local_offer_rounded,
  'access' => Icons.key_rounded,
  'event' => Icons.event_rounded,
  'resource' => Icons.folder_special_rounded,
  _ => Icons.handshake_rounded,
};

class _PerkCard extends StatelessWidget {
  final Perk perk;
  final bool unlocked;
  final String tierLabel;
  const _PerkCard({
    required this.perk,
    required this.unlocked,
    required this.tierLabel,
  });

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final color = unlocked ? AppColors.primary : Colors.grey;
    return Opacity(
      opacity: unlocked ? 1 : 0.7,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  unlocked ? _perkIcon(perk.kind) : Icons.lock_rounded,
                  color: color,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      perk.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Pill(perkKinds[perk.kind] ?? perk.kind),
                        Pill(
                          '$tierLabel et +',
                          icon: Icons.workspace_premium_rounded,
                        ),
                      ],
                    ),
                    if (perk.description != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        perk.description!,
                        style: TextStyle(color: muted, height: 1.5),
                      ),
                    ],
                    if (!unlocked) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Réservé aux membres $tierLabel et supérieurs.',
                        style: TextStyle(color: muted, fontSize: 12.5),
                      ),
                    ] else ...[
                      if (perk.promoCode != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.only(left: 14),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SelectableText(
                                perk.promoCode!,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.5,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Copier',
                                icon: const Icon(Icons.copy_rounded, size: 18),
                                onPressed: () {
                                  Clipboard.setData(
                                    ClipboardData(text: perk.promoCode!),
                                  );
                                  msg(context, 'Code copié');
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (perk.linkUrl != null) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(200, 44),
                          ),
                          onPressed: () => launchUrl(
                            Uri.parse(perk.linkUrl!),
                            webOnlyWindowName: '_blank',
                          ),
                          icon: const Icon(Icons.open_in_new_rounded, size: 18),
                          label: const Text('Profiter de l\'offre'),
                        ),
                      ],
                    ],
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
