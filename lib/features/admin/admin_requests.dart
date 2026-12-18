import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../community/community_widgets.dart';
import '../courses/courses_data.dart';
import 'admin_data.dart';
import 'admin_widgets.dart';

final adminRequestsProvider = FutureProvider.autoDispose<List<Json>>((
  ref,
) async {
  final rows = await sb
      .from('enrollment_requests')
      .select(
        'id, status, method, created_at, user:profiles(full_name), course:courses(title, price_cents, currency)',
      )
      .order('created_at', ascending: false);
  return List<Json>.from(rows);
});

class AdminRequestsTab extends ConsumerWidget {
  const AdminRequestsTab({super.key});

  Future<void> _review(
    BuildContext context,
    WidgetRef ref,
    Json r,
    bool approve,
  ) async {
    await guarded(context, () async {
      await sb.rpc(
        'review_request',
        params: {'p_id': r['id'], 'p_approve': approve},
      );
      ref.invalidate(adminRequestsProvider);
      ref.invalidate(adminStatsProvider);
      if (context.mounted) {
        snack(context, approve ? 'Inscription validée ✓' : 'Demande refusée');
      }
    });
  }

  Future<void> _editNumber(BuildContext context, WidgetRef ref) async {
    final current = await ref.read(whatsappNumberProvider.future);
    if (!context.mounted) return;
    final v = await showEditDialog(
      context,
      title: 'Numéro WhatsApp',
      fields: const [
        FieldSpec(
          'number',
          'Numéro (format international, sans +)',
          required: true,
          keyboard: TextInputType.phone,
        ),
      ],
      initial: {'number': current ?? ''},
    );
    if (v == null || !context.mounted) return;
    await guarded(context, () async {
      final digits = (v['number'] as String).replaceAll(RegExp(r'[^0-9]'), '');
      await sb.from('app_settings').upsert({
        'key': 'whatsapp_number',
        'value': digits,
      });
      ref.invalidate(whatsappNumberProvider);
      if (context.mounted) snack(context, 'Numéro enregistré');
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(adminRequestsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(220, 46),
                  ),
                  onPressed: () => _editNumber(context, ref),
                  icon: const Icon(Icons.chat_rounded, size: 18),
                  label: const Text('Numéro WhatsApp'),
                ),
              ),
              const SizedBox(height: 16),
              data.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Text('Erreur : $e'),
                data: (all) {
                  final pending = all
                      .where((r) => r['status'] == 'pending')
                      .toList();
                  final others = all
                      .where((r) => r['status'] != 'pending')
                      .toList();
                  if (all.isEmpty) {
                    return const Text('Aucune demande d\'inscription.');
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'En attente (${pending.length})',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 14),
                      if (pending.isEmpty) const Text('Rien à valider.'),
                      for (final r in pending) _tile(context, ref, r),
                      if (others.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        Text(
                          'Historique',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 14),
                        for (final r in others) _tile(context, ref, r),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, WidgetRef ref, Json r) {
    final user = (r['user'] as Map?)?['full_name'] ?? 'Membre';
    final course = r['course'] as Map?;
    final status = r['status'] as String;
    final price = course == null
        ? ''
        : '${centsToPrice(course['price_cents'])} ${course['currency']}';

    return AdminTile(
      leading: const Icon(Icons.how_to_reg_rounded, color: AppColors.primary),
      title: '$user → ${course?['title'] ?? ''}',
      subtitle:
          '$price · ${r['method']} · ${timeAgo(DateTime.parse(r['created_at']).toLocal())}',
      actions: status == 'pending'
          ? [
              actionIcon(
                Icons.check_circle_rounded,
                'Valider (paiement reçu)',
                () => _review(context, ref, r, true),
                color: Colors.green,
              ),
              actionIcon(
                Icons.cancel_rounded,
                'Refuser',
                () => _review(context, ref, r, false),
                color: Colors.red,
              ),
            ]
          : [
              StatusBadge(
                text: status == 'approved' ? 'Validée' : 'Refusée',
                color: status == 'approved' ? Colors.green : Colors.red,
              ),
            ],
    );
  }
}
