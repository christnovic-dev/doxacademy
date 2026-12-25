import 'package:doxacademy/features/colab/colab_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/format.dart';
import '../../core/links.dart';
import '../../core/theme.dart';
import 'discover_data.dart';

class ArticlePage extends ConsumerWidget {
  final String articleId;
  const ArticlePage({super.key, required this.articleId});

  void _refresh(WidgetRef ref) {
    ref.invalidate(articleProvider(articleId));
    ref.invalidate(articlesProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(articleProvider(articleId));
    final liked = ref.watch(myLikesProvider).value ?? <String>{};
    final saved = ref.watch(mySavesProvider).value ?? <String>{};
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return a.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Article introuvable.'),
            TextButton(
              onPressed: () => context.go('/discover'),
              child: const Text('Retour'),
            ),
          ],
        ),
      ),
      data: (art) {
        final isLiked = liked.contains(art.id);
        final isSaved = saved.contains(art.id);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextButton.icon(
                    onPressed: () => context.go('/discover'),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Découvertes'),
                  ),
                  const SizedBox(height: 8),
                  if (art.coverUrl != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Image.network(
                        art.coverUrl!,
                        width: double.infinity,
                        height: 280,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Pill(
                        articleCategories[art.category] ?? art.category,
                        icon: categoryIcon(art.category),
                      ),
                      Pill(
                        timeAgo(art.publishedAt),
                        icon: Icons.schedule_rounded,
                      ),
                      if (art.sourceName != null)
                        Pill(art.sourceName!, icon: Icons.source_rounded),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    art.title,
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 14),
                  SelectableText(
                    art.summary,
                    style: const TextStyle(
                      fontSize: 17,
                      height: 1.6,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (art.body != null && art.body!.trim().isNotEmpty)
                    ArticleBody(text: art.body!),
                  if (art.tags.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [for (final t in art.tags) Pill('#$t')],
                    ),
                  ],
                  const SizedBox(height: 26),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(150, 46),
                          backgroundColor: isLiked ? Colors.green : null,
                        ),
                        onPressed: () => guard(context, () async {
                          await toggleLike(art.id, isLiked);
                          ref.invalidate(myLikesProvider);
                          _refresh(ref);
                        }),
                        icon: Icon(
                          isLiked
                              ? Icons.thumb_up_alt_rounded
                              : Icons.thumb_up_alt_outlined,
                        ),
                        label: Text('Utile · ${art.likes}'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(170, 46),
                        ),
                        onPressed: () => guard(context, () async {
                          await toggleSave(art.id, isSaved);
                          ref.invalidate(mySavesProvider);
                        }),
                        icon: Icon(
                          isSaved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                        ),
                        label: Text(isSaved ? 'Enregistré' : 'Enregistrer'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(150, 46),
                        ),
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: appLink('/discover/${art.id}')),
                          );
                          msg(context, 'Lien copié');
                        },
                        icon: const Icon(Icons.link_rounded, size: 18),
                        label: const Text('Copier le lien'),
                      ),
                      if (art.sourceUrl != null)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(190, 46),
                          ),
                          onPressed: () => launchUrl(
                            Uri.parse(art.sourceUrl!),
                            webOnlyWindowName: '_blank',
                          ),
                          icon: const Icon(Icons.open_in_new_rounded, size: 18),
                          label: const Text('Lire la source'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Les liens externes mènent vers des sites tiers.',
                    style: TextStyle(color: muted, fontSize: 12),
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

/// Mise en forme simple : "## Titre", "- puce", le reste en paragraphes.
class ArticleBody extends StatelessWidget {
  final String text;
  const ArticleBody({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (final raw in text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) {
        children.add(const SizedBox(height: 10));
      } else if (line.startsWith('## ')) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: SelectableText(
              line.substring(3),
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        );
      } else if (line.startsWith('- ')) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 9, right: 10),
                  child: CircleAvatar(
                    radius: 3,
                    backgroundColor: AppColors.primary,
                  ),
                ),
                Expanded(
                  child: SelectableText(
                    line.substring(2),
                    style: const TextStyle(fontSize: 16, height: 1.65),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        children.add(
          SelectableText(
            line,
            style: const TextStyle(fontSize: 16, height: 1.7),
          ),
        );
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}
