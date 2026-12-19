import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme.dart';

void msg(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

Future<void> guard(BuildContext context, Future<void> Function() fn) async {
  try {
    await fn();
  } on PostgrestException catch (e) {
    if (context.mounted) msg(context, e.message);
  }
}

Future<bool> askConfirm(
  BuildContext context,
  String title, {
  String confirm = 'Confirmer',
  bool danger = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(130, 46),
              backgroundColor: danger ? Colors.red : null,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: Text(confirm),
          ),
        ],
      ),
    ) ??
    false;

Color statusColor(String s) => switch (s) {
  'pending' || 'submitted' => Colors.orange,
  'in_review' || 'under_review' || 'open' => Colors.blue,
  'in_progress' => AppColors.primary,
  'matched' || 'accepted' || 'done' => Colors.green,
  'rejected' || 'declined' => Colors.red,
  _ => Colors.grey,
};

// ---------- Petits widgets ----------
class Pill extends StatelessWidget {
  final String text;
  final IconData? icon;
  const Pill(this.text, {super.key, this.icon});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.primary.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: AppColors.primary),
          const SizedBox(width: 4),
        ],
        Text(
          text,
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
            fontSize: 12.5,
          ),
        ),
      ],
    ),
  );
}

class EmptyBox extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyBox({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: muted),
            const SizedBox(height: 10),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: muted),
            ),
          ],
        ),
      ),
    );
  }
}

class InfoCard extends StatelessWidget {
  final IconData icon;
  final String title, text;
  const InfoCard({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: TextStyle(
                    height: 1.5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Corps standard d'un onglet : sous-titre + bouton d'action + contenu.
class TabBody extends StatelessWidget {
  final String subtitle, actionLabel;
  final IconData actionIcon;
  final VoidCallback onAction;
  final Future<void> Function() onRefresh;
  final Widget child;
  const TabBody({
    super.key,
    required this.subtitle,
    required this.actionLabel,
    required this.actionIcon,
    required this.onAction,
    required this.onRefresh,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRefresh,
    child: SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 14,
                runSpacing: 14,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Text(
                      subtitle,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(220, 50),
                    ),
                    onPressed: onAction,
                    icon: Icon(actionIcon),
                    label: Text(actionLabel),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              child,
            ],
          ),
        ),
      ),
    ),
  );
}

// ---------- Formulaire générique ----------
class Fld {
  final String key, label;
  final String? hint;
  final int lines;
  final bool required;
  final int minLength;
  final int? maxLength;
  final Map<String, String>? options; // si défini : choix par puces
  const Fld(
    this.key,
    this.label, {
    this.hint,
    this.lines = 1,
    this.required = false,
    this.minLength = 0,
    this.maxLength,
    this.options,
  });
}

Future<Map<String, String>?> showFormDialog(
  BuildContext context, {
  required String title,
  required List<Fld> fields,
  Map<String, String> initial = const {},
  String? intro,
  String submitLabel = 'Envoyer',
}) => showDialog<Map<String, String>>(
  context: context,
  builder: (_) => _FormDialog(
    title: title,
    fields: fields,
    initial: initial,
    intro: intro,
    submitLabel: submitLabel,
  ),
);

class _FormDialog extends StatefulWidget {
  final String title, submitLabel;
  final String? intro;
  final List<Fld> fields;
  final Map<String, String> initial;
  const _FormDialog({
    required this.title,
    required this.fields,
    required this.initial,
    required this.intro,
    required this.submitLabel,
  });
  @override
  State<_FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<_FormDialog> {
  final _c = <String, TextEditingController>{};
  final _o = <String, String>{};

  @override
  void initState() {
    super.initState();
    for (final f in widget.fields) {
      if (f.options != null) {
        _o[f.key] = widget.initial[f.key] ?? f.options!.keys.first;
      } else {
        _c[f.key] = TextEditingController(text: widget.initial[f.key] ?? '');
      }
    }
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    final out = <String, String>{};
    for (final f in widget.fields) {
      if (f.options != null) {
        out[f.key] = _o[f.key]!;
        continue;
      }
      final t = _c[f.key]!.text.trim();
      if (f.required && t.isEmpty) {
        msg(context, '« ${f.label} » est obligatoire.');
        return;
      }
      if (t.isNotEmpty && t.length < f.minLength) {
        msg(context, '« ${f.label} » : ${f.minLength} caractères minimum.');
        return;
      }
      out[f.key] = t;
    }
    Navigator.pop(context, out);
  }

  Widget _field(Fld f) {
    if (f.options != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(f.label, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in f.options!.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: _o[f.key] == e.key,
                  onSelected: (_) => setState(() => _o[f.key] = e.key),
                ),
            ],
          ),
        ],
      );
    }
    return TextField(
      controller: _c[f.key],
      minLines: f.lines,
      maxLines: f.lines == 1 ? 1 : f.lines + 3,
      maxLength: f.maxLength,
      decoration: InputDecoration(
        labelText: f.label,
        hintText: f.hint,
        alignLabelWithHint: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SizedBox(
      width: 520,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.intro != null) ...[
              SelectableText(
                widget.intro!,
                style: TextStyle(
                  height: 1.5,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
            ],
            const SizedBox(height: 4),
            for (final f in widget.fields)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _field(f),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size(150, 46)),
        onPressed: _submit,
        child: Text(widget.submitLabel),
      ),
    ],
  );
}
