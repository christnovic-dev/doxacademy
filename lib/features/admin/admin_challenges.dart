import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../community/community_widgets.dart';
import '../engagement/engagement_data.dart';
import 'admin_widgets.dart';

const _challengeFields = [
  FieldSpec('title', 'Titre du défi', required: true),
  FieldSpec('description', 'Consigne', lines: 4),
  FieldSpec('points', 'Points à gagner', keyboard: TextInputType.number),
  FieldSpec('ends_at', 'Date limite', kind: FieldKind.datetime, required: true),
  FieldSpec('is_active', 'Visible par les membres', kind: FieldKind.toggle),
];

class AdminChallengesTab extends ConsumerWidget {
  const AdminChallengesTab({super.key});

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref, [
    Challenge? c,
  ]) async {
    final v = await showEditDialog(
      context,
      title: c == null ? 'Nouveau défi' : 'Modifier le défi',
      fields: _challengeFields,
      initial: c == null
          ? {
              'points': '20',
              'is_active': true,
              'ends_at': DateTime.now().add(const Duration(days: 7)),
            }
          : {
              'title': c.title,
              'description': c.description,
              'points': '${c.points}',
              'ends_at': c.endsAt,
              'is_active': c.isActive,
            },
    );
    if (v == null || !context.mounted) return;
    await guarded(context, () async {
      final pts = (int.tryParse(v['points'] as String) ?? 20).clamp(1, 500);
      await saveChallenge(c?.id, {
        'title': v['title'],
        'description': nn(v['description']),
        'points': pts,
        'ends_at': (v['ends_at'] as DateTime).toUtc().toIso8601String(),
        'is_active': v['is_active'],
      });
      ref.invalidate(challengesProvider);
    });
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Challenge c) async {
    if (!await confirmDelete(context, 'Supprimer « ${c.title} » ?')) return;
    if (!context.mounted) return;
    await guarded(context, () async {
      await deleteChallenge(c.id);
      ref.invalidate(challengesProvider);
      ref.invalidate(adminSubmissionsProvider);
    });
  }

  Future<void> _review(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> s,
    bool ok,
  ) async {
    await guarded(context, () async {
      await reviewChallenge(s['id'] as String, ok);
      ref.invalidate(adminSubmissionsProvider);
      if (context.mounted) {
        snack(
          context,
          ok ? 'Défi validé, points attribués ✓' : 'Réponse refusée',
        );
      }
    });
  }

  void _showAnswer(BuildContext context, String who, String answer) =>
      showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: Text('Réponse de $who'),
          content: SizedBox(width: 480, child: SelectableText(answer)),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
              onPressed: () => Navigator.pop(c),
              child: const Text('Fermer'),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subs = ref.watch(adminSubmissionsProvider);
    final challenges = ref.watch(challengesProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Réponses à valider',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 14),
              subs.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Erreur : $e'),
                data: (all) {
                  final pending = all
                      .where((s) => s['status'] == 'pending')
                      .toList();
                  final done = all
                      .where((s) => s['status'] != 'pending')
                      .take(10)
                      .toList();
                  if (all.isEmpty)
                    return const Text('Aucune réponse pour le moment.');
                  Widget tile(Map<String, dynamic> s) {
                    final who = (s['user'] as Map?)?['full_name'] ?? 'Membre';
                    final ch = s['challenge'] as Map?;
                    final status = s['status'] as String;
                    return AdminTile(
                      leading: const Icon(
                        Icons.flag_rounded,
                        color: AppColors.primary,
                      ),
                      title: '$who → ${ch?['title'] ?? ''}',
                      subtitle: s['answer'] as String,
                      onTap: () =>
                          _showAnswer(context, '$who', s['answer'] as String),
                      actions: status == 'pending'
                          ? [
                              actionIcon(
                                Icons.check_circle_rounded,
                                'Valider (+${ch?['points'] ?? 0} pts)',
                                () => _review(context, ref, s, true),
                                color: Colors.green,
                              ),
                              actionIcon(
                                Icons.cancel_rounded,
                                'Refuser',
                                () => _review(context, ref, s, false),
                                color: Colors.red,
                              ),
                            ]
                          : [
                              StatusBadge(
                                text: status == 'approved'
                                    ? 'Validé'
                                    : 'Refusé',
                                color: status == 'approved'
                                    ? Colors.green
                                    : Colors.red,
                              ),
                            ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (pending.isEmpty) const Text('Rien à valider.'),
                      for (final s in pending) tile(s),
                      if (done.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Dernières décisions',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        for (final s in done) tile(s),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Défis',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(190, 46),
                    ),
                    onPressed: () => _edit(context, ref),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Nouveau défi'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              challenges.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Erreur : $e'),
                data: (list) => list.isEmpty
                    ? const Text('Aucun défi. Crée le premier !')
                    : Column(
                        children: [
                          for (final c in list.reversed)
                            AdminTile(
                              leading: const Icon(
                                Icons.emoji_events_rounded,
                                color: AppColors.primary,
                              ),
                              title: c.title,
                              subtitle:
                                  '+${c.points} pts · ${c.isOpen ? 'jusqu\'au' : 'terminé le'} ${formatDayTime(c.endsAt)}${c.isActive ? '' : ' · masqué'}',
                              actions: [
                                actionIcon(
                                  Icons.edit_rounded,
                                  'Modifier',
                                  () => _edit(context, ref, c),
                                ),
                                actionIcon(
                                  Icons.delete_outline_rounded,
                                  'Supprimer',
                                  () => _delete(context, ref, c),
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
