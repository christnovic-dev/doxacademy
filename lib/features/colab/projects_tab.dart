import 'package:doxacademy/features/colab/colab_data.dart';
import 'package:doxacademy/features/colab/colab_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/animations.dart';
import '../community/community_data.dart';
import '../community/community_widgets.dart';

class ProjectsTab extends ConsumerStatefulWidget {
  const ProjectsTab({super.key});
  @override
  ConsumerState<ProjectsTab> createState() => _ProjectsTabState();
}

class _ProjectsTabState extends ConsumerState<ProjectsTab> {
  String _filter = 'open';

  Future<void> _new() async {
    final v = await showFormDialog(
      context,
      title: 'Proposer un projet',
      fields: const [
        Fld(
          'title',
          'Titre du projet',
          required: true,
          minLength: 5,
          maxLength: 150,
        ),
        Fld(
          'domain',
          'Domaine',
          hint: 'Ex. Application mobile, e-commerce, IA…',
          maxLength: 100,
        ),
        Fld(
          'description',
          'Décris ton projet',
          hint: 'L\'idée, l\'objectif, l\'avancement, ce que tu proposes aux partenaires…',
          lines: 5,
          required: true,
          minLength: 10,
        ),
        Fld(
          'roles',
          'Profils recherchés (séparés par des virgules)',
          hint: 'Développeur Flutter, Designer UI, Marketing',
        ),
      ],
    );
    if (v == null || !mounted) return;
    await guard(context, () async {
      final roles = (v['roles'] ?? '')
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .take(10)
          .toList();
      final id = await createProject(
        title: v['title']!,
        description: v['description']!,
        domain: blankToNull(v['domain']),
        roles: roles,
      );
      ref.invalidate(projectsProvider);
      if (mounted) context.go('/collab/projects/$id');
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(projectsProvider);
    return TabBody(
      subtitle: 'Tu as un projet ? Trouve les profils avec qui le réaliser, ou rejoins celui d\'un autre membre.',
      actionLabel: 'Proposer un projet',
      actionIcon: Icons.add_rounded,
      onAction: _new,
      onRefresh: () => ref.refresh(projectsProvider.future),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final f in const [
                ('open', 'Ouverts'),
                ('all', 'Tous'),
                ('mine', 'Mes projets'),
              ])
                ChoiceChip(
                  label: Text(f.$2),
                  selected: _filter == f.$1,
                  onSelected: (_) => setState(() => _filter = f.$1),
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
              final list = all.where((p) {
                if (_filter == 'open') return p.isOpen;
                if (_filter == 'mine') return p.ownerId == myUserId;
                return true;
              }).toList();
              if (list.isEmpty) {
                return const EmptyBox(
                  icon: Icons.groups_outlined,
                  text: 'Aucun projet ici pour le moment.',
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < list.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: FadeSlideIn(
                        delay: Duration(milliseconds: 60 * i),
                        child: HoverLift(child: _ProjectCard(p: list[i])),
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

class _ProjectCard extends StatelessWidget {
  final Project p;
  const _ProjectCard({required this.p});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.go('/collab/projects/${p.id}'),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              UserAvatar(author: p.author),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AuthorLine(author: p.author, date: p.createdAt),
                    const SizedBox(height: 8),
                    Text(
                      p.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      p.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: muted, height: 1.5),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        StatusBadge(
                          text: p.isOpen ? 'Ouvert' : 'Clôturé',
                          color: statusColor(p.isOpen ? 'open' : 'closed'),
                        ),
                        if (p.domain != null)
                          Pill(p.domain!, icon: Icons.category_rounded),
                        for (final r in p.roles)
                          Pill(r, icon: Icons.person_search_rounded),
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
