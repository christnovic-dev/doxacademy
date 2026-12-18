import 'package:doxacademy/core/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import 'courses_data.dart';

class CoursesPage extends ConsumerWidget {
  const CoursesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courses = ref.watch(coursesProvider);
    final enrolled = ref.watch(enrolledIdsProvider).value ?? <String>{};

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Formations',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 6),
              Text(
                'Choisis ton parcours et progresse à ton rythme.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              courses.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Text('Erreur : $e'),
                data: (list) => list.isEmpty
                    ? const Text('Aucune formation pour le moment.')
                    : GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: list.length,
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 340,
                              mainAxisExtent: 330,
                              crossAxisSpacing: 20,
                              mainAxisSpacing: 20,
                            ),
                        itemBuilder: (_, i) => FadeSlideIn(
                          delay: Duration(milliseconds: 70 * i),
                          child: HoverLift(
                            child: CourseCard(
                              course: list[i],
                              enrolled: enrolled.contains(list[i].id),
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CourseCard extends StatelessWidget {
  final Course course;
  final bool enrolled;
  const CourseCard({super.key, required this.course, required this.enrolled});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('/courses/${course.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 150,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  course.coverUrl != null
                      ? Image.network(
                          course.coverUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const _CoverFallback(),
                        )
                      : const _CoverFallback(),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: _Badge(
                      text: enrolled ? 'Inscrit' : course.priceLabel,
                      color: enrolled
                          ? Colors.green
                          : (course.isFree ? AppColors.cyan : Colors.white),
                      textColor: (enrolled || course.isFree)
                          ? Colors.white
                          : Colors.black87,
                    ),
                  ),
                  if (course.isLive)
                    const Positioned(
                      top: 12,
                      right: 12,
                      child: _Badge(
                        text: '● En direct',
                        color: Colors.red,
                        textColor: Colors.white,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    course.description ?? '',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoverFallback extends StatelessWidget {
  const _CoverFallback();
  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(gradient: AppColors.gradient),
    child: const Center(
      child: Icon(
        Icons.play_circle_fill_rounded,
        color: Colors.white54,
        size: 56,
      ),
    ),
  );
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color, textColor;
  const _Badge({
    required this.text,
    required this.color,
    required this.textColor,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: textColor,
        fontWeight: FontWeight.w700,
        fontSize: 12.5,
      ),
    ),
  );
}
