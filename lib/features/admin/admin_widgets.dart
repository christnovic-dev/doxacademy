import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/format.dart';
import '../../core/upload.dart';
import '../community/community_data.dart';

// ---------- Utilitaires ----------
void snack(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

Future<void> guarded(BuildContext context, Future<void> Function() fn) async {
  try {
    await fn();
  } on PostgrestException catch (e) {
    if (context.mounted) snack(context, e.message);
  }
}

String? nn(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();

int priceToCents(String s) =>
    ((double.tryParse(s.replaceAll(',', '.')) ?? 0) * 100).round();

String centsToPrice(dynamic cents) {
  final v = ((cents as int?) ?? 0) / 100;
  return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
}

/// Transforme un lien YouTube / Vimeo classique en lien « embed ».
String toEmbedUrl(String input) {
  final u = input.trim();
  final uri = Uri.tryParse(u);
  if (uri == null || u.isEmpty) return u;
  if (uri.host.contains('youtube.com') &&
      uri.path == '/watch' &&
      uri.queryParameters['v'] != null) {
    return 'https://www.youtube.com/embed/${uri.queryParameters['v']}';
  }
  if (uri.host == 'youtu.be' && uri.pathSegments.isNotEmpty) {
    return 'https://www.youtube.com/embed/${uri.pathSegments.first}';
  }
  if (uri.host.contains('vimeo.com') &&
      !uri.host.startsWith('player') &&
      uri.pathSegments.length == 1 &&
      int.tryParse(uri.pathSegments.first) != null) {
    return 'https://player.vimeo.com/video/${uri.pathSegments.first}';
  }
  return u;
}

Future<bool> confirmDelete(BuildContext context, String message) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(message),
        content: const Text('Cette action est définitive.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(120, 46),
              backgroundColor: Colors.red,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    ) ??
    false;

Widget actionIcon(
  IconData icon,
  String tooltip,
  VoidCallback? onTap, {
  Color? color,
}) => IconButton(
  tooltip: tooltip,
  icon: Icon(icon, size: 21, color: color),
  onPressed: onTap,
);

// ---------- Garde admin ----------
class AdminGuard extends ConsumerWidget {
  final Widget child;
  const AdminGuard({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(isAdminProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => const _Denied(),
          data: (ok) => ok ? child : const _Denied(),
        );
  }
}

class _Denied extends StatelessWidget {
  const _Denied();
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.lock_rounded, size: 40),
        const SizedBox(height: 12),
        const Text('Accès réservé aux administrateurs.'),
        TextButton(
          onPressed: () => context.go('/'),
          child: const Text('Accueil'),
        ),
      ],
    ),
  );
}

// ---------- Mise en page ----------
class AdminList extends StatelessWidget {
  final String addLabel;
  final VoidCallback onAdd;
  final Widget child;
  const AdminList({
    super.key,
    required this.addLabel,
    required this.onAdd,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(28),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(200, 48)),
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded),
                label: Text(addLabel),
              ),
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    ),
  );
}

class AdminTile extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final VoidCallback? onTap;
  const AdminTile({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 14)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15.5,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: muted, fontSize: 13),
                        ),
                      ],
                    ],
                  ),
                ),
                ...actions,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------- Dialogue de formulaire générique ----------
enum FieldKind { text, datetime, toggle, image, choice }

class FieldSpec {
  final String key, label;
  final FieldKind kind;
  final int lines;
  final bool required;
  final TextInputType? keyboard;
  final Map<String, String>? options;
  const FieldSpec(
    this.key,
    this.label, {
    this.kind = FieldKind.text,
    this.lines = 1,
    this.required = false,
    this.keyboard,
    this.options,
  });
}

Future<Map<String, dynamic>?> showEditDialog(
  BuildContext context, {
  required String title,
  required List<FieldSpec> fields,
  Map<String, dynamic> initial = const {},
}) => showDialog<Map<String, dynamic>>(
  context: context,
  builder: (_) => _EditDialog(title: title, fields: fields, initial: initial),
);

class _EditDialog extends StatefulWidget {
  final String title;
  final List<FieldSpec> fields;
  final Map<String, dynamic> initial;
  const _EditDialog({
    required this.title,
    required this.fields,
    required this.initial,
  });
  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  final _c = <String, TextEditingController>{};
  final _v = <String, dynamic>{};
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    for (final f in widget.fields) {
      final init = widget.initial[f.key];
      switch (f.kind) {
        case FieldKind.text:
          _c[f.key] = TextEditingController(text: init?.toString() ?? '');
        case FieldKind.datetime:
          _v[f.key] = init as DateTime?;
        case FieldKind.toggle:
          _v[f.key] = init == true;
        case FieldKind.image:
          _v[f.key] = init as String?;
        case FieldKind.choice:
          _v[f.key] = (init as String?) ?? f.options!.keys.first;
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

  Future<void> _upload(String key) async {
    setState(() => _uploading = true);
    try {
      final url = await pickAndUploadImage();
      if (url != null) setState(() => _v[key] = url);
    } catch (e) {
      if (mounted) snack(context, 'Échec de l\'envoi : $e');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _pick(String key) async {
    final base =
        _v[key] as DateTime? ?? DateTime.now().add(const Duration(days: 1));
    final d = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    if (t == null) return;
    setState(
      () => _v[key] = DateTime(d.year, d.month, d.day, t.hour, t.minute),
    );
  }

  void _submit() {
    final out = <String, dynamic>{};
    for (final f in widget.fields) {
      switch (f.kind) {
        case FieldKind.text:
          final t = _c[f.key]!.text.trim();
          if (f.required && t.isEmpty) {
            snack(context, '« ${f.label} » est obligatoire.');
            return;
          }
          out[f.key] = t;
        case FieldKind.datetime:
          if (f.required && _v[f.key] == null) {
            snack(context, '« ${f.label} » est obligatoire.');
            return;
          }
          out[f.key] = _v[f.key];
        case FieldKind.toggle:
          out[f.key] = _v[f.key];
        case FieldKind.image:
          out[f.key] = _v[f.key];
        case FieldKind.choice:
          out[f.key] = _v[f.key];
      }
    }
    Navigator.pop(context, out);
  }

  Widget _field(FieldSpec f) {
    switch (f.kind) {
      case FieldKind.text:
        return TextField(
          controller: _c[f.key],
          keyboardType: f.keyboard,
          minLines: f.lines,
          maxLines: f.lines == 1 ? 1 : f.lines + 3,
          decoration: InputDecoration(
            labelText: f.label,
            alignLabelWithHint: true,
          ),
        );
      case FieldKind.datetime:
        final d = _v[f.key] as DateTime?;
        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _pick(f.key),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: f.label,
              suffixIcon: const Icon(Icons.event_rounded),
            ),
            child: Text(
              d == null ? 'Choisir la date et l\'heure' : formatDayTime(d),
            ),
          ),
        );
      case FieldKind.toggle:
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(f.label),
          value: _v[f.key] == true,
          onChanged: (x) => setState(() => _v[f.key] = x),
        );
      case FieldKind.image:
        final url = _v[f.key] as String?;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(f.label, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            if (url != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  url,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(190, 46),
                  ),
                  onPressed: _uploading ? null : () => _upload(f.key),
                  icon: _uploading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.image_rounded, size: 18),
                  label: Text(
                    url == null ? 'Choisir une image' : 'Changer l\'image',
                  ),
                ),
                if (url != null)
                  TextButton(
                    onPressed: () => setState(() => _v[f.key] = null),
                    child: const Text('Retirer'),
                  ),
              ],
            ),
          ],
        );
      case FieldKind.choice:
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
                    selected: _v[f.key] == e.key,
                    onSelected: (_) => setState(() => _v[f.key] = e.key),
                  ),
              ],
            ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SizedBox(
      width: 520,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 6),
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
        style: FilledButton.styleFrom(minimumSize: const Size(130, 46)),
        onPressed: _uploading ? null : _submit,
        child: const Text('Enregistrer'),
      ),
    ],
  );
}
