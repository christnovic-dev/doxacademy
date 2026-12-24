import 'package:doxacademy/features/colab/colab_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../career/career_data.dart';
import '../community/community_widgets.dart';
import 'admin_widgets.dart';

class AdminJobsTab extends ConsumerWidget {
  const AdminJobsTab({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, [Job? j]) async {
    final v = await showFormDialog(
      context,
      title: j == null ? 'Nouvelle offre' : 'Modifier l\'offre',
      fields: [
        const Fld(
          'title',
          'Intitulé du poste',
          required: true,
          minLength: 3,
          maxLength: 150,
        ),
        const Fld(
          'company',
          'Entreprise / organisation',
          required: true,
          minLength: 2,
          maxLength: 120,
        ),
        const Fld('kind', 'Type', options: jobKinds),
        const Fld('location', 'Lieu', hint: 'Ex. Tunis, Sfax…', maxLength: 100),
        const Fld(
          'remote',
          'Télétravail possible',
          options: {'0': 'Non', '1': 'Oui'},
        ),
        const Fld(
          'description',
          'Description du poste',
          lines: 6,
          required: true,
          minLength: 10,
          maxLength: 5000,
        ),
        const Fld(
          'members_only',
          'Candidature réservée aux membres (carte valide)',
          options: {'0': 'Non', '1': 'Oui'},
        ),
        Fld(
          'deadline',
          'Clôture des candidatures',
          options: {
            if (j != null) 'keep': 'Inchangée',
            'none': 'Sans date limite',
            '7': 'Dans 7 jours',
            '14': 'Dans 14 jours',
            '30': 'Dans 30 jours',
            '60': 'Dans 60 jours',
          },
        ),
        const Fld(
          'active',
          'Visibilité',
          options: {'1': 'Visible', '0': 'Masquée'},
        ),
      ],
      initial: j == null
          ? const {'deadline': '30'}
          : {
              'title': j.title,
              'company': j.company,
              'kind': j.kind,
              'location': j.location ?? '',
              'remote': j.remote ? '1' : '0',
              'description': j.description,
              'members_only': j.membersOnly ? '1' : '0',
              'deadline': 'keep',
              'active': j.isActive ? '1' : '0',
            },
      submitLabel: 'Enregistrer',
    );
    if (v == null || !context.mounted) return;
    await guarded(context, () async {
      final data = <String, dynamic>{
        'title': v['title'],
        'company': v['company'],
        'kind': v['kind'],
        'location': nn(v['location']),
        'remote': v['remote'] == '1',
        'description': v['description'],
        'members_only': v['members_only'] == '1',
        'is_active': v['active'] == '1',
      };
      final d = v['deadline']!;
      if (d == 'none') {
        data['deadline'] = null;
      } else if (d != 'keep') {
        data['deadline'] = DateTime.now()
            .add(Duration(days: int.parse(d)))
            .toUtc()
            .toIso8601String();
      }
      await saveJob(j?.id, data);
      ref.invalidate(jobsProvider);
    });
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Job j) async {
    if (!await confirmDelete(context, 'Supprimer « ${j.title} » ?')) return;
    if (!context.mounted) return;
    await guarded(context, () async {
      await deleteJob(j.id);
      ref.invalidate(jobsProvider);
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(jobsProvider);
    return AdminList(
      addLabel: 'Nouvelle offre',
      onAdd: () => _edit(context, ref),
      child: data.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => Text('Erreur : $e'),
        data: (list) => list.isEmpty
            ? const Text('Aucune offre. Publie la première !')
            : Column(
                children: [
                  for (final j in list)
                    AdminTile(
                      leading: const Icon(
                        Icons.work_rounded,
                        color: AppColors.primary,
                      ),
                      title: '${j.title} · ${j.company}',
                      subtitle:
                          '${jobKinds[j.kind]} · ${j.applicants} candidature(s) · ${!j.isActive ? 'masquée' : (j.isOpen ? 'ouverte' : 'clôturée')}${j.deadline != null ? ' · limite ${formatDay(j.deadline!)}' : ''}',
                      onTap: () => showDialog(
                        context: context,
                        builder: (_) => _AppsDialog(job: j),
                      ),
                      actions: [
                        actionIcon(
                          Icons.people_alt_rounded,
                          'Candidatures',
                          () => showDialog(
                            context: context,
                            builder: (_) => _AppsDialog(job: j),
                          ),
                        ),
                        actionIcon(
                          Icons.edit_rounded,
                          'Modifier',
                          () => _edit(context, ref, j),
                        ),
                        actionIcon(
                          Icons.delete_outline_rounded,
                          'Supprimer',
                          () => _delete(context, ref, j),
                          color: Colors.red,
                        ),
                      ],
                    ),
                ],
              ),
      ),
    );
  }
}

class _AppsDialog extends ConsumerWidget {
  final Job job;
  const _AppsDialog({required this.job});

  Future<void> _set(
    BuildContext context,
    WidgetRef ref,
    String id,
    String status,
  ) async {
    await guarded(context, () async {
      await setJobAppStatus(id, status);
      ref.invalidate(adminJobAppsProvider(job.id));
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(adminJobAppsProvider(job.id));
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return AlertDialog(
      title: Text('Candidatures · ${job.title}'),
      content: SizedBox(
        width: 560,
        child: data.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('Erreur : $e'),
          data: (list) => list.isEmpty
              ? const Text('Aucune candidature pour le moment.')
              : SingleChildScrollView(
                  child: Column(
                    children: [
                      for (final a in list)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${(a['applicant'] as Map?)?['full_name'] ?? 'Membre'}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15.5,
                                          ),
                                        ),
                                      ),
                                      StatusBadge(
                                        text:
                                            jobAppStatuses[a['status']] ??
                                            '${a['status']}',
                                        color: jobStatusColor('${a['status']}'),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  SelectableText(
                                    '${a['message']}',
                                    style: const TextStyle(height: 1.5),
                                  ),
                                  const SizedBox(height: 8),
                                  SelectableText(
                                    'Contact : ${a['contact']}',
                                    style: TextStyle(color: muted),
                                  ),
                                  if (a['cv_url'] != null) ...[
                                    const SizedBox(height: 4),
                                    InkWell(
                                      onTap: () => launchUrl(
                                        Uri.parse('${a['cv_url']}'),
                                        webOnlyWindowName: '_blank',
                                      ),
                                      child: const Text(
                                        'Ouvrir le CV',
                                        style: TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      FilledButton(
                                        style: FilledButton.styleFrom(
                                          minimumSize: const Size(150, 40),
                                        ),
                                        onPressed: () => _set(
                                          context,
                                          ref,
                                          a['id'] as String,
                                          'shortlisted',
                                        ),
                                        child: const Text('Présélectionner'),
                                      ),
                                      OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: const Size(110, 40),
                                        ),
                                        onPressed: () => _set(
                                          context,
                                          ref,
                                          a['id'] as String,
                                          'rejected',
                                        ),
                                        child: const Text('Refuser'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
      ),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
          onPressed: () => Navigator.pop(context),
          child: const Text('Fermer'),
        ),
      ],
    );
  }
}
