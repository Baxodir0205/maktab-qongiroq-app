// Bir necha ekranda ishlatiladigan kichik vidjetlar

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void snack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

Future<bool> confirm(BuildContext context, String title, String body,
    {String ok = 'Ha'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Bekor')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ok)),
      ],
    ),
  );
  return r == true;
}

Future<String?> askPin(BuildContext context, {String name = '', String? error}) {
  final c = TextEditingController();
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: const Text('Qurilma paroli'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (name.isNotEmpty) Text(name, style: Theme.of(ctx).textTheme.bodySmall),
          const SizedBox(height: 8),
          TextField(
            controller: c,
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.visiblePassword,
            decoration: InputDecoration(
              labelText: 'Parol',
              helperText: 'Standart parol: 123456788',
              errorText: error,
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Bekor')),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Kirish')),
      ],
    ),
  );
}

class SectionCard extends StatelessWidget {
  final String title;
  final IconData? icon;
  final List<Widget> children;
  const SectionCard({super.key, required this.title, this.icon, required this.children});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              if (icon != null) ...[Icon(icon, size: 20, color: t.colorScheme.primary), const SizedBox(width: 8)],
              Expanded(child: Text(title, style: t.textTheme.titleMedium)),
            ]),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Butun son kiritish maydoni (chegara bilan)
class IntField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final int min;
  final int max;
  final String? suffix;
  final bool enabled;
  final VoidCallback? onChanged;
  const IntField({
    super.key,
    required this.label,
    required this.controller,
    required this.min,
    required this.max,
    this.suffix,
    this.enabled = true,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          labelText: label,
          suffixText: suffix,
          helperText: '$min – $max',
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        onChanged: (_) => onChanged?.call(),
        validator: (s) {
          final v = int.tryParse(s ?? '');
          if (v == null || v < min || v > max) return '$min dan $max gacha son kiriting';
          return null;
        },
      ),
    );
  }
}

/// Holat belgisi (yashil / kulrang / qizil)
class StateChip extends StatelessWidget {
  final String label;
  final bool on;
  final bool bad;
  const StateChip(this.label, {super.key, this.on = false, this.bad = false});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final Color fg = bad ? cs.error : (on ? cs.primary : cs.outline);
    return Chip(
      visualDensity: VisualDensity.compact,
      avatar: Icon(bad ? Icons.error_outline : (on ? Icons.check_circle : Icons.radio_button_unchecked),
          size: 18, color: fg),
      label: Text(label),
    );
  }
}
