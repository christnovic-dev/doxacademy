import 'package:doxacademy/core/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'webinar_card.dart';
import 'webinars_data.dart';

class WebinarsPage extends ConsumerWidget {
  const WebinarsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(webinarsProvider);
    final scheme = Theme.of(context).colorScheme;

    return RefreshIndicator(
      onRefresh: () => ref.refresh(webinarsProvider.future),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Webinaires',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  'Les prochains événements et les replays.',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 24),
                data.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => Text('Erreur : $e'),
                  data: (all) {
                    final upcoming = all.where((w) => !w.isPast).toList();
                    final past = all
                        .where((w) => w.isPast)
                        .toList()
                        .reversed
                        .toList();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'À venir',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 14),
                        if (upcoming.isEmpty)
                          Text(
                            'Aucun webinaire programmé pour le moment.',
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                        for (var i = 0; i < upcoming.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: FadeSlideIn(
                              delay: Duration(milliseconds: 70 * i),
                              child: HoverLift(
                                child: WebinarCard(webinar: upcoming[i]),
                              ),
                            ),
                          ),
                        if (past.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          Text(
                            'Replays',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 14),
                          for (var i = 0; i < past.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: FadeSlideIn(
                                delay: Duration(milliseconds: 70 * i),
                                child: HoverLift(
                                  child: WebinarCard(webinar: upcoming[i]),
                                ),
                              ),
                            ),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
