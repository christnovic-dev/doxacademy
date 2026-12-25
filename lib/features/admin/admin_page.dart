import 'package:doxacademy/core/animations.dart';
import 'package:doxacademy/features/admin/admin_article.dart';
import 'package:doxacademy/features/admin/admin_challenges.dart';
import 'package:doxacademy/features/admin/admin_collab.dart';
import 'package:doxacademy/features/admin/admin_jobs.dart';
import 'package:doxacademy/features/admin/admin_membership.dart';
import 'package:doxacademy/features/admin/admin_requests.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../community/community_data.dart';
import 'admin_content.dart';
import 'admin_courses.dart';
import 'admin_data.dart';
import 'admin_widgets.dart';

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AdminGuard(
      child: DefaultTabController(
        length: 11,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 28, 28, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Espace admin',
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
                  Tab(text: 'Tableau de bord'),
                  Tab(text: 'Demandes'),
                  Tab(text: 'Formations'),
                  Tab(text: 'Webinaires'),
                  Tab(text: 'Annonces'),
                  Tab(text: 'Modération'),
                  Tab(text: 'Collaboration'),
                  Tab(text: 'Adhésions'),
                  Tab(text: 'Défis'),
                  Tab(text: 'Emplois'),
                  Tab(text: 'Découvertes'),
                ],
              ),
            ),
            const Expanded(
              child: TabBarView(
                children: [
                  _DashboardTab(),
                  AdminRequestsTab(),
                  AdminCoursesTab(),
                  AdminWebinarsTab(),
                  AdminAnnouncementsTab(),
                  _ModerationTab(),
                  AdminCollabTab(),
                  AdminMembershipTab(),
                  AdminChallengesTab(),
                  AdminJobsTab(),
                  AdminArticlesTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Tableau de bord ----------
class _DashboardTab extends ConsumerWidget {
  const _DashboardTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(adminStatsProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: stats.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Text('Erreur : $e'),
        data: (m) => Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _Stat('Membres', '${m['members']}', Icons.people_rounded),
            _Stat('Formations', '${m['courses']}', Icons.school_rounded),
            _Stat(
              'Inscriptions',
              '${m['enrollments']}',
              Icons.how_to_reg_rounded,
            ),
            _Stat('Discussions', '${m['posts']}', Icons.forum_rounded),
            _Stat(
              'Revenus (commandes payées)',
              '${((m['revenue_cents'] as num) / 100).toStringAsFixed(2)}',
              Icons.payments_rounded,
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label, value;
  final IconData icon;
  const _Stat(this.label, this.value, this.icon);

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 250,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary),
            ),
            const SizedBox(height: 14),
            Builder(
              builder: (context) {
                final style = Theme.of(context).textTheme.headlineMedium;
                final n = num.tryParse(value);
                return n == null
                    ? Text(value, style: style)
                    : CountUp(
                        value: n,
                        decimals: value.contains('.') ? 2 : 0,
                        style: style,
                      );
              },
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// ---------- Modération ----------
class _ModerationTab extends ConsumerWidget {
  const _ModerationTab();

  Future<void> _del(
    BuildContext context,
    WidgetRef ref,
    String msg,
    Future<void> Function() action,
  ) async {
    if (!await confirmDelete(context, msg)) return;
    if (!context.mounted) return;
    await guarded(context, () async {
      await action();
      ref.invalidate(postsProvider);
      ref.invalidate(adminRepliesProvider);
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posts = ref.watch(postsProvider);
    final replies = ref.watch(adminRepliesProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Discussions',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 14),
              posts.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Erreur : $e'),
                data: (list) => list.isEmpty
                    ? const Text('Aucune discussion.')
                    : Column(
                        children: [
                          for (final p in list)
                            AdminTile(
                              leading: const Icon(
                                Icons.forum_rounded,
                                color: AppColors.primary,
                              ),
                              title: p.title,
                              subtitle:
                                  '${p.author.name} · ${timeAgo(p.createdAt)} · ${p.repliesCount} réponse(s)',
                              onTap: () => context.go('/community/${p.id}'),
                              actions: [
                                actionIcon(
                                  Icons.delete_outline_rounded,
                                  'Supprimer',
                                  () => _del(
                                    context,
                                    ref,
                                    'Supprimer cette discussion ?',
                                    () => deletePost(p.id),
                                  ),
                                  color: Colors.red,
                                ),
                              ],
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 28),
              Text(
                'Dernières réponses',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 14),
              replies.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Erreur : $e'),
                data: (list) => list.isEmpty
                    ? const Text('Aucune réponse.')
                    : Column(
                        children: [
                          for (final r in list)
                            AdminTile(
                              leading: const Icon(
                                Icons.chat_bubble_outline_rounded,
                                color: AppColors.primary,
                              ),
                              title: r['body'] as String,
                              subtitle:
                                  'Sur « ${(r['post'] as Map?)?['title'] ?? ''} » · ${(r['author'] as Map?)?['full_name'] ?? 'Membre'} · ${timeAgo(DateTime.parse(r['created_at']).toLocal())}',
                              onTap: () =>
                                  context.go('/community/${r['post_id']}'),
                              actions: [
                                actionIcon(
                                  Icons.delete_outline_rounded,
                                  'Supprimer',
                                  () => _del(
                                    context,
                                    ref,
                                    'Supprimer cette réponse ?',
                                    () => deleteReply(r['id'] as String),
                                  ),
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
