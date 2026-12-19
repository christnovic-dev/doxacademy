import 'package:doxacademy/features/colab/colab_data.dart';
import 'package:doxacademy/features/colab/colab_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../community/community_widgets.dart';
import 'admin_widgets.dart';

class AdminCollabTab extends ConsumerWidget {
  const AdminCollabTab({super.key});

  Future<void> _reviewMentor(
    BuildContext context,
    WidgetRef ref,
    MentorRequest r,
  ) async {
    final v = await showFormDialog(
      context,
      title: 'Demande de ${r.author.name}',
      intro:
          '${mentorKinds[r.kind]} · ${r.domain ?? 'domaine non précisé'}\n\n${r.title}\n\n${r.description}',
      fields: const [
        Fld('status', 'Statut', options: mentorStatuses),
        Fld('note', 'Réponse visible par le membre', lines: 4),
      ],
      initial: {'status': r.status, 'note': r.adminNote ?? ''},
      submitLabel: 'Enregistrer',
    );
    if (v == null || !context.mounted) return;
    await guard(context, () async {
      await reviewMentorRequest(r.id, v['status']!, blankToNull(v['note']));
      ref.invalidate(adminMentorRequestsProvider);
      ref.invalidate(myMentorRequestsProvider);
    });
  }

  Future<void> _reviewIdea(BuildContext context, WidgetRef ref, Idea i) async {
    final v = await showFormDialog(
      context,
      title: 'Idée de ${i.author.name}',
      intro: '${i.title}\n\n${i.description}',
      fields: const [
        Fld('status', 'Statut', options: ideaStatuses),
        Fld('feedback', 'Retour visible par tous les membres', lines: 4),
      ],
      initial: {'status': i.status, 'feedback': i.adminFeedback ?? ''},
      submitLabel: 'Enregistrer',
    );
    if (v == null || !context.mounted) return;
    await guard(context, () async {
      await reviewIdea(i.id, v['status']!, blankToNull(v['feedback']));
      ref.invalidate(ideasProvider);
    });
  }

  Future<void> _deleteProject(
    BuildContext context,
    WidgetRef ref,
    Project p,
  ) async {
    if (!await confirmDelete(context, 'Supprimer « ${p.title} » ?')) return;
    if (!context.mounted) return;
    await guard(context, () async {
      await deleteProject(p.id);
      ref.invalidate(projectsProvider);
    });
  }

  Widget _title(BuildContext context, String t) =>
      Text(t, style: Theme.of(context).textTheme.titleLarge);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mentors = ref.watch(adminMentorRequestsProvider);
    final ideas = ref.watch(ideasProvider);
    final projects = ref.watch(projectsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _title(context, 'Demandes de mentorat'),
              const SizedBox(height: 14),
              mentors.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Erreur : $e'),
                data: (list) => list.isEmpty
                    ? const Text('Aucune demande.')
                    : Column(
                        children: [
                          for (final r in list)
                            AdminTile(
                              leading: const Icon(
                                Icons.school_rounded,
                                color: AppColors.primary,
                              ),
                              title:
                                  '${r.author.name} · ${mentorKinds[r.kind]}',
                              subtitle: r.title,
                              onTap: () => _reviewMentor(context, ref, r),
                              actions: [
                                StatusBadge(
                                  text: mentorStatuses[r.status] ?? r.status,
                                  color: statusColor(r.status),
                                ),
                                actionIcon(
                                  Icons.edit_rounded,
                                  'Traiter',
                                  () => _reviewMentor(context, ref, r),
                                ),
                              ],
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 28),
              _title(context, 'Boîte à idées'),
              const SizedBox(height: 14),
              ideas.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Erreur : $e'),
                data: (list) => list.isEmpty
                    ? const Text('Aucune idée.')
                    : Column(
                        children: [
                          for (final i in list)
                            AdminTile(
                              leading: const Icon(
                                Icons.lightbulb_rounded,
                                color: AppColors.primary,
                              ),
                              title: i.title,
                              subtitle:
                                  '${i.author.name} · ${i.votes} vote(s) · ${ideaCategories[i.category]}',
                              onTap: () => _reviewIdea(context, ref, i),
                              actions: [
                                StatusBadge(
                                  text: ideaStatuses[i.status] ?? i.status,
                                  color: statusColor(i.status),
                                ),
                                actionIcon(
                                  Icons.edit_rounded,
                                  'Traiter',
                                  () => _reviewIdea(context, ref, i),
                                ),
                              ],
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 28),
              _title(context, 'Projets des membres'),
              const SizedBox(height: 14),
              projects.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Erreur : $e'),
                data: (list) => list.isEmpty
                    ? const Text('Aucun projet.')
                    : Column(
                        children: [
                          for (final p in list)
                            AdminTile(
                              leading: const Icon(
                                Icons.groups_rounded,
                                color: AppColors.primary,
                              ),
                              title: p.title,
                              subtitle:
                                  '${p.author.name} · ${p.isOpen ? 'Ouvert' : 'Clôturé'}',
                              onTap: () =>
                                  context.go('/collab/projects/${p.id}'),
                              actions: [
                                actionIcon(
                                  Icons.delete_outline_rounded,
                                  'Supprimer',
                                  () => _deleteProject(context, ref, p),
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
