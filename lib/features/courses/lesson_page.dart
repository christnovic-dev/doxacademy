import 'package:doxacademy/features/career/career_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'courses_data.dart';
import 'video_embed.dart';

class LessonPage extends ConsumerWidget {
  final String courseId, lessonId;
  const LessonPage({super.key, required this.courseId, required this.lessonId});

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool done) async {
    final uid = sb.auth.currentUser!.id;
    try {
      if (done) {
        await sb
            .from('lesson_progress')
            .delete()
            .eq('user_id', uid)
            .eq('lesson_id', lessonId);
      } else {
        final before = (await ref.read(myCertificatesProvider.future)).length;
        await sb.from('lesson_progress').upsert({
          'user_id': uid,
          'lesson_id': lessonId,
        }, ignoreDuplicates: true);
        ref.invalidate(myCertificatesProvider);
        final after = (await ref.read(myCertificatesProvider.future)).length;
        if (after > before && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                '🎓 Formation terminée ! Ton certificat t\'attend dans Carrière.',
              ),
            ),
          );
        }
      }
      ref.invalidate(completedProvider);
    } on PostgrestException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lessonA = ref.watch(lessonProvider(lessonId));
    final outline = ref.watch(outlineProvider(courseId)).value ?? [];
    final done = ref.watch(completedProvider).value ?? <String>{};
    final scheme = Theme.of(context).colorScheme;

    return lessonA.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_rounded, size: 40),
            const SizedBox(height: 12),
            const Text('Tu n\'as pas accès à cette leçon.'),
            TextButton(
              onPressed: () => context.go('/courses/$courseId'),
              child: const Text('Retour à la formation'),
            ),
          ],
        ),
      ),
      data: (lesson) {
        final i = outline.indexWhere((l) => l.id == lessonId);
        final prev = i > 0 ? outline[i - 1] : null;
        final next = (i >= 0 && i < outline.length - 1) ? outline[i + 1] : null;
        final isDone = done.contains(lessonId);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextButton.icon(
                    onPressed: () => context.go('/courses/$courseId'),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Retour à la formation'),
                  ),
                  const SizedBox(height: 8),
                  if (lesson.videoUrl != null && lesson.videoUrl!.isNotEmpty)
                    VideoEmbed(key: ValueKey(lesson.id), url: lesson.videoUrl!),
                  const SizedBox(height: 24),
                  Text(
                    lesson.title,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 12),
                  if (lesson.content != null)
                    Text(
                      lesson.content!,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 16,
                        height: 1.6,
                      ),
                    ),
                  const SizedBox(height: 28),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      if (prev != null)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(150, 52),
                          ),
                          onPressed: () => context.go(
                            '/courses/$courseId/lessons/${prev.id}',
                          ),
                          icon: const Icon(Icons.chevron_left_rounded),
                          label: const Text('Précédente'),
                        ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(220, 52),
                        ),
                        onPressed: () => _toggle(context, ref, isDone),
                        icon: Icon(
                          isDone
                              ? Icons.check_circle_rounded
                              : Icons.check_circle_outline_rounded,
                        ),
                        label: Text(
                          isDone ? 'Terminée' : 'Marquer comme terminée',
                        ),
                      ),
                      if (next != null)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(150, 52),
                          ),
                          onPressed: () => context.go(
                            '/courses/$courseId/lessons/${next.id}',
                          ),
                          icon: const Icon(Icons.chevron_right_rounded),
                          label: const Text('Suivante'),
                        ),
                    ],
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

extension on List<OutlineLesson> {
  int indexWhereId(String id) => indexWhere((l) => l.id == id);
}
