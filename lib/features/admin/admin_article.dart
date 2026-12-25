import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../community/community_widgets.dart';
import '../discover/discover_data.dart';
import 'admin_widgets.dart';

const _articleFields = [
  FieldSpec('title', 'Titre', required: true),
  FieldSpec(
    'category',
    'Catégorie',
    kind: FieldKind.choice,
    options: articleCategories,
  ),
  FieldSpec('summary', 'Résumé (2 à 3 phrases)', lines: 3, required: true),
  FieldSpec('body', 'Contenu (## pour un titre, - pour une liste)', lines: 8),
  FieldSpec('cover_url', 'Image de couverture', kind: FieldKind.image),
  FieldSpec('source_name', 'Nom de la source (ex. Nature, Le Monde)'),
  FieldSpec('source_url', 'Lien vers la source'),
  FieldSpec('tags', 'Mots-clés séparés par des virgules'),
  FieldSpec('is_pinned', 'Mettre à la une', kind: FieldKind.toggle),
  FieldSpec(
    'is_published',
    'Publié (visible par les membres)',
    kind: FieldKind.toggle,
  ),
];

String? _httpUrl(String? s) {
  final t = nn(s);
  if (t == null) return null;
  return RegExp(r'^https?://', caseSensitive: false).hasMatch(t)
      ? t
      : 'https://$t';
}

class AdminArticlesTab extends ConsumerWidget {
  const AdminArticlesTab({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, [Article? a]) async {
    final v = await showEditDialog(
      context,
      title: a == null ? 'Nouvel article' : 'Modifier l\'article',
      fields: _articleFields,
      initial: a == null
          ? {'category': 'news', 'is_published': true}
          : {
              'title': a.title,
              'category': a.category,
              'summary': a.summary,
              'body': a.body,
              'cover_url': a.coverUrl,
              'source_name': a.sourceName,
              'source_url': a.sourceUrl,
              'tags': a.tags.join(', '),
              'is_pinned': a.isPinned,
              'is_published': a.isPublished,
            },
    );
    if (v == null || !context.mounted) return;
    await guarded(context, () async {
      final tags = (v['tags'] as String)
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .take(10)
          .toList();
      final publish = v['is_published'] == true;
      final data = <String, dynamic>{
        'title': v['title'],
        'category': v['category'],
        'summary': v['summary'],
        'body': nn(v['body']),
        'cover_url': v['cover_url'],
        'source_name': nn(v['source_name']),
        'source_url': _httpUrl(v['source_url']),
        'tags': tags,
        'is_pinned': v['is_pinned'],
        'is_published': publish,
      };
      // la date de publication = le moment où l'article devient visible
      if (publish && (a == null || !a.isPublished)) {
        data['published_at'] = DateTime.now().toUtc().toIso8601String();
      }
      await saveArticle(a?.id, data);
      ref.invalidate(adminArticlesProvider);
      ref.invalidate(articlesProvider);
      if (a != null) ref.invalidate(articleProvider(a.id));
    });
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Article a) async {
    if (!await confirmDelete(context, 'Supprimer « ${a.title} » ?')) return;
    if (!context.mounted) return;
    await guarded(context, () async {
      await deleteArticle(a.id);
      ref.invalidate(adminArticlesProvider);
      ref.invalidate(articlesProvider);
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(adminArticlesProvider);
    return AdminList(
      addLabel: 'Nouvel article',
      onAdd: () => _edit(context, ref),
      child: data.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => Text('Erreur : $e'),
        data: (list) => list.isEmpty
            ? const Text('Aucun article. Publie le premier !')
            : Column(
                children: [
                  for (final a in list)
                    AdminTile(
                      leading: a.coverUrl != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(
                                a.coverUrl!,
                                width: 48,
                                height: 48,
                                fit: BoxFit.cover,
                              ),
                            )
                          : Icon(
                              categoryIcon(a.category),
                              color: AppColors.primary,
                            ),
                      title: a.title,
                      subtitle:
                          '${articleCategories[a.category]} · ${a.likes} « utile » · ${formatDay(a.publishedAt)}',
                      onTap: () => context.go('/discover/${a.id}'),
                      actions: [
                        if (a.isPinned)
                          const StatusBadge(
                            text: 'À la une',
                            color: Colors.amber,
                          ),
                        StatusBadge(
                          text: a.isPublished ? 'Publié' : 'Brouillon',
                          color: a.isPublished ? Colors.green : Colors.orange,
                        ),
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
