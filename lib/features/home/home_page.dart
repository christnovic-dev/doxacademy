import 'package:doxacademy/features/discover/discover_data.dart';
import 'package:doxacademy/features/discover/discover_page.dart';
import 'package:doxacademy/features/engagement/engagement_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/animations.dart';
import '../../core/theme.dart';
import '../announcements/announcements_page.dart';
import '../webinars/webinar_card.dart';
import '../webinars/webinars_data.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = Supabase.instance.client.auth.currentUser;
    final name =
        ((user?.userMetadata?['full_name'] as String?) ??
                user?.email?.split('@').first ??
                '')
            .split(' ')
            .first;
    final scheme = Theme.of(context).colorScheme;
    final webinars = ref.watch(webinarsProvider);
    final announcements = ref.watch(announcementsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FadeSlideIn(
                child: Text(
                  'Salut $name 👋',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
              ),
              const SizedBox(height: 6),
              FadeSlideIn(
                delay: const Duration(milliseconds: 80),
                child: Text(
                  'Prêt à apprendre quelque chose de nouveau aujourd\'hui ?',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
              const SizedBox(height: 24),
              FadeSlideIn(
                delay: const Duration(milliseconds: 160),
                child: const _HeroCard(),
              ),
              const SizedBox(height: 16),
              FadeSlideIn(
                delay: const Duration(milliseconds: 200),
                child: HoverLift(
                  child: ProgressCard(onTap: () => context.go('/progress')),
                ),
              ),
              const SizedBox(height: 32),
              _SectionHeader(
                title: 'Dernières découvertes',
                onMore: () => context.go('/discover'),
              ),
              const SizedBox(height: 14),
              ref
                  .watch(articlesProvider)
                  .when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, __) => const SizedBox.shrink(),
                    data: (list) => list.isEmpty
                        ? const SizedBox.shrink()
                        : SizedBox(
                            height: 370,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: list.take(5).length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 16),
                              itemBuilder: (_, i) => SizedBox(
                                width: 300,
                                child: ArticleCard(
                                  article: list[i],
                                  saved: false,
                                ),
                              ),
                            ),
                          ),
                  ),
              const SizedBox(height: 32),
              FadeSlideIn(
                delay: const Duration(milliseconds: 260),
                child: _SectionHeader(
                  title: 'Prochain webinaire',
                  onMore: () => context.go('/webinars'),
                ),
              ),
              const SizedBox(height: 14),
              FadeSlideIn(
                delay: const Duration(milliseconds: 320),
                child: webinars.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('Erreur : $e'),
                  data: (all) {
                    final next = all.where((w) => !w.isPast).toList();
                    return next.isEmpty
                        ? const _EmptyCard(
                            icon: Icons.videocam_rounded,
                            title: 'Aucun webinaire programmé',
                            subtitle:
                                'Les prochains événements apparaîtront ici.',
                          )
                        : HoverLift(child: WebinarCard(webinar: next.first));
                  },
                ),
              ),
              const SizedBox(height: 32),
              FadeSlideIn(
                delay: const Duration(milliseconds: 400),
                child: _SectionHeader(
                  title: 'Dernières annonces',
                  onMore: () => context.go('/announcements'),
                ),
              ),
              const SizedBox(height: 14),
              announcements.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Erreur : $e'),
                data: (list) {
                  if (list.isEmpty) {
                    return const _EmptyCard(
                      icon: Icons.campaign_rounded,
                      title: 'Rien de nouveau pour le moment',
                      subtitle:
                          'Reste connecté, les annonces arrivent bientôt.',
                    );
                  }
                  final shown = list.take(3).toList();
                  return Column(
                    children: [
                      for (var i = 0; i < shown.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: FadeSlideIn(
                            delay: Duration(milliseconds: 460 + 80 * i),
                            child: HoverLift(
                              child: AnnouncementCard(item: shown[i]),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback onMore;
  const _SectionHeader({required this.title, required this.onMore});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(title, style: Theme.of(context).textTheme.titleLarge),
      ),
      TextButton(onPressed: onMore, child: const Text('Tout voir')),
    ],
  );
}

class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    return Container(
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Nouveau',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Découvre nos formations',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            'Des parcours pratiques pour progresser à ton rythme.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => context.go('/courses'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
              minimumSize: const Size(180, 48),
            ),
            child: const Text('Voir le catalogue'),
          ),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: AppColors.primary),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
