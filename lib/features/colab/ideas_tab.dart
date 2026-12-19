import 'package:doxacademy/features/colab/colab_data.dart';
import 'package:doxacademy/features/colab/colab_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/animations.dart';
import '../../core/theme.dart';
import '../community/community_data.dart';
import '../community/community_widgets.dart';

class IdeasTab extends ConsumerStatefulWidget {
  const IdeasTab({super.key});
  @override
  ConsumerState<IdeasTab> createState() => _IdeasTabState();
}

class _IdeasTabState extends ConsumerState<IdeasTab> {
  String _sort = 'top';

  Future<void> _new() async {
    final v = await showFormDialog(
      context,
      title: 'Proposer une idée',
      fields: const [
        Fld(
          'title',
          'Titre de l\'idée',
          required: true,
          minLength: 5,
          maxLength: 150,
        ),
        Fld('category', 'Catégorie', options: ideaCategories),
        Fld(
          'description',
          'Décris ton idée',
          hint: 'Le problème, la solution imaginée, ce que tu attends de la plateforme…',
          lines: 5,
          required: true,
          minLength: 10,
        ),
      ],
      submitLabel: 'Publier',
    );
    if (v == null || !mounted) return;
    await guard(context, () async {
      await createIdea(v['title']!, v['category']!, v['description']!);
      ref.invalidate(ideasProvider);
      if (mounted) msg(context, 'Idée publiée 🎉');
    });
  }

  Future<void> _vote(Idea i, bool voted) => guard(context, () async {
    await toggleVote(i.id, voted);
    ref.invalidate(ideasProvider);
    ref.invalidate(myVotesProvider);
  });

  Future<void> _delete(Idea i) async {
    if (!await askConfirm(
      context,
      'Supprimer cette idée ?',
      confirm: 'Supprimer',
      danger: true,
    )) {
      return;
    }
    if (!mounted) return;
    await guard(context, () async {
      await deleteIdea(i.id);
      ref.invalidate(ideasProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(ideasProvider);
    final voted = ref.watch(myVotesProvider).value ?? <String>{};
    final isAdmin = ref.watch(isAdminProvider).value ?? false;

    return TabBody(
      subtitle: 'Propose une idée de projet ou d\'amélioration, et vote pour celles des autres. Les plus soutenues passent en priorité.',
      actionLabel: 'Proposer une idée',
      actionIcon: Icons.lightbulb_outline_rounded,
      onAction: _new,
      onRefresh: () async {
        ref.invalidate(myVotesProvider);
        await ref.refresh(ideasProvider.future);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final f in const [
                ('top', 'Populaires'),
                ('new', 'Récentes'),
              ])
                ChoiceChip(
                  label: Text(f.$2),
                  selected: _sort == f.$1,
                  onSelected: (_) => setState(() => _sort = f.$1),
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
            data: (all) {
              if (all.isEmpty) {
                return const EmptyBox(
                  icon: Icons.lightbulb_outline_rounded,
                  text: 'Aucune idée pour le moment. Lance-toi !',
                );
              }
              final list = [...all];
              if (_sort == 'top') {
                list.sort(
                  (a, b) => b.votes != a.votes
                      ? b.votes.compareTo(a.votes)
                      : b.createdAt.compareTo(a.createdAt),
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < list.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: FadeSlideIn(
                        delay: Duration(milliseconds: 60 * i),
                        child: _IdeaCard(
                          idea: list[i],
                          voted: voted.contains(list[i].id),
                          canDelete: list[i].authorId == myUserId || isAdmin,
                          onVote: () =>
                              _vote(list[i], voted.contains(list[i].id)),
                          onDelete: () => _delete(list[i]),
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

class _IdeaCard extends StatelessWidget {
  final Idea idea;
  final bool voted, canDelete;
  final VoidCallback onVote, onDelete;
  const _IdeaCard({
    required this.idea,
    required this.voted,
    required this.canDelete,
    required this.onVote,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final fg = voted ? Colors.white : AppColors.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onVote,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 56,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: voted
                      ? AppColors.primary
                      : AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.arrow_upward_rounded, size: 20, color: fg),
                    const SizedBox(height: 2),
                    Text(
                      '${idea.votes}',
                      style: TextStyle(fontWeight: FontWeight.w800, color: fg),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: AuthorLine(
                          author: idea.author,
                          date: idea.createdAt,
                        ),
                      ),
                      if (canDelete)
                        IconButton(
                          tooltip: 'Supprimer',
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                          ),
                          onPressed: onDelete,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    idea.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    idea.description,
                    style: TextStyle(color: muted, height: 1.5),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Pill(
                        ideaCategories[idea.category] ?? idea.category,
                        icon: Icons.label_outline_rounded,
                      ),
                      StatusBadge(
                        text: ideaStatuses[idea.status] ?? idea.status,
                        color: statusColor(idea.status),
                      ),
                    ],
                  ),
                  if (idea.adminFeedback != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Retour de l\'équipe',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            idea.adminFeedback!,
                            style: const TextStyle(height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
