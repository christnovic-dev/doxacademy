import 'package:doxacademy/features/colab/colab_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/animations.dart';
import '../../core/links.dart';
import '../community/community_data.dart';
import '../community/community_widgets.dart';
import 'career_data.dart';
import 'career_widgets.dart';

void _open(String url) =>
    launchUrl(Uri.parse(url), webOnlyWindowName: '_blank');

class CareerPage extends StatelessWidget {
  final int initialTab;
  const CareerPage({super.key, this.initialTab = 0});

  @override
  Widget build(BuildContext context) {
    final start = (initialTab >= 0 && initialTab <= 2) ? initialTab : 0;
    return DefaultTabController(
      length: 3,
      initialIndex: start,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 28, 28, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Carrière',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(text: 'Emplois & stages'),
                Tab(text: 'Mes certificats'),
                // Tab(text: 'Mon profil'),
              ],
            ),
          ),
          const Expanded(
            child: TabBarView(
              children: [JobsTab(), _CertificatesTab(), _ProfileTab()],
            ),
          ),
        ],
      ),
    );
  }
}

// ======================= Certificats =======================
class _CertificatesTab extends ConsumerWidget {
  const _CertificatesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(myCertificatesProvider);

    return CareerScroll(
      onRefresh: () => ref.refresh(myCertificatesProvider.future),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const InfoCard(
            icon: Icons.workspace_premium_rounded,
            title: 'Certificats vérifiables',
            text: 'Chaque formation terminée te donne un certificat avec un QR code. N\'importe qui peut en vérifier l\'authenticité grâce à son lien : idéal pour ton CV et ton LinkedIn.',
          ),
          const SizedBox(height: 20),
          data.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('Erreur : $e'),
            data: (list) {
              if (list.isEmpty) {
                return Column(
                  children: [
                    const EmptyBox(
                      icon: Icons.workspace_premium_outlined,
                      text: 'Termine toutes les leçons d\'une formation pour obtenir ton premier certificat.',
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(220, 48),
                      ),
                      onPressed: () => context.go('/courses'),
                      child: const Text('Voir les formations'),
                    ),
                  ],
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < list.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: FadeSlideIn(
                        delay: Duration(milliseconds: 80 * i),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CertificateCard(cert: list[i]),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(180, 46),
                                  ),
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: list[i].verifyUrl),
                                    );
                                    msg(context, 'Lien de vérification copié');
                                  },
                                  icon: const Icon(
                                    Icons.copy_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Copier le lien'),
                                ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(210, 46),
                                  ),
                                  onPressed: () => _open(list[i].verifyUrl),
                                  icon: const Icon(
                                    Icons.verified_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Page de vérification'),
                                ),
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(210, 46),
                                  ),
                                  onPressed: () => launchUrl(
                                    list[i].linkedInUrl,
                                    webOnlyWindowName: '_blank',
                                  ),
                                  icon: const Icon(
                                    Icons.add_link_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Ajouter à LinkedIn'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

// ======================= Profil =======================
class _ProfileTab extends ConsumerWidget {
  const _ProfileTab();

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    CareerProfile? p,
    String name,
  ) async {
    final v = await showFormDialog(
      context,
      title: 'Mon profil professionnel',
      intro: 'Le nom affiché apparaît sur tes futurs certificats : vérifie-le avant de terminer une formation.',
      fields: const [
        Fld(
          'full_name',
          'Nom affiché',
          required: true,
          minLength: 2,
          maxLength: 100,
        ),
        Fld(
          'headline',
          'Titre / accroche',
          hint: 'Ex. Étudiant en génie logiciel · Flutter',
          maxLength: 120,
        ),
        Fld('bio', 'À propos de toi', lines: 4, maxLength: 1500),
        Fld(
          'skills',
          'Compétences (séparées par des virgules)',
          hint: 'Flutter, SQL, Figma',
        ),
        Fld('linkedin', 'Lien LinkedIn', maxLength: 300),
        Fld('portfolio', 'Lien portfolio / GitHub', maxLength: 300),
        Fld(
          'open',
          'Je recherche un stage / un emploi',
          options: {'0': 'Non', '1': 'Oui'},
        ),
        Fld(
          'public',
          'Page publique partageable',
          options: {'0': 'Privée', '1': 'Publique'},
        ),
      ],
      initial: {
        'full_name': name,
        'headline': p?.headline ?? '',
        'bio': p?.bio ?? '',
        'skills': p?.skills.join(', ') ?? '',
        'linkedin': p?.linkedin ?? '',
        'portfolio': p?.portfolio ?? '',
        'open': p?.openToWork == true ? '1' : '0',
        'public': p?.isPublic == true ? '1' : '0',
      },
      submitLabel: 'Enregistrer',
    );
    if (v == null || !context.mounted) return;
    await guard(context, () async {
      await saveCareerProfile(v);
      ref.invalidate(myCareerProfileProvider);
      ref.invalidate(myFullNameProvider);
      if (context.mounted) msg(context, 'Profil enregistré ✓');
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(myCareerProfileProvider).value;
    final name = ref.watch(myFullNameProvider).value ?? '';
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final share = appLink('/u/$myUserId');

    return CareerScroll(
      onRefresh: () async {
        ref.invalidate(myFullNameProvider);
        await ref.refresh(myCareerProfileProvider.future);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const InfoCard(
            icon: Icons.badge_rounded,
            title: 'Ton profil professionnel',
            text: 'Présente-toi aux recruteurs. Ta page publique montre ton nom, ton accroche, tes compétences, tes liens et tes certificats. Rien n\'est public tant que tu ne l\'actives pas.',
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      UserAvatar(
                        author: Author.fromMap({'full_name': name}),
                        radius: 26,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name.isEmpty ? 'Membre' : name,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            if (p?.headline != null)
                              Text(
                                p!.headline!,
                                style: TextStyle(color: muted),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (p?.bio != null) ...[
                    const SizedBox(height: 14),
                    Text(p!.bio!, style: TextStyle(color: muted, height: 1.5)),
                  ],
                  if (p != null && p.skills.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [for (final s in p.skills) Pill(s)],
                    ),
                  ],
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (p?.openToWork == true)
                        const StatusBadge(
                          text: 'Ouvert aux opportunités',
                          color: Colors.green,
                        ),
                      StatusBadge(
                        text: p?.isPublic == true
                            ? 'Profil public'
                            : 'Profil privé',
                        color: p?.isPublic == true ? Colors.blue : Colors.grey,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(240, 48),
                    ),
                    onPressed: () => _edit(context, ref, p, name),
                    icon: const Icon(Icons.edit_rounded, size: 18),
                    label: Text(
                      p == null ? 'Créer mon profil' : 'Modifier mon profil',
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (p?.isPublic == true) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ton lien à partager',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    SelectableText(share, style: TextStyle(color: muted)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(170, 44),
                          ),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: share));
                            msg(context, 'Lien copié');
                          },
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: const Text('Copier'),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(170, 44),
                          ),
                          onPressed: () => _open(share),
                          icon: const Icon(Icons.open_in_new_rounded, size: 18),
                          label: const Text('Voir ma page'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
