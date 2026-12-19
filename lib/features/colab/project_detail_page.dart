import 'package:doxacademy/features/colab/colab_data.dart';
import 'package:doxacademy/features/colab/colab_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../community/community_data.dart';
import '../community/community_widgets.dart';

class ProjectDetailPage extends ConsumerWidget {
  final String projectId;
  const ProjectDetailPage({super.key, required this.projectId});

  void _refresh(WidgetRef ref) {
    ref.invalidate(projectProvider(projectId));
    ref.invalidate(projectAppsProvider(projectId));
    ref.invalidate(projectsProvider);
  }

  Future<void> _apply(BuildContext context, WidgetRef ref) async {
    final v = await showFormDialog(
      context,
      title: 'Je veux participer',
      intro: 'Présente-toi : ton profil et ce que tu peux apporter. Ton contact n\'est visible que par le porteur du projet.',
      fields: const [
        Fld('message', 'Ton message', lines: 4, required: true, minLength: 5),
        Fld(
          'contact',
          'Comment te contacter ?',
          hint: 'WhatsApp, email, LinkedIn…',
          required: true,
          minLength: 3,
          maxLength: 200,
        ),
      ],
      submitLabel: 'Envoyer ma candidature',
    );
    if (v == null || !context.mounted) return;
    await guard(context, () async {
      await applyToProject(projectId, v['message']!, v['contact']!);
      _refresh(ref);
      if (context.mounted) msg(context, 'Candidature envoyée ✓');
    });
  }

  Future<void> _withdraw(
    BuildContext context,
    WidgetRef ref,
    ProjectApp a,
  ) async {
    if (!await askConfirm(
      context,
      'Retirer ta candidature ?',
      confirm: 'Retirer',
      danger: true,
    )) {
      return;
    }
    if (!context.mounted) return;
    await guard(context, () async {
      await withdrawApplication(a.id);
      _refresh(ref);
    });
  }

  Future<void> _decide(
    BuildContext context,
    WidgetRef ref,
    ProjectApp a,
    String status,
  ) async {
    await guard(context, () async {
      await setApplicationStatus(a.id, status);
      _refresh(ref);
      if (context.mounted) {
        msg(
          context,
          status == 'accepted'
              ? 'Candidature acceptée ✓'
              : 'Candidature refusée',
        );
      }
    });
  }

  Future<void> _toggleStatus(
    BuildContext context,
    WidgetRef ref,
    Project p,
  ) async {
    await guard(context, () async {
      await setProjectStatus(p.id, p.isOpen ? 'closed' : 'open');
      _refresh(ref);
    });
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Project p) async {
    if (!await askConfirm(
      context,
      'Supprimer ce projet ?',
      confirm: 'Supprimer',
      danger: true,
    )) {
      return;
    }
    if (!context.mounted) return;
    await guard(context, () async {
      await deleteProject(p.id);
      ref.invalidate(projectsProvider);
      if (context.mounted) context.go('/collab?tab=1');
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectA = ref.watch(projectProvider(projectId));
    final apps = ref.watch(projectAppsProvider(projectId)).value ?? [];
    final isAdmin = ref.watch(isAdminProvider).value ?? false;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return projectA.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Projet introuvable.'),
            TextButton(
              onPressed: () => context.go('/collab?tab=1'),
              child: const Text('Retour'),
            ),
          ],
        ),
      ),
      data: (p) {
        final mine = p.ownerId == myUserId;
        final canSeeAll = mine || isAdmin;
        final myApp = apps.where((a) => a.userId == myUserId).firstOrNull;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextButton.icon(
                    onPressed: () => context.go('/collab?tab=1'),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Projets'),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              UserAvatar(author: p.author),
                              const SizedBox(width: 14),
                              Expanded(
                                child: AuthorLine(
                                  author: p.author,
                                  date: p.createdAt,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              StatusBadge(
                                text: p.isOpen ? 'Ouvert' : 'Clôturé',
                                color: statusColor(
                                  p.isOpen ? 'open' : 'closed',
                                ),
                              ),
                              if (p.domain != null)
                                Pill(p.domain!, icon: Icons.category_rounded),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            p.title,
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 12),
                          SelectableText(
                            p.description,
                            style: const TextStyle(fontSize: 16, height: 1.6),
                          ),
                          if (p.roles.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            Text(
                              'Profils recherchés',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final r in p.roles)
                                  Pill(r, icon: Icons.person_search_rounded),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ----- Actions -----
                  if (mine || isAdmin)
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        if (mine)
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(220, 46),
                            ),
                            onPressed: () => _toggleStatus(context, ref, p),
                            icon: Icon(
                              p.isOpen
                                  ? Icons.lock_outline_rounded
                                  : Icons.lock_open_rounded,
                              size: 18,
                            ),
                            label: Text(
                              p.isOpen
                                  ? 'Clôturer le projet'
                                  : 'Rouvrir le projet',
                            ),
                          ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(180, 46),
                            foregroundColor: Colors.red,
                          ),
                          onPressed: () => _delete(context, ref, p),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                          ),
                          label: const Text('Supprimer'),
                        ),
                      ],
                    )
                  else if (myApp == null)
                    (p.isOpen
                        ? SizedBox(
                            width: 320,
                            child: FilledButton.icon(
                              onPressed: () => _apply(context, ref),
                              icon: const Icon(Icons.handshake_rounded),
                              label: const Text('Je veux participer'),
                            ),
                          )
                        : Text(
                            'Ce projet est clôturé.',
                            style: TextStyle(color: muted),
                          ))
                  else
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusBadge(
                          text:
                              'Ta candidature : ${appStatuses[myApp.status] ?? myApp.status}',
                          color: statusColor(myApp.status),
                        ),
                        if (myApp.status == 'accepted')
                          Text(
                            'Le porteur du projet va te contacter.',
                            style: TextStyle(color: muted),
                          ),
                        if (myApp.status == 'pending')
                          TextButton(
                            onPressed: () => _withdraw(context, ref, myApp),
                            child: const Text('Retirer ma candidature'),
                          ),
                      ],
                    ),

                  // ----- Candidatures (porteur / admin) -----
                  if (canSeeAll) ...[
                    const SizedBox(height: 32),
                    Text(
                      'Candidatures (${apps.length})',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 14),
                    if (apps.isEmpty)
                      Text(
                        'Aucune candidature pour le moment.',
                        style: TextStyle(color: muted),
                      ),
                    for (final a in apps)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    UserAvatar(author: a.author, radius: 17),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: AuthorLine(
                                        author: a.author,
                                        date: a.createdAt,
                                      ),
                                    ),
                                    StatusBadge(
                                      text: appStatuses[a.status] ?? a.status,
                                      color: statusColor(a.status),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                SelectableText(
                                  a.message,
                                  style: const TextStyle(height: 1.5),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.contact_phone_outlined,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: SelectableText(
                                        a.contact,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (mine && a.status == 'pending') ...[
                                  const SizedBox(height: 14),
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 10,
                                    children: [
                                      FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          minimumSize: const Size(150, 44),
                                        ),
                                        onPressed: () => _decide(
                                          context,
                                          ref,
                                          a,
                                          'accepted',
                                        ),
                                        icon: const Icon(
                                          Icons.check_rounded,
                                          size: 18,
                                        ),
                                        label: const Text('Accepter'),
                                      ),
                                      OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: const Size(150, 44),
                                        ),
                                        onPressed: () => _decide(
                                          context,
                                          ref,
                                          a,
                                          'rejected',
                                        ),
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          size: 18,
                                        ),
                                        label: const Text('Refuser'),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
