import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../courses/courses_data.dart';
import '../webinars/webinars_data.dart';
import 'admin_widgets.dart';

// ---------- Webinaires ----------
const _webinarFields = [
  FieldSpec('title', 'Titre', required: true),
  FieldSpec('description', 'Description', lines: 4),
  FieldSpec(
    'starts_at',
    'Date et heure de début',
    kind: FieldKind.datetime,
    required: true,
  ),
  FieldSpec('duration', 'Durée (minutes)', keyboard: TextInputType.number),
  FieldSpec('join_url', 'Lien pour rejoindre (Zoom, Meet…)'),
  FieldSpec('replay_url', 'Lien du replay (après l\'événement)'),
];

class AdminWebinarsTab extends ConsumerWidget {
  const AdminWebinarsTab({super.key});

  String _status(Webinar w) =>
      w.isLive ? 'En direct' : (w.isUpcoming ? 'À venir' : 'Terminé');

  Future<void> _edit(BuildContext context, WidgetRef ref, [Webinar? w]) async {
    final v = await showEditDialog(
      context,
      title: w == null ? 'Nouveau webinaire' : 'Modifier le webinaire',
      fields: _webinarFields,
      initial: w == null
          ? {'duration': '60'}
          : {
              'title': w.title,
              'description': w.description,
              'starts_at': w.startsAt,
              'duration': '${w.durationMinutes}',
              'join_url': w.joinUrl,
              'replay_url': w.replayUrl,
            },
    );
    if (v == null || !context.mounted) return;
    await guarded(context, () async {
      final data = <String, dynamic>{
        'title': v['title'],
        'description': nn(v['description']),
        'starts_at': (v['starts_at'] as DateTime).toUtc().toIso8601String(),
        'duration_minutes': int.tryParse(v['duration'] as String) ?? 60,
        'join_url': nn(v['join_url']),
        'replay_url': nn(v['replay_url']),
      };
      if (w == null) {
        await sb.from('webinars').insert(data);
      } else {
        await sb.from('webinars').update(data).eq('id', w.id);
      }
      ref.invalidate(webinarsProvider);
    });
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Webinar w) async {
    if (!await confirmDelete(context, 'Supprimer « ${w.title} » ?')) return;
    if (!context.mounted) return;
    await guarded(context, () async {
      await sb.from('webinars').delete().eq('id', w.id);
      ref.invalidate(webinarsProvider);
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(webinarsProvider);
    return AdminList(
      addLabel: 'Nouveau webinaire',
      onAdd: () => _edit(context, ref),
      child: data.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => Text('Erreur : $e'),
        data: (all) {
          final list = all.reversed.toList();
          if (list.isEmpty) return const Text('Aucun webinaire.');
          return Column(
            children: [
              for (final w in list)
                AdminTile(
                  leading: const Icon(
                    Icons.videocam_rounded,
                    color: AppColors.primary,
                  ),
                  title: w.title,
                  subtitle:
                      '${_status(w)} · ${formatDayTime(w.startsAt)} · ${w.durationMinutes} min',
                  actions: [
                    actionIcon(
                      Icons.edit_rounded,
                      'Modifier',
                      () => _edit(context, ref, w),
                    ),
                    actionIcon(
                      Icons.delete_outline_rounded,
                      'Supprimer',
                      () => _delete(context, ref, w),
                      color: Colors.red,
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

// ---------- Annonces ----------
const _announcementFields = [
  FieldSpec('title', 'Titre', required: true),
  FieldSpec('image_url', 'Affiche (image)', kind: FieldKind.image),
  FieldSpec('body', 'Message', lines: 5),
];

class AdminAnnouncementsTab extends ConsumerWidget {
  const AdminAnnouncementsTab({super.key});

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref, [
    Announcement? a,
  ]) async {
    final v = await showEditDialog(
      context,
      title: a == null ? 'Nouvelle annonce' : 'Modifier l\'annonce',
      fields: _announcementFields,
      initial: a == null
          ? {}
          : {'title': a.title, 'body': a.body, 'image_url': a.imageUrl},
    );
    if (v == null || !context.mounted) return;
    await guarded(context, () async {
      final data = <String, dynamic>{
        'title': v['title'],
        'body': nn(v['body']),
        'image_url': v['image_url'],
      };
      if (a == null) {
        await sb.from('announcements').insert(data);
      } else {
        await sb.from('announcements').update(data).eq('id', a.id);
      }
      ref.invalidate(announcementsProvider);
    });
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Announcement a,
  ) async {
    if (!await confirmDelete(context, 'Supprimer « ${a.title} » ?')) return;
    if (!context.mounted) return;
    await guarded(context, () async {
      await sb.from('announcements').delete().eq('id', a.id);
      ref.invalidate(announcementsProvider);
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(announcementsProvider);
    return AdminList(
      addLabel: 'Nouvelle annonce',
      onAdd: () => _edit(context, ref),
      child: data.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => Text('Erreur : $e'),
        data: (list) => list.isEmpty
            ? const Text('Aucune annonce.')
            : Column(
                children: [
                  for (final a in list)
                    AdminTile(
                      leading: a.imageUrl != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(
                                a.imageUrl!,
                                width: 48,
                                height: 48,
                                fit: BoxFit.cover,
                              ),
                            )
                          : const Icon(
                              Icons.campaign_rounded,
                              color: AppColors.primary,
                            ),
                      title: a.title,
                      subtitle: '${formatDay(a.createdAt)} · ${a.body ?? ''}',
                      actions: [
                        actionIcon(
                          Icons.edit_rounded,
                          'Modifier',
                          () => _edit(context, ref, a),
                        ),
                        actionIcon(
                          Icons.delete_outline_rounded,
                          'Supprimer',
                          () => _delete(context, ref, a),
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
