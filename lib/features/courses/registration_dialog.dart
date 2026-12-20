import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../membership/membership_data.dart';
import 'courses_data.dart';

Future<void> showRegistrationDialog(BuildContext context, Course course) =>
    showDialog(
      context: context,
      builder: (_) => _RegistrationDialog(course: course),
    );

class _RegistrationDialog extends ConsumerStatefulWidget {
  final Course course;
  const _RegistrationDialog({required this.course});
  @override
  ConsumerState<_RegistrationDialog> createState() =>
      _RegistrationDialogState();
}

class _RegistrationDialogState extends ConsumerState<_RegistrationDialog> {
  bool _loading = false;

  Future<void> _whatsapp(String number) async {
    final c = widget.course;
    final user = sb.auth.currentUser;
    final name = (user?.userMetadata?['full_name'] as String?) ?? '';
    final disc = ref.read(myDiscountProvider).value ?? 0;
    final priceTxt = disc > 0
        ? '${discountedLabel(c, disc)} (tarif membre -$disc %)'
        : c.priceLabel;
    final text =
        'Bonjour, je souhaite m\'inscrire à la formation '
        '« ${c.title} » ($priceTxt).\n'
        'Nom : $name\nEmail : ${user?.email ?? ''}';
    final digits = number.replaceAll(RegExp(r'[^0-9]'), '');
    final messenger = ScaffoldMessenger.of(context);

    // On ouvre WhatsApp tout de suite : le navigateur bloque les
    // ouvertures de fenêtre faites après une attente réseau.
    launchUrl(
      Uri.parse('https://wa.me/$digits?text=${Uri.encodeComponent(text)}'),
      webOnlyWindowName: '_blank',
    );

    setState(() => _loading = true);
    try {
      await sb.rpc(
        'request_enrollment',
        params: {'p_course_id': c.id, 'p_method': 'whatsapp'},
      );
      ref.invalidate(myRequestsProvider);
      if (mounted) Navigator.pop(context);
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Demande envoyée. Ton accès sera activé dès validation du paiement.',
          ),
        ),
      );
    } on PostgrestException catch (e) {
      if (mounted) setState(() => _loading = false);
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.course;
    final number = ref.watch(whatsappNumberProvider).value;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final disc = ref.watch(myDiscountProvider).value ?? 0;

    return AlertDialog(
      title: Text(
        disc > 0
            ? 'S\'inscrire · ${discountedLabel(c, disc)}'
            : 'S\'inscrire · ${c.priceLabel}',
      ),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              c.title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            if (disc > 0) ...[
              const SizedBox(height: 6),
              Text(
                'Tarif membre -$disc % appliqué (au lieu de ${c.priceLabel}).',
                style: const TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              'Choisis ton mode de paiement :',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 16),
            _Option(
              icon: Icons.chat_rounded,
              color: const Color(0xFF25D366),
              title: 'Payer via WhatsApp',
              subtitle: 'Écris-nous sur WhatsApp, on t\'explique comment payer. Ton accès est activé dès validation.',
              onTap: (_loading || number == null || number.isEmpty)
                  ? null
                  : () => _whatsapp(number),
            ),
            const SizedBox(height: 12),
            const _Option(
              icon: Icons.credit_card_rounded,
              color: Colors.grey,
              title: 'Carte bancaire / paiement en ligne',
              subtitle: 'Bientôt disponible.',
              onTap: null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fermer'),
        ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title, subtitle;
  final VoidCallback? onTap;
  const _Option({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Opacity(
      opacity: onTap == null ? 0.55 : 1,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: muted,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onTap != null) const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
