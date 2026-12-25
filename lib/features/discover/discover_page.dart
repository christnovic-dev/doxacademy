import 'package:doxacademy/features/colab/colab_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/animations.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import 'discover_data.dart';

class DiscoverPage extends ConsumerStatefulWidget {
  const DiscoverPage({super.key});
  @override
  ConsumerState<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends ConsumerState<DiscoverPage> {
  final _search = TextEditingController();
  String _cat = 'all';
  String _q = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(articlesProvider);
    final saved = ref.watch(mySavesProvider).value ?? <String>{};
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(mySavesProvider);
        await ref.refresh(articlesProvider.future);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Découvertes',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  'Actualités, découvertes et outils à suivre.',
                  style: TextStyle(color: muted),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _search,
                  onChanged: (v) => setState(() => _q = v.trim()),
                  decoration: InputDecoration(
                    hintText: 'Rechercher un sujet, un mot-clé…',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _q.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _search.clear();
                              setState(() => _q = '');
                            },
                          ),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final f in [
                      ('all', 'Tout'),
                      ('saved', 'Enregistrés'),
                      ...articleCategories.entries.map((e) => (e.key, e.value)),
                    ])
                      ChoiceChip(
                        label: Text(f.$2),
                        selected: _cat == f.$1,
                        onSelected: (_) => setState(() => _cat = f.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 22),
                data.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => Text('Erreur : $e'),
                  data: (all) {
                    final list = all.where((a) {
                      if (_cat == 'saved' && !saved.contains(a.id))
                        return false;
                      if (_cat != 'all' &&
                          _cat != 'saved' &&
                          a.category != _cat) {
                        return false;
                      }
                      return _q.isEmpty || a.matches(_q);
                    }).toList();

                    if (list.isEmpty) {
                      return const EmptyBox(
                        icon: Icons.search_off_rounded,
                        text: 'Aucun article ne correspond.',
                      );
                    }

                    final showFeatured =
                        _cat == 'all' && _q.isEmpty && list.first.isPinned;
                    final rest = showFeatured ? list.skip(1).toList() : list;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (showFeatured) ...[
                          FadeSlideIn(child: _Featured(article: list.first)),
                          const SizedBox(height: 24),
                        ],
                        if (rest.isNotEmpty)
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: rest.length,
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 340,
                                  mainAxisExtent: 370,
                                  crossAxisSpacing: 20,
                                  mainAxisSpacing: 20,
                                ),
                            itemBuilder: (_, i) => FadeSlideIn(
                              delay: Duration(milliseconds: 50 * i),
                              child: HoverLift(
                                child: ArticleCard(
                                  article: rest[i],
                                  saved: saved.contains(rest[i].id),
                                ),
                              ),
                            ),
                          ),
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

class _Featured extends StatelessWidget {
  final Article article;
  const _Featured({required this.article});

  @override
  Widget build(BuildContext context) {
    return HoverLift(
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 230),
        decoration: BoxDecoration(
          gradient: AppColors.gradient,
          borderRadius: BorderRadius.circular(24),
          image: article.coverUrl != null
              ? DecorationImage(
                  image: NetworkImage(article.coverUrl!),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                    Colors.black.withValues(alpha: 0.45),
                    BlendMode.darken,
                  ),
                )
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => context.go('/discover/${article.id}'),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '★ À la une · ${articleCategories[article.category]}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    article.title,
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    article.summary,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 16,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ArticleCard extends StatelessWidget {
  final Article article;
  final bool saved;
  const ArticleCard({super.key, required this.article, required this.saved});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('/discover/${article.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 140,
              width: double.infinity,
              child: article.coverUrl != null
                  ? Image.network(
                      article.coverUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _Fallback(article.category),
                    )
                  : _Fallback(article.category),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Pill(
                          articleCategories[article.category] ??
                              article.category,
                          icon: categoryIcon(article.category),
                        ),
                        const Spacer(),
                        if (saved)
                          const Icon(
                            Icons.bookmark_rounded,
                            size: 20,
                            color: AppColors.primary,
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      article.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: Text(
                        article.summary,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: muted, height: 1.45),
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          timeAgo(article.publishedAt),
                          style: TextStyle(color: muted, fontSize: 12.5),
                        ),
                        const Spacer(),
                        Icon(
                          Icons.thumb_up_alt_outlined,
                          size: 15,
                          color: muted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${article.likes}',
                          style: TextStyle(color: muted, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Fallback extends StatelessWidget {
  final String category;
  const _Fallback(this.category);
  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(gradient: AppColors.gradient),
    child: Center(
      child: Icon(categoryIcon(category), color: Colors.white54, size: 48),
    ),
  );
}
