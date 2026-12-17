import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'community_data.dart';
import 'community_widgets.dart';

class PostDetailPage extends ConsumerStatefulWidget {
  final String postId;
  const PostDetailPage({super.key, required this.postId});
  @override
  ConsumerState<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends ConsumerState<PostDetailPage> {
  final _reply = TextEditingController();
  bool _sending = false;

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  void _refresh() {
    ref.invalidate(repliesProvider(widget.postId));
    ref.invalidate(postProvider(widget.postId));
    ref.invalidate(postsProvider);
  }

  Future<bool> _confirm(String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(120, 46)),
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Supprimer'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _send() async {
    final text = _reply.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await addReply(widget.postId, text);
      _reply.clear();
      _refresh();
    } on PostgrestException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _deletePost() async {
    if (!await _confirm('Supprimer cette discussion ?')) return;
    try {
      await deletePost(widget.postId);
      ref.invalidate(postsProvider);
      if (mounted) context.go('/community');
    } on PostgrestException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _deleteReply(String id) async {
    if (!await _confirm('Supprimer cette réponse ?')) return;
    try {
      await deleteReply(id);
      _refresh();
    } on PostgrestException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _accept(String id) async {
    try {
      await acceptReply(id);
      _refresh();
    } on PostgrestException catch (e) {
      _snack(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final postA = ref.watch(postProvider(widget.postId));
    final repliesA = ref.watch(repliesProvider(widget.postId));
    final isAdmin = ref.watch(isAdminProvider).value ?? false;
    final scheme = Theme.of(context).colorScheme;

    return postA.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Discussion introuvable.'),
            TextButton(
              onPressed: () => context.go('/community'),
              child: const Text('Retour'),
            ),
          ],
        ),
      ),
      data: (post) {
        final mine = post.authorId == myUserId;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextButton.icon(
                    onPressed: () => context.go('/community'),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Communauté'),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              UserAvatar(author: post.author),
                              const SizedBox(width: 14),
                              Expanded(
                                child: AuthorLine(
                                  author: post.author,
                                  date: post.createdAt,
                                ),
                              ),
                              if (mine || isAdmin)
                                IconButton(
                                  tooltip: 'Supprimer',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                  ),
                                  onPressed: _deletePost,
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (post.isSolved) ...[
                            const StatusBadge(
                              text: '✓ Résolue',
                              color: Colors.green,
                            ),
                            const SizedBox(height: 10),
                          ],
                          Text(
                            post.title,
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 12),
                          SelectableText(
                            post.body,
                            style: const TextStyle(fontSize: 16, height: 1.6),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  repliesA.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (e, _) => Text('Erreur : $e'),
                    data: (replies) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${replies.length} réponse${replies.length > 1 ? 's' : ''}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 14),
                        if (replies.isEmpty)
                          Text(
                            'Sois le premier à répondre 🙂',
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                        for (final r in replies)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _ReplyCard(
                              reply: r,
                              canAccept: mine,
                              canDelete: r.authorId == myUserId || isAdmin,
                              onAccept: () => _accept(r.id),
                              onDelete: () => _deleteReply(r.id),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Ta réponse',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _reply,
                    minLines: 3,
                    maxLines: 8,
                    decoration: const InputDecoration(
                      hintText: 'Écris ta réponse…',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(170, 48),
                      ),
                      onPressed: _sending ? null : _send,
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: const Text('Répondre'),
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

class _ReplyCard extends StatelessWidget {
  final Reply reply;
  final bool canAccept, canDelete;
  final VoidCallback onAccept, onDelete;
  const _ReplyCard({
    required this.reply,
    required this.canAccept,
    required this.canDelete,
    required this.onAccept,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final accepted = reply.isAccepted;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: accepted ? Colors.green : Theme.of(context).dividerColor,
          width: accepted ? 1.6 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                UserAvatar(author: reply.author, radius: 17),
                const SizedBox(width: 12),
                Expanded(
                  child: AuthorLine(
                    author: reply.author,
                    date: reply.createdAt,
                  ),
                ),
                if (accepted)
                  const StatusBadge(
                    text: '✓ Meilleure réponse',
                    color: Colors.green,
                  ),
                if (canDelete)
                  IconButton(
                    tooltip: 'Supprimer',
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    onPressed: onDelete,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SelectableText(
              reply.body,
              style: const TextStyle(fontSize: 15.5, height: 1.6),
            ),
            if (canAccept) ...[
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: onAccept,
                icon: Icon(
                  accepted
                      ? Icons.remove_done_rounded
                      : Icons.check_circle_outline_rounded,
                  size: 18,
                ),
                label: Text(
                  accepted
                      ? 'Retirer la meilleure réponse'
                      : 'Marquer comme meilleure réponse',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
