import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../community/community_widgets.dart';
import '../courses/courses_data.dart';
import 'admin_data.dart';
import 'admin_widgets.dart';

const lessonFields = [
  FieldSpec('title', 'Titre de la leçon', required: true),
  FieldSpec('video_url', 'Lien de la vidéo (YouTube, Vimeo…)'),
  FieldSpec('content', 'Texte / description', lines: 5),
  FieldSpec(
    'is_free_preview',
    'Aperçu gratuit (visible sans inscription)',
    kind: FieldKind.toggle,
  ),
];

const courseFields = [
  FieldSpec('title', 'Titre', required: true),
  FieldSpec('description', 'Description', lines: 4),
  FieldSpec(
    'cover_url',
    'Image de couverture / affiche',
    kind: FieldKind.image,
  ),
  FieldSpec('price', 'Prix (0 = gratuit)', keyboard: TextInputType.number),
  FieldSpec('currency', 'Devise (ex. USD, EUR, TND)'),
  FieldSpec(
    'is_live',
    'Formation en direct (Google Meet)',
    kind: FieldKind.toggle,
  ),
  FieldSpec('schedule_text', 'Horaires (ex. Lundi et mercredi, 18h-20h)'),
  FieldSpec('meet_url', 'Lien Google Meet (réservé aux inscrits)'),
  FieldSpec(
    'is_published',
    'Publiée (visible par les membres)',
    kind: FieldKind.toggle,
  ),
];

Future<void> editCourse(BuildContext context, WidgetRef ref, [Json? c]) async {
  String? meet;
  if (c != null) {
    final p = await sb
        .from('course_private')
        .select('meet_url')
        .eq('course_id', c['id'])
        .maybeSingle();
    meet = p?['meet_url'] as String?;
  }
  if (!context.mounted) return;

  final v = await showEditDialog(
    context,
    title: c == null ? 'Nouvelle formation' : 'Modifier la formation',
    fields: courseFields,
    initial: c == null
        ? {'price': '0', 'currency': 'USD'}
        : {
            'title': c['title'],
            'description': c['description'],
            'cover_url': c['cover_url'],
            'price': centsToPrice(c['price_cents']),
            'currency': c['currency'],
            'is_live': c['is_live'],
            'schedule_text': c['schedule_text'],
            'meet_url': meet,
            'is_published': c['is_published'],
          },
  );
  if (v == null || !context.mounted) return;

  await guarded(context, () async {
    final cur = (v['currency'] as String).trim();
    final data = <String, dynamic>{
      'title': v['title'],
      'description': nn(v['description']),
      'cover_url': v['cover_url'],
      'price_cents': priceToCents(v['price'] as String),
      'currency': cur.isEmpty ? 'USD' : cur.toUpperCase(),
      'is_live': v['is_live'],
      'schedule_text': nn(v['schedule_text']),
      'is_published': v['is_published'],
    };

    final String id;
    if (c == null) {
      final row = await sb.from('courses').insert(data).select('id').single();
      id = row['id'] as String;
    } else {
      await sb.from('courses').update(data).eq('id', c['id']);
      id = c['id'] as String;
      ref.invalidate(adminCourseProvider(id));
      ref.invalidate(courseProvider(id));
    }

    final meetUrl = nn(v['meet_url']);
    if (meetUrl == null) {
      await sb.from('course_private').delete().eq('course_id', id);
    } else {
      await sb.from('course_private').upsert({
        'course_id': id,
        'meet_url': meetUrl,
      });
    }
    ref.invalidate(meetUrlProvider(id));
    ref.invalidate(adminCoursesProvider);
    ref.invalidate(coursesProvider);
  });
}

Future<void> deleteCourse(BuildContext context, WidgetRef ref, Json c) async {
  if (!await confirmDelete(context, 'Supprimer « ${c['title']} » ?')) return;
  if (!context.mounted) return;
  await guarded(context, () async {
    await sb.from('courses').delete().eq('id', c['id']);
    ref.invalidate(adminCoursesProvider);
    ref.invalidate(coursesProvider);
  });
}

// ---------- Onglet : liste des formations ----------
class AdminCoursesTab extends ConsumerWidget {
  const AdminCoursesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(adminCoursesProvider);
    return AdminList(
      addLabel: 'Nouvelle formation',
      onAdd: () => editCourse(context, ref),
      child: data.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => Text('Erreur : $e'),
        data: (list) => list.isEmpty
            ? const Text('Aucune formation. Crée la première !')
            : Column(
                children: [
                  for (final c in list)
                    AdminTile(
                      leading: const Icon(
                        Icons.school_rounded,
                        color: AppColors.primary,
                      ),
                      title: c['title'],
                      subtitle:
                          '${c['is_published'] == true ? 'Publiée' : 'Brouillon'} · ${Course.fromMap(c).priceLabel}',
                      onTap: () => context.go('/admin/courses/${c['id']}'),
                      actions: [
                        actionIcon(
                          Icons.edit_rounded,
                          'Modifier',
                          () => editCourse(context, ref, c),
                        ),
                        actionIcon(
                          Icons.delete_outline_rounded,
                          'Supprimer',
                          () => deleteCourse(context, ref, c),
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

// ---------- Page : éditeur d'une formation (leçons) ----------
class AdminCoursePage extends ConsumerWidget {
  final String courseId;
  const AdminCoursePage({super.key, required this.courseId});

  void _refresh(WidgetRef ref) {
    ref.invalidate(adminLessonsProvider(courseId));
    ref.invalidate(outlineProvider(courseId));
  }

  Future<void> _editLesson(
    BuildContext context,
    WidgetRef ref,
    List<Json> all, [
    Json? l,
  ]) async {
    final v = await showEditDialog(
      context,
      title: l == null ? 'Nouvelle leçon' : 'Modifier la leçon',
      fields: lessonFields,
      initial: l == null
          ? {}
          : {
              'title': l['title'],
              'video_url': l['video_url'],
              'content': l['content'],
              'is_free_preview': l['is_free_preview'],
            },
    );
    if (v == null || !context.mounted) return;
    await guarded(context, () async {
      final data = <String, dynamic>{
        'title': v['title'],
        'video_url': nn(toEmbedUrl(v['video_url'] as String)),
        'content': nn(v['content']),
        'is_free_preview': v['is_free_preview'],
      };
      if (l == null) {
        final last = all.isEmpty
            ? 0
            : all
                  .map((x) => x['position'] as int)
                  .reduce((a, b) => a > b ? a : b);
        await sb.from('lessons').insert({
          ...data,
          'course_id': courseId,
          'position': last + 1,
        });
      } else {
        await sb.from('lessons').update(data).eq('id', l['id']);
        ref.invalidate(lessonProvider(l['id']));
      }
      _refresh(ref);
    });
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Json l) async {
    if (!await confirmDelete(context, 'Supprimer « ${l['title']} » ?')) return;
    if (!context.mounted) return;
    await guarded(context, () async {
      await sb.from('lessons').delete().eq('id', l['id']);
      _refresh(ref);
    });
  }

  Future<void> _move(
    BuildContext context,
    WidgetRef ref,
    List<Json> all,
    int from,
    int to,
  ) async {
    await guarded(context, () async {
      final list = [...all];
      final item = list.removeAt(from);
      list.insert(to, item);
      await Future.wait([
        for (var k = 0; k < list.length; k++)
          sb
              .from('lessons')
              .update({'position': k + 1})
              .eq('id', list[k]['id']),
      ]);
      _refresh(ref);
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final course = ref.watch(adminCourseProvider(courseId));
    final lessons = ref.watch(adminLessonsProvider(courseId));

    return AdminGuard(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextButton.icon(
                  onPressed: () => context.go('/admin'),
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: const Text('Espace admin'),
                ),
                const SizedBox(height: 8),
                course.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('Erreur : $e'),
                  data: (c) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c['title'],
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          StatusBadge(
                            text: c['is_published'] == true
                                ? 'Publiée'
                                : 'Brouillon',
                            color: c['is_published'] == true
                                ? Colors.green
                                : Colors.orange,
                          ),
                          StatusBadge(
                            text: Course.fromMap(c).priceLabel,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(260, 46),
                        ),
                        onPressed: () => editCourse(context, ref, c),
                        icon: const Icon(Icons.edit_rounded, size: 18),
                        label: const Text('Modifier les infos / publier'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                lessons.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('Erreur : $e'),
                  data: (all) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Leçons (${all.length})',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(190, 46),
                            ),
                            onPressed: () => _editLesson(context, ref, all),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Ajouter une leçon'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (all.isEmpty)
                        const Text('Aucune leçon pour le moment.'),
                      for (var i = 0; i < all.length; i++)
                        AdminTile(
                          leading: CircleAvatar(
                            radius: 16,
                            backgroundColor: AppColors.primary.withValues(
                              alpha: 0.12,
                            ),
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          title: all[i]['title'],
                          subtitle:
                              '${(all[i]['video_url'] as String?)?.isNotEmpty == true ? 'Vidéo' : 'Sans vidéo'}${all[i]['is_free_preview'] == true ? ' · Aperçu gratuit' : ''}',
                          actions: [
                            if (i > 0)
                              actionIcon(
                                Icons.arrow_upward_rounded,
                                'Monter',
                                () => _move(context, ref, all, i, i - 1),
                              ),
                            if (i < all.length - 1)
                              actionIcon(
                                Icons.arrow_downward_rounded,
                                'Descendre',
                                () => _move(context, ref, all, i, i + 1),
                              ),
                            actionIcon(
                              Icons.edit_rounded,
                              'Modifier',
                              () => _editLesson(context, ref, all, all[i]),
                            ),
                            actionIcon(
                              Icons.delete_outline_rounded,
                              'Supprimer',
                              () => _delete(context, ref, all[i]),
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
      ),
    );
  }
}
