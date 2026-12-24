import 'package:doxacademy/features/colab/colab_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../community/community_data.dart';
import '../community/community_widgets.dart';
import 'career_data.dart';

void _open(String url) =>
    launchUrl(Uri.parse(url), webOnlyWindowName: '_blank');

class PublicScaffold extends StatelessWidget {
  final Widget child;
  const PublicScaffold({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              gradient: AppColors.gradient,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.school_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Text('doxAcademy', style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => context.go('/'),
          child: const Text('Ouvrir l\'app'),
        ),
        const SizedBox(width: 8),
      ],
    ),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: child,
        ),
      ),
    ),
  );
}

// ---------- Vérification d'un certificat ----------
class VerifyCertificatePage extends ConsumerWidget {
  final String code;
  const VerifyCertificatePage({super.key, required this.code});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(verifyProvider(code));
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: TextStyle(color: muted)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    return PublicScaffold(
      child: data.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(60),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (_, __) => const EmptyBox(
          icon: Icons.error_outline_rounded,
          text: 'Impossible de vérifier ce certificat pour le moment.',
        ),
        data: (r) => r == null
            ? const Card(
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: EmptyBox(
                    icon: Icons.cancel_rounded,
                    text: 'Certificat introuvable. Vérifie le code ou contacte doxAcademy.',
                  ),
                ),
              )
            : Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.verified_rounded,
                        color: Colors.green,
                        size: 56,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Certificat authentique',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Ce certificat a bien été délivré par doxAcademy.',
                        style: TextStyle(color: muted),
                      ),
                      const SizedBox(height: 20),
                      row('Décerné à', '${r['holder_name']}'),
                      row('Formation', '${r['course_title']}'),
                      row('Délivré le', () {
                        final d = DateTime.parse(r['issued_at']).toLocal();
                        return '${formatDay(d)} ${d.year}';
                      }()),
                      row('Code', code.toUpperCase()),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

// ---------- Profil public ----------
class PublicProfilePage extends ConsumerWidget {
  final String userId;
  const PublicProfilePage({super.key, required this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(publicProfileProvider(userId));
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return PublicScaffold(
      child: data.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(60),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (_, __) => const EmptyBox(
          icon: Icons.person_off_outlined,
          text: 'Profil introuvable.',
        ),
        data: (p) {
          if (p == null) {
            return const EmptyBox(
              icon: Icons.lock_outline_rounded,
              text: 'Ce profil n\'existe pas ou n\'est pas public.',
            );
          }
          final name = ((p['name'] as String?)?.trim().isNotEmpty ?? false)
              ? (p['name'] as String).trim()
              : 'Membre';
          final skills = ((p['skills'] as List?) ?? const []).cast<dynamic>();
          final certs = ((p['certificates'] as List?) ?? const [])
              .cast<dynamic>();
          final linkedin = p['linkedin_url'] as String?;
          final portfolio = p['portfolio_url'] as String?;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          UserAvatar(
                            author: Author.fromMap({
                              'full_name': name,
                              'avatar_url': p['avatar_url'],
                            }),
                            radius: 32,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium,
                                ),
                                if (p['headline'] != null)
                                  Text(
                                    '${p['headline']}',
                                    style: TextStyle(color: muted),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (p['open_to_work'] == true) ...[
                        const SizedBox(height: 14),
                        const StatusBadge(
                          text: 'Ouvert aux opportunités',
                          color: Colors.green,
                        ),
                      ],
                      if (p['bio'] != null) ...[
                        const SizedBox(height: 16),
                        SelectableText(
                          '${p['bio']}',
                          style: const TextStyle(height: 1.6),
                        ),
                      ],
                      if (skills.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [for (final s in skills) Pill('$s')],
                        ),
                      ],
                      if (linkedin != null || portfolio != null) ...[
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            if (linkedin != null)
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(150, 44),
                                ),
                                onPressed: () => _open(linkedin),
                                icon: const Icon(Icons.link_rounded, size: 18),
                                label: const Text('LinkedIn'),
                              ),
                            if (portfolio != null)
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(150, 44),
                                ),
                                onPressed: () => _open(portfolio),
                                icon: const Icon(
                                  Icons.public_rounded,
                                  size: 18,
                                ),
                                label: const Text('Portfolio'),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (certs.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(
                  'Certificats',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                for (final c in certs)
                  Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.workspace_premium_rounded,
                        color: AppColors.primary,
                      ),
                      title: Text('${c['title']}'),
                      subtitle: Text(() {
                        final d = DateTime.parse(c['issued_at']).toLocal();
                        return '${formatDay(d)} ${d.year}';
                      }()),
                      trailing: const Icon(
                        Icons.verified_rounded,
                        color: Colors.green,
                      ),
                      onTap: () => context.go('/verify/${c['code']}'),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
