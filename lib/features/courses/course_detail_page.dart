import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme.dart';
import 'courses_data.dart';

class CourseDetailPage extends ConsumerWidget {
  final String courseId;
  const CourseDetailPage({super.key, required this.courseId});

  void _snack(BuildContext c, String m) =>
      ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _enroll(BuildContext context, WidgetRef ref) async {
    try {
      await sb.rpc('enroll_free', params: {'p_course_id': courseId});
      ref.invalidate(enrolledIdsProvider);
      if (context.mounted) _snack(context, 'Inscription réussie 🎉');
    } on PostgrestException catch (e) {
      if (context.mounted) _snack(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courseA = ref.watch(courseProvider(courseId));
    final outline = ref.watch(outlineProvider(courseId)).value ?? [];
    final enrolled = (ref.watch(enrolledIdsProvider).value ?? {}).contains(
      courseId,
    );
    final done = ref.watch(completedProvider).value ?? <String>{};
    final scheme = Theme.of(context).colorScheme;

    return courseA.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Erreur : $e')),
      data: (course) {
        final doneCount = outline.where((l) => done.contains(l.id)).length;
        final progress = outline.isEmpty ? 0.0 : doneCount / outline.length;

        Widget action;
        if (enrolled && outline.isNotEmpty) {
          final next = outline.firstWhere(
            (l) => !done.contains(l.id),
            orElse: () => outline.first,
          );
          action = FilledButton.icon(
            onPressed: () =>
                context.go('/courses/$courseId/lessons/${next.id}'),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(doneCount == 0 ? 'Commencer' : 'Continuer'),
          );
        } else if (course.isFree) {
          action = FilledButton(
            onPressed: () => _enroll(context, ref),
            child: const Text('S\'inscrire gratuitement'),
          );
        } else {
          action = FilledButton(
            onPressed: () =>
                _snack(context, 'Le paiement arrive à la prochaine étape 🙂'),
            child: Text('Acheter · ${course.priceLabel}'),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextButton.icon(
                    onPressed: () => context.go('/courses'),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Formations'),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    height: 200,
                    decoration: BoxDecoration(
                      gradient: AppColors.gradient,
                      borderRadius: BorderRadius.circular(24),
                      image: course.coverUrl != null
                          ? DecorationImage(
                              image: NetworkImage(course.coverUrl!),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    course.title,
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    course.description ?? '',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 16,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (enrolled) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: progress),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, __) =>
                            LinearProgressIndicator(value: v, minHeight: 8),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$doneCount / ${outline.length} leçons terminées',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 16),
                  ],
                  SizedBox(width: 280, child: action),
                  const SizedBox(height: 32),
                  Text(
                    'Programme',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 14),
                  for (final l in outline)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _LessonTile(
                        lesson: l,
                        done: done.contains(l.id),
                        unlocked: enrolled || l.isFreePreview,
                        onTap: () {
                          if (enrolled || l.isFreePreview) {
                            context.go('/courses/$courseId/lessons/${l.id}');
                          } else {
                            _snack(
                              context,
                              'Inscris-toi pour accéder à cette leçon.',
                            );
                          }
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LessonTile extends StatelessWidget {
  final OutlineLesson lesson;
  final bool done, unlocked;
  final VoidCallback onTap;
  const _LessonTile({
    required this.lesson,
    required this.done,
    required this.unlocked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: done
                    ? Colors.green
                    : AppColors.primary.withValues(alpha: 0.12),
                child: done
                    ? const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 18,
                      )
                    : Text(
                        '${lesson.position}',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  lesson.title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              if (!unlocked)
                const Icon(Icons.lock_rounded, size: 18)
              else if (lesson.isFreePreview && !done)
                const Text(
                  'Aperçu',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
