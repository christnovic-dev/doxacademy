import 'package:flutter/material.dart' show IconData, Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../community/community_data.dart';
import '../courses/courses_data.dart'; // fournit `sb`

DateTime _dt(dynamic s) => DateTime.parse(s as String).toLocal();

const Map<String, String> articleCategories = {
  'news': 'Actualité',
  'discovery': 'Découverte',
  'research': 'Recherche',
  'tool': 'Outil',
  'opportunity': 'Opportunité',
};

IconData categoryIcon(String c) => switch (c) {
  'news' => Icons.newspaper_rounded,
  'discovery' => Icons.explore_rounded,
  'research' => Icons.science_rounded,
  'tool' => Icons.build_circle_rounded,
  'opportunity' => Icons.local_fire_department_rounded,
  _ => Icons.article_rounded,
};

class Article {
  final String id, title, summary, category;
  final String? body, coverUrl, sourceName, sourceUrl;
  final List<String> tags;
  final bool isPinned, isPublished;
  final DateTime publishedAt;
  final int likes;

  Article.fromMap(Map<String, dynamic> m)
    : id = m['id'],
      title = m['title'],
      summary = m['summary'],
      category = m['category'],
      body = m['body'],
      coverUrl = m['cover_url'],
      sourceName = m['source_name'],
      sourceUrl = m['source_url'],
      tags = ((m['tags'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      isPinned = m['is_pinned'] ?? false,
      isPublished = m['is_published'] ?? false,
      publishedAt = _dt(m['published_at']),
      likes = _count(m['article_likes']);

  static int _count(dynamic r) =>
      (r is List && r.isNotEmpty) ? (r.first['count'] as int? ?? 0) : 0;

  bool matches(String q) {
    final s = q.toLowerCase();
    return title.toLowerCase().contains(s) ||
        summary.toLowerCase().contains(s) ||
        tags.any((t) => t.toLowerCase().contains(s));
  }
}

// ---------- Providers ----------
final articlesProvider = FutureProvider<List<Article>>((ref) async {
  ref.watch(authUserIdProvider);
  final rows = await sb
      .from('articles')
      .select('*, article_likes(count)')
      .eq('is_published', true)
      .order('is_pinned', ascending: false)
      .order('published_at', ascending: false);
  return rows.map<Article>((m) => Article.fromMap(m)).toList();
});

final articleProvider = FutureProvider.family<Article, String>((ref, id) async {
  final row = await sb
      .from('articles')
      .select('*, article_likes(count)')
      .eq('id', id)
      .single();
  return Article.fromMap(row);
});

final myLikesProvider = FutureProvider<Set<String>>((ref) async {
  final uid = ref.watch(authUserIdProvider).value ?? myUserId;
  if (uid == null) return <String>{};
  final rows = await sb
      .from('article_likes')
      .select('article_id')
      .eq('user_id', uid);
  return rows.map<String>((m) => m['article_id'] as String).toSet();
});

final mySavesProvider = FutureProvider<Set<String>>((ref) async {
  final uid = ref.watch(authUserIdProvider).value ?? myUserId;
  if (uid == null) return <String>{};
  final rows = await sb
      .from('article_saves')
      .select('article_id')
      .eq('user_id', uid);
  return rows.map<String>((m) => m['article_id'] as String).toSet();
});

/// Admin : tous les articles, brouillons compris
final adminArticlesProvider = FutureProvider.autoDispose<List<Article>>((
  ref,
) async {
  final rows = await sb
      .from('articles')
      .select('*, article_likes(count)')
      .order('created_at', ascending: false);
  return rows.map<Article>((m) => Article.fromMap(m)).toList();
});

// ---------- Actions ----------
Future<void> toggleLike(String id, bool liked) => liked
    ? sb
          .from('article_likes')
          .delete()
          .eq('article_id', id)
          .eq('user_id', myUserId!)
    : sb.from('article_likes').insert({'article_id': id});

Future<void> toggleSave(String id, bool saved) => saved
    ? sb
          .from('article_saves')
          .delete()
          .eq('article_id', id)
          .eq('user_id', myUserId!)
    : sb.from('article_saves').insert({'article_id': id});

Future<void> saveArticle(String? id, Map<String, dynamic> data) => id == null
    ? sb.from('articles').insert(data)
    : sb.from('articles').update(data).eq('id', id);

Future<void> deleteArticle(String id) =>
    sb.from('articles').delete().eq('id', id);
