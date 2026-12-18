import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

SupabaseClient get _sb => Supabase.instance.client;

String? get myUserId => _sb.auth.currentUser?.id;

class Author {
  final String name;
  final String? avatarUrl;
  final bool isAdmin;
  Author.fromMap(Map<String, dynamic>? m)
    : name = ((m?['full_name'] as String?)?.trim().isNotEmpty ?? false)
          ? (m!['full_name'] as String).trim()
          : 'Membre',
      avatarUrl = m?['avatar_url'] as String?,
      isAdmin = m?['role'] == 'admin';
}

class Post {
  final String id, authorId, title, body;
  final bool isSolved;
  final DateTime createdAt;
  final Author author;
  final int repliesCount;

  Post.fromMap(Map<String, dynamic> m)
    : id = m['id'],
      authorId = m['author_id'],
      title = m['title'],
      body = m['body'],
      isSolved = m['is_solved'] ?? false,
      createdAt = DateTime.parse(m['created_at']).toLocal(),
      author = Author.fromMap(m['author'] as Map<String, dynamic>?),
      repliesCount = _count(m['replies']);

  static int _count(dynamic r) =>
      (r is List && r.isNotEmpty) ? (r.first['count'] as int? ?? 0) : 0;
}

class Reply {
  final String id, postId, authorId, body;
  final bool isAccepted;
  final DateTime createdAt;
  final Author author;

  Reply.fromMap(Map<String, dynamic> m)
    : id = m['id'],
      postId = m['post_id'],
      authorId = m['author_id'],
      body = m['body'],
      isAccepted = m['is_accepted'] ?? false,
      createdAt = DateTime.parse(m['created_at']).toLocal(),
      author = Author.fromMap(m['author'] as Map<String, dynamic>?);
}

const _authorSel = 'author:profiles(full_name,avatar_url,role)';

final postsProvider = FutureProvider<List<Post>>((ref) async {
  final rows = await _sb
      .from('posts')
      .select('*, $_authorSel, replies(count)')
      .order('created_at', ascending: false);
  return rows.map<Post>((m) => Post.fromMap(m)).toList();
});

final postProvider = FutureProvider.family<Post, String>((ref, id) async {
  final row = await _sb
      .from('posts')
      .select('*, $_authorSel, replies(count)')
      .eq('id', id)
      .single();
  return Post.fromMap(row);
});

final repliesProvider = FutureProvider.family<List<Reply>, String>((
  ref,
  postId,
) async {
  final rows = await _sb
      .from('replies')
      .select('*, $_authorSel')
      .eq('post_id', postId)
      .order('created_at');
  final list = rows.map<Reply>((m) => Reply.fromMap(m)).toList();
  // la meilleure réponse en premier
  list.sort(
    (a, b) => a.isAccepted == b.isAccepted ? 0 : (a.isAccepted ? -1 : 1),
  );
  return list;
});

final authUserIdProvider = StreamProvider<String?>((ref) async* {
  yield _sb.auth.currentUser?.id;
  yield* _sb.auth.onAuthStateChange.map((e) => e.session?.user.id).distinct();
});

final isAdminProvider = FutureProvider<bool>((ref) async {
  final uid = ref.watch(authUserIdProvider).value ?? myUserId;
  if (uid == null) return false;
  final row = await _sb.from('profiles').select('role').eq('id', uid).single();
  return row['role'] == 'admin';
});

// Actions
Future<String> createPost(String title, String body) async {
  final row = await _sb
      .from('posts')
      .insert({'title': title, 'body': body})
      .select('id')
      .single();
  return row['id'] as String;
}

Future<void> addReply(String postId, String body) =>
    _sb.from('replies').insert({'post_id': postId, 'body': body});

Future<void> deletePost(String id) => _sb.from('posts').delete().eq('id', id);

Future<void> deleteReply(String id) =>
    _sb.from('replies').delete().eq('id', id);

Future<void> acceptReply(String id) =>
    _sb.rpc('accept_reply', params: {'p_reply_id': id});
