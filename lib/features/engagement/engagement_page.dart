import 'package:doxacademy/features/colab/colab_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/animations.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../community/community_data.dart';
import '../community/community_widgets.dart';
import 'engagement_data.dart';
import 'engagement_widgets.dart';

class EngagementPage extends StatelessWidget {
  const EngagementPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 28, 28, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Progression',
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
                Tab(text: 'Ma progression'),
                Tab(text: 'Classement'),
                Tab(text: 'Défis'),
              ],
            ),
          ),
          const Expanded(
            child: TabBarView(
              children: [_ProgressTab(), _LeaderboardTab(), _ChallengesTab()],
            ),
          ),
        ],
      ),
    );
  }
}

Widget _scroll({
  required Widget child,
  required Future<void> Function() onRefresh,
}) => RefreshIndicator(
  onRefresh: onRefresh,
  child: SingleChildScrollView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(28),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: child,
      ),
    ),
  ),
);

// ======================= Ma progression =======================
const _rules = [
  ('Terminer une leçon', '+10'),
  ('Terminer une formation', '+50'),
  ('Poser une question', '+5'),
  ('Répondre à un membre', '+3'),
  ('Meilleure réponse choisie', '+15'),
  ('Proposer une idée', '+5'),
  ('Publier un projet', '+10'),
  ('Être accepté dans un projet', '+10'),
  ('Se connecter chaque jour', '+2'),
  ('Série de 7 jours', '+20'),
  ('Relever un défi', 'selon le défi'),
];

class _ProgressTab extends ConsumerWidget {
  const _ProgressTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(myStatsProvider).value;
    final defs = ref.watch(badgesProvider).value ?? <BadgeDef>[];
    final earned = ref.watch(myBadgesProvider).value ?? <String, DateTime>{};
    final events = ref.watch(myEventsProvider);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return _scroll(
      onRefresh: () async {
        ref.invalidate(myBadgesProvider);
        ref.invalidate(myEventsProvider);
        ref.invalidate(myStatsProvider);
        await ref.read(myStatsProvider.future);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FadeSlideIn(child: ProgressCard()),
          const SizedBox(height: 16),
          if (stats != null)
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _MiniStat(
                  Icons.calendar_month_rounded,
                  '${stats.month}',
                  'points ce mois',
                ),
                _MiniStat(
                  Icons.local_fire_department_rounded,
                  '${stats.streak}',
                  'jours de série',
                ),
                _MiniStat(
                  Icons.emoji_events_rounded,
                  '${stats.best}',
                  'meilleure série',
                ),
              ],
            ),
          const SizedBox(height: 32),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Badges',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Text(
                '${earned.length} / ${defs.length}',
                style: TextStyle(color: muted, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (var i = 0; i < defs.length; i++)
                SizedBox(
                  width: 160,
                  child: FadeSlideIn(
                    delay: Duration(milliseconds: 40 * i),
                    child: BadgeTile(
                      badge: defs[i],
                      earnedAt: earned[defs[i].id],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 32),
          Text(
            'Activité récente',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 14),
          events.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('Erreur : $e'),
            data: (list) => list.isEmpty
                ? const EmptyBox(
                    icon: Icons.bolt_rounded,
                    text: 'Pas encore de points. Termine une leçon pour commencer !',
                  )
                : Card(
                    child: Column(
                      children: [
                        for (final e in list)
                          ListTile(
                            leading: const Icon(
                              Icons.bolt_rounded,
                              color: AppColors.primary,
                            ),
                            title: Text(pointReasons[e.reason] ?? e.reason),
                            subtitle: Text(timeAgo(e.createdAt)),
                            trailing: Text(
                              '+${e.points}',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 32),
          Text(
            'Comment gagner des points',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  for (final r in _rules)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(child: Text(r.$1)),
                          Pill(r.$2),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String value, label;
  const _MiniStat(this.icon, this.value, this.label);

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 200,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: Theme.of(context).textTheme.titleLarge),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

// ======================= Classement =======================
class _LeaderboardTab extends ConsumerStatefulWidget {
  const _LeaderboardTab();
  @override
  ConsumerState<_LeaderboardTab> createState() => _LeaderboardTabState();
}

class _LeaderboardTabState extends ConsumerState<_LeaderboardTab> {
  String _period = 'month';

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(leaderboardProvider(_period));
    const medals = ['🥇', '🥈', '🥉'];

    return _scroll(
      onRefresh: () => ref.refresh(leaderboardProvider(_period).future),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final f in const [
                ('month', 'Ce mois-ci'),
                ('all', 'Général'),
              ])
                ChoiceChip(
                  label: Text(f.$2),
                  selected: _period == f.$1,
                  onSelected: (_) => setState(() => _period = f.$1),
                ),
            ],
          ),
          const SizedBox(height: 20),
          data.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('Erreur : $e'),
            data: (list) => list.isEmpty
                ? const EmptyBox(
                    icon: Icons.leaderboard_rounded,
                    text: 'Personne n\'a encore de points. Sois le premier !',
                  )
                : Column(
                    children: [
                      for (var i = 0; i < list.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: FadeSlideIn(
                            delay: Duration(milliseconds: 40 * i),
                            child: Card(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                                side: BorderSide(
                                  color: list[i].userId == myUserId
                                      ? AppColors.primary
                                      : Theme.of(context).dividerColor,
                                  width: list[i].userId == myUserId ? 1.6 : 1,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 40,
                                      child: list[i].place <= 3
                                          ? Text(
                                              medals[list[i].place - 1],
                                              style: const TextStyle(
                                                fontSize: 24,
                                              ),
                                            )
                                          : Text(
                                              '#${list[i].place}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                    ),
                                    UserAvatar(
                                      author: Author.fromMap({
                                        'full_name': list[i].name,
                                        'avatar_url': list[i].avatarUrl,
                                      }),
                                      radius: 18,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        list[i].userId == myUserId
                                            ? '${list[i].name} (toi)'
                                            : list[i].name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${list[i].points} pts',
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ======================= Défis =======================
class _ChallengesTab extends ConsumerWidget {
  const _ChallengesTab();

  Future<void> _submit(BuildContext context, WidgetRef ref, Challenge c) async {
    final v = await showFormDialog(
      context,
      title: c.title,
      intro: c.description,
      fields: const [
        Fld(
          'answer',
          'Ta réponse (texte ou lien de ton rendu)',
          lines: 4,
          required: true,
          minLength: 3,
          maxLength: 2000,
        ),
      ],
      submitLabel: 'Soumettre',
    );
    if (v == null || !context.mounted) return;
    await guard(context, () async {
      await submitChallenge(c.id, v['answer']!);
      ref.invalidate(mySubmissionsProvider);
      if (context.mounted) {
        msg(context, 'Réponse envoyée ✓ Les points arrivent après validation.');
      }
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(challengesProvider);
    final mine = ref.watch(mySubmissionsProvider).value ?? <String, String>{};
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return _scroll(
      onRefresh: () async {
        ref.invalidate(mySubmissionsProvider);
        await ref.refresh(challengesProvider.future);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const InfoCard(
            icon: Icons.emoji_events_rounded,
            title: 'Les défis',
            text: 'Relève les défis proposés par l\'équipe avant leur date limite. Une fois ta réponse validée, tu gagnes les points indiqués.',
          ),
          const SizedBox(height: 20),
          data.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('Erreur : $e'),
            data: (list) {
              final shown = list.where((c) => c.isActive).toList();
              if (shown.isEmpty) {
                return const EmptyBox(
                  icon: Icons.flag_outlined,
                  text: 'Aucun défi pour le moment. Reviens bientôt !',
                );
              }
              shown.sort((a, b) {
                if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
                return a.isOpen
                    ? a.endsAt.compareTo(b.endsAt)
                    : b.endsAt.compareTo(a.endsAt);
              });
              return Column(
                children: [
                  for (var i = 0; i < shown.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: FadeSlideIn(
                        delay: Duration(milliseconds: 60 * i),
                        child: Opacity(
                          opacity: shown[i].isOpen ? 1 : 0.65,
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      Pill(
                                        '+${shown[i].points} pts',
                                        icon: Icons.bolt_rounded,
                                      ),
                                      Pill(
                                        shown[i].isOpen
                                            ? 'Jusqu\'au ${formatDayTime(shown[i].endsAt)}'
                                            : 'Terminé',
                                        icon: Icons.timer_outlined,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    shown[i].title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  if (shown[i].description != null) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      shown[i].description!,
                                      style: TextStyle(
                                        color: muted,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 14),
                                  if (mine[shown[i].id] != null)
                                    StatusBadge(
                                      text: switch (mine[shown[i].id]) {
                                        'approved' =>
                                          '✓ Validé · +${shown[i].points} pts',
                                        'rejected' => 'Non validé',
                                        _ => 'En attente de validation',
                                      },
                                      color: switch (mine[shown[i].id]) {
                                        'approved' => Colors.green,
                                        'rejected' => Colors.red,
                                        _ => Colors.orange,
                                      },
                                    )
                                  else if (shown[i].isOpen)
                                    FilledButton.icon(
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(220, 46),
                                      ),
                                      onPressed: () =>
                                          _submit(context, ref, shown[i]),
                                      icon: const Icon(
                                        Icons.flag_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Relever le défi'),
                                    ),
                                ],
                              ),
                            ),
                          ),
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
