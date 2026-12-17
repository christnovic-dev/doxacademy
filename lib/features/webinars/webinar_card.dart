import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import 'webinars_data.dart';

Future<void> _open(String url) =>
    launchUrl(Uri.parse(url), webOnlyWindowName: '_blank');

class WebinarCard extends StatelessWidget {
  final Webinar webinar;
  const WebinarCard({super.key, required this.webinar});

  @override
  Widget build(BuildContext context) {
    final w = webinar;
    final scheme = Theme.of(context).colorScheme;

    Widget? button;
    if (w.isLive && w.joinUrl != null) {
      button = FilledButton.icon(
        style: FilledButton.styleFrom(
          minimumSize: const Size(220, 48),
          backgroundColor: Colors.red,
        ),
        onPressed: () => _open(w.joinUrl!),
        icon: const Icon(Icons.sensors_rounded),
        label: const Text('Rejoindre maintenant'),
      );
    } else if (w.isUpcoming && w.joinUrl != null) {
      button = FilledButton.icon(
        style: FilledButton.styleFrom(minimumSize: const Size(180, 48)),
        onPressed: () => _open(w.joinUrl!),
        icon: const Icon(Icons.videocam_rounded),
        label: const Text('Rejoindre'),
      );
    } else if (w.isPast && w.replayUrl != null) {
      button = OutlinedButton.icon(
        style: OutlinedButton.styleFrom(minimumSize: const Size(180, 48)),
        onPressed: () => _open(w.replayUrl!),
        icon: const Icon(Icons.play_circle_outline_rounded),
        label: const Text('Voir le replay'),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 64,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                gradient: w.isPast ? null : AppColors.gradient,
                color: w.isPast ? scheme.surfaceContainerHighest : null,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text(
                    '${w.startsAt.day}',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: w.isPast ? scheme.onSurface : Colors.white,
                    ),
                  ),
                  Text(
                    monthShort(w.startsAt).toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: w.isPast
                          ? scheme.onSurfaceVariant
                          : Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (w.isLive)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'EN DIRECT',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  Text(w.title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    '${formatDayTime(w.startsAt)} · ${w.durationMinutes} min',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (w.description != null && w.description!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      w.description!,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ],
                  if (button != null) ...[const SizedBox(height: 16), button],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
