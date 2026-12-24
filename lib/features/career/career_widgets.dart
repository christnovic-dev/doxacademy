import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import 'career_data.dart';

class CareerScroll extends StatelessWidget {
  final Widget child;
  final Future<void> Function() onRefresh;
  const CareerScroll({super.key, required this.child, required this.onRefresh});

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRefresh,
    child: SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: child,
        ),
      ),
    ),
  );
}

class CertificateCard extends StatelessWidget {
  final Certificate cert;
  const CertificateCard({super.key, required this.cert});

  @override
  Widget build(BuildContext context) {
    final soft = Colors.white.withValues(alpha: 0.78);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: AppColors.gradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.school_rounded, color: Colors.white, size: 22),
                    SizedBox(width: 8),
                    Text(
                      'doxAcademy',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  'CERTIFICAT DE RÉUSSITE',
                  style: TextStyle(color: soft, fontSize: 12, letterSpacing: 2),
                ),
                const SizedBox(height: 8),
                Text(
                  cert.holderName,
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 8),
                Text(
                  'a terminé avec succès la formation',
                  style: TextStyle(color: soft),
                ),
                const SizedBox(height: 2),
                Text(
                  cert.courseTitle,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 14),
                Text(
                  'Délivré le ${formatDay(cert.issuedAt)} ${cert.issuedAt.year} · ${cert.code}',
                  style: TextStyle(color: soft, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: QrImageView(
              data: cert.verifyUrl,
              size: 84,
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }
}

class JobsTab extends ConsumerWidget {
  const JobsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobsAsync = ref.watch(jobsProvider);
    final applicationsAsync = ref.watch(myJobAppsProvider);

    // Compatible avec les versions courantes de Riverpod.
    final applications = applicationsAsync.when(
      data: (value) => value,
      loading: () => <String, String>{},
      error: (error, stack) => <String, String>{},
    );

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(jobsProvider);
        ref.invalidate(myJobAppsProvider);
        await ref.read(jobsProvider.future);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: jobsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(50),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stack) =>
                  _jobsError(context, ref, error.toString()),
              data: (jobs) {
                final activeJobs = jobs.where((job) => job.isActive).toList();

                if (activeJobs.isEmpty) {
                  return _jobsEmpty();
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Opportunités professionnelles',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Découvre les opportunités et fais avancer ta carrière.',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 24),

                    _jobStat(
                      '${activeJobs.length}',
                      'Opportunités',
                      Icons.work_outline_rounded,
                    ),

                    const SizedBox(height: 22),

                    ...activeJobs.map((job) {
                      final applicationStatus = applications[job.id];

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _JobCard(
                          job: job,
                          applicationStatus: applicationStatus,
                          onApply: () => _showApplyDialog(context, ref, job),
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _jobsError(BuildContext context, WidgetRef ref, String error) {
    return Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        children: [
          const Icon(Icons.error_outline, size: 42, color: Colors.red),
          const SizedBox(height: 12),
          const Text('Impossible de charger les opportunités.'),
          const SizedBox(height: 12),
          Text(
            error,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () {
              ref.invalidate(jobsProvider);
            },
            child: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }

  Widget _jobsEmpty() {
    return const Padding(
      padding: EdgeInsets.all(50),
      child: Column(
        children: [
          Icon(Icons.work_off_outlined, size: 55, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            'Aucune opportunité disponible',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
          ),
          SizedBox(height: 8),
          Text(
            'Les nouvelles opportunités seront affichées ici.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _jobStat(String value, String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(label, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showApplyDialog(
    BuildContext context,
    WidgetRef ref,
    Job job,
  ) async {
    final messageController = TextEditingController();
    final contactController = TextEditingController();
    final cvController = TextEditingController();

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Postuler à cette opportunité'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                job.title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 18),

              TextField(
                controller: messageController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Message de motivation',
                  hintText: 'Présente brièvement ta motivation...',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 12),

              TextField(
                controller: contactController,
                decoration: const InputDecoration(
                  labelText: 'Contact (email ou téléphone)',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 12),

              TextField(
                controller: cvController,
                decoration: const InputDecoration(
                  labelText: 'Lien vers ton CV (facultatif)',
                  hintText: 'https://...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
            },
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              if (contactController.text.trim().isEmpty) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('Veuillez renseigner votre contact.'),
                  ),
                );
                return;
              }

              Navigator.pop(dialogContext, {
                'message': messageController.text.trim(),
                'contact': contactController.text.trim(),
                'cv': cvController.text.trim(),
              });
            },
            child: const Text('Envoyer ma candidature'),
          ),
        ],
      ),
    );

    messageController.dispose();
    contactController.dispose();
    cvController.dispose();

    if (result == null) return;

    try {
      await applyToJob(
        job.id,
        result['message'] ?? '',
        result['contact'] ?? '',
        result['cv'] ?? '',
      );

      ref.invalidate(jobsProvider);
      ref.invalidate(myJobAppsProvider);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Votre candidature a été envoyée.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Erreur : $e')));
      }
    }
  }
}

class _JobCard extends StatelessWidget {
  final Job job;
  final String? applicationStatus;
  final VoidCallback onApply;

  const _JobCard({
    required this.job,
    required this.applicationStatus,
    required this.onApply,
  });

  @override
  Widget build(BuildContext context) {
    final kind = jobKinds[job.kind] ?? job.kind;
    final hasApplied = applicationStatus != null;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.business_center_rounded,
                  color: AppColors.primary,
                  size: 25,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      job.company,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _tag(kind),
              if (job.remote) _tag('Télétravail'),
              if (job.location != null && job.location!.isNotEmpty)
                _tag(job.location!),
              if (job.membersOnly) _tag('Membres uniquement'),
            ],
          ),

          const SizedBox(height: 16),

          Text(
            job.description,
            style: TextStyle(height: 1.5, color: Colors.grey.shade700),
          ),

          const SizedBox(height: 18),

          if (job.deadline != null)
            Row(
              children: [
                Icon(
                  Icons.event_outlined,
                  size: 16,
                  color: Colors.grey.shade600,
                ),
                const SizedBox(width: 6),
                Text(
                  'Date limite : ${formatDay(job.deadline!)}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),

          const SizedBox(height: 18),
          const Divider(),
          const SizedBox(height: 12),

          if (hasApplied)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Candidature : $applicationStatus',
                style: const TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: job.isOpen ? onApply : null,
                icon: const Icon(Icons.send_rounded, size: 17),
                label: const Text('Postuler'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: Colors.grey.shade700,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
