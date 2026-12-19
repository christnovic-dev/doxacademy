import 'package:doxacademy/features/colab/colab_data.dart';
import 'package:doxacademy/features/colab/colab_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/animations.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../community/community_widgets.dart';

class MentorshipTab extends ConsumerWidget {
  const MentorshipTab({super.key});

  Future<void> _new(BuildContext context, WidgetRef ref) async {
    final v = await showFormDialog(
      context,
      title: 'Demander un mentorat',
      fields: const [
        Fld('kind', 'Type de mentorat', options: mentorKinds),
        Fld(
          'title',
          'Objet de ta demande',
          hint: 'Ex. Encadrant pour mon PFE en data science',
          required: true,
          minLength: 5,
          maxLength: 150,
        ),
        Fld(
          'domain',
          'Domaine / spécialité',
          hint: 'Ex. Développement mobile, marketing…',
          maxLength: 100,
        ),
        Fld(
          'description',
          'Explique ton besoin',
          hint: 'Ton parcours, ton objectif, ce que tu attends d\'un mentor…',
          lines: 5,
          required: true,
          minLength: 10,
        ),
      ],
    );
    if (v == null || !context.mounted) return;
    await guard(context, () async {
      await createMentorRequest(v);
      ref.invalidate(myMentorRequestsProvider);
      if (context.mounted) {
        msg(context, 'Demande envoyée ✓ L\'équipe te répondra ici.');
      }
    });
  }

  Future<void> _cancel(
    BuildContext context,
    WidgetRef ref,
    MentorRequest r,
  ) async {
    if (!await askConfirm(
      context,
      'Annuler cette demande ?',
      confirm: 'Annuler la demande',
      danger: true,
    )) {
      return;
    }
    if (!context.mounted) return;
    await guard(context, () async {
      await deleteMentorRequest(r.id);
      ref.invalidate(myMentorRequestsProvider);
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(myMentorRequestsProvider);
    return TabBody(
      subtitle: 'Demande un accompagnement pour ta carrière ou ton projet de fin d\'études (PFE).',
      actionLabel: 'Demander un mentorat',
      actionIcon: Icons.add_rounded,
      onAction: () => _new(context, ref),
      onRefresh: () => ref.refresh(myMentorRequestsProvider.future),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const InfoCard(
            icon: Icons.lightbulb_outline_rounded,
            title: 'Comment ça marche',
            text: '1. Tu décris ton besoin.  2. L\'équipe étudie ta demande et te met en relation avec un mentor.  3. Tu suis l\'avancement et la réponse ici. Tes demandes sont privées.',
          ),
          const SizedBox(height: 20),
          data.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('Erreur : $e'),
            data: (list) => list.isEmpty
                ? const EmptyBox(
                    icon: Icons.school_outlined,
                    text: 'Tu n\'as pas encore fait de demande.',
                  )
                : Column(
                    children: [
                      for (var i = 0; i < list.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: FadeSlideIn(
                            delay: Duration(milliseconds: 60 * i),
                            child: _RequestCard(
                              r: list[i],
                              onCancel: () => _cancel(context, ref, list[i]),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final MentorRequest r;
  final VoidCallback onCancel;
  const _RequestCard({required this.r, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Pill(
                        mentorKinds[r.kind] ?? r.kind,
                        icon: Icons.school_rounded,
                      ),
                      StatusBadge(
                        text: mentorStatuses[r.status] ?? r.status,
                        color: statusColor(r.status),
                      ),
                    ],
                  ),
                ),
                if (r.status == 'pending')
                  IconButton(
                    tooltip: 'Annuler la demande',
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: onCancel,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(r.title, style: Theme.of(context).textTheme.titleMedium),
            if (r.domain != null) ...[
              const SizedBox(height: 4),
              Text(r.domain!, style: TextStyle(color: muted, fontSize: 13)),
            ],
            const SizedBox(height: 8),
            Text(r.description, style: TextStyle(color: muted, height: 1.5)),
            const SizedBox(height: 8),
            Text(
              'Envoyée ${timeAgo(r.createdAt)}',
              style: TextStyle(color: muted, fontSize: 12.5),
            ),
            if (r.adminNote != null) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Réponse de l\'équipe',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SelectableText(
                      r.adminNote!,
                      style: const TextStyle(height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
