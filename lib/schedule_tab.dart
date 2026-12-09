// "Jadval" bo'limi: dars jadvali ko'rinishidagi panjara + tahrirlash oynasi

import 'package:flutter/material.dart';

import 'ble.dart';
import 'models.dart';
import 'widgets.dart';

class ScheduleTab extends StatelessWidget {
  const ScheduleTab({super.key});

  Future<void> _menu(BuildContext context, String v) async {
    if (v == 'refresh') {
      await ble.request({'c': 'sched'});
    } else if (v == 'seed') {
      final ok = await confirm(context, 'Namunaviy jadval',
          "Hozirgi jadval o'chirilib, o'rniga 23-maktabning tayyor jadvali (1- va 2-navbat) yoziladi.",
          ok: 'Tiklash');
      if (!ok) return;
      final e = await ble.run({'c': 'seed'});
      await ble.request({'c': 'sched'});
      if (context.mounted) snack(context, e ?? 'Namunaviy jadval tiklandi');
    } else if (v == 'wipe') {
      final ok = await confirm(context, "Hammasini o'chirish",
          "Jadvaldagi barcha qo'ng'iroqlar o'chiriladi. Davom etasizmi?",
          ok: "O'chirish");
      if (!ok) return;
      final e = await ble.run({'c': 'wipe'});
      await ble.request({'c': 'sched'});
      if (context.mounted) snack(context, e ?? 'Jadval tozalandi');
    }
  }

  void _open(BuildContext context, Bell? b) {
    if (b == null && ble.bells.length >= ble.maxBells) {
      snack(context, 'Jadval to‘la (${ble.maxBells} ta)');
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => BellEditor(bell: b?.copy() ?? Bell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ble,
      builder: (context, _) {
        final t = Theme.of(context);
        final cs = t.colorScheme;
        final list = [...ble.bells]..sort((a, b) => a.startMin.compareTo(b.startMin));

        Widget cell(Widget child, {VoidCallback? onTap}) {
          final c = SizedBox(height: 52, child: Center(child: child));
          return onTap == null ? c : TableRowInkWell(onTap: onTap, child: c);
        }

        final table = Table(
          border: TableBorder.all(color: cs.outlineVariant),
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          columnWidths: const {0: FixedColumnWidth(132), 1: FixedColumnWidth(34)},
          defaultColumnWidth: const FixedColumnWidth(36),
          children: [
            TableRow(
              decoration: BoxDecoration(color: cs.surfaceContainerHighest),
              children: [
                cell(Text('Vaqt / nomi', style: t.textTheme.labelMedium)),
                cell(Icon(Icons.music_note, size: 16, color: cs.primary)),
                for (final dw in kColDow) cell(Text(kDowShort[dw], style: t.textTheme.labelMedium)),
              ],
            ),
            for (final b in list)
              TableRow(children: [
                cell(
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(b.timeText, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(
                          b.isBreak ? b.title : '${b.title} (oddiy)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  onTap: () => _open(context, b),
                ),
                cell(
                  (b.isBreak && b.m)
                      ? Text(b.t == 0 ? '♫R' : '♫${b.t}', style: TextStyle(color: cs.tertiary, fontSize: 12))
                      : Text('·', style: TextStyle(color: cs.outline)),
                  onTap: () => _open(context, b),
                ),
                for (final dw in kColDow)
                  cell(
                    (b.d & (1 << dw)) != 0
                        ? Icon(Icons.check, size: 20, color: cs.primary)
                        : Text('·', style: TextStyle(color: cs.outline)),
                    onTap: () => _open(context, b),
                  ),
              ]),
          ],
        );

        return Scaffold(
          body: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
              child: Row(children: [
                Expanded(
                  child: Text("Qo'ng'iroqlar jadvali · ${list.length}/${ble.maxBells}",
                      style: t.textTheme.titleMedium),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) => _menu(context, v),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'refresh', child: Text('Yangilash')),
                    PopupMenuItem(value: 'seed', child: Text('Namunaviy jadvalni tiklash')),
                    PopupMenuItem(value: 'wipe', child: Text("Hammasini o'chirish")),
                  ],
                ),
              ]),
            ),
            Expanded(
              child: list.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          "Hozircha yozuv yo'q.\n«Qo'shish» tugmasini bosing yoki yuqoridagi menyudan namunaviy jadvalni tiklang.",
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        SingleChildScrollView(scrollDirection: Axis.horizontal, child: table),
                        const SizedBox(height: 8),
                        Text('Qatorni bosib tahrirlang. ♫R — tasodifiy musiqa, ♫3 — 3-trek.',
                            style: t.textTheme.bodySmall),
                      ]),
                    ),
            ),
          ]),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _open(context, null),
            icon: const Icon(Icons.add),
            label: const Text("Qo'shish"),
          ),
        );
      },
    );
  }
}

// ================================================================
//  Bitta yozuvni qo'shish / tahrirlash
// ================================================================
class BellEditor extends StatefulWidget {
  final Bell bell;
  const BellEditor({super.key, required this.bell});

  @override
  State<BellEditor> createState() => _BellEditorState();
}

class _BellEditorState extends State<BellEditor> {
  late final Bell b = widget.bell;
  late final TextEditingController _lbl = TextEditingController(text: widget.bell.l);
  bool _saving = false;

  static const _suggest = [
    '1-tanaffus',
    '2-tanaffus',
    'Katta tanaffus',
    'Tushlik',
    'Dars boshi',
    'Darslar tugadi',
  ];

  @override
  void dispose() {
    _lbl.dispose();
    super.dispose();
  }

  Future<void> _pick(bool start) async {
    final init = start ? TimeOfDay(hour: b.sh, minute: b.sm) : TimeOfDay(hour: b.eh, minute: b.em);
    final r = await showTimePicker(
      context: context,
      initialTime: init,
      helpText: start ? (b.isBreak ? 'Tanaffus boshlanishi' : "Qo'ng'iroq vaqti") : 'Tanaffus tugashi',
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (r == null) return;
    setState(() {
      if (start) {
        final dur = b.endMin - b.startMin;
        b.sh = r.hour;
        b.sm = r.minute;
        // tugash vaqtini avtomatik siljitamiz (tanaffus uzunligi saqlanadi)
        final e = b.startMin + (dur > 0 ? dur : 5);
        if (e < 24 * 60) {
          b.eh = e ~/ 60;
          b.em = e % 60;
        }
      } else {
        b.eh = r.hour;
        b.em = r.minute;
      }
    });
  }

  Future<void> _save() async {
    b.l = _lbl.text.trim();
    if (b.d == 0) {
      snack(context, 'Kamida bitta kunni tanlang');
      return;
    }
    if (b.isBreak && b.endMin <= b.startMin) {
      snack(context, "Tugash vaqti boshlanishdan keyin bo'lishi kerak");
      return;
    }
    setState(() => _saving = true);
    final e = await ble.run(b.toCmd());
    if (e == null) await ble.request({'c': 'sched'});
    if (!mounted) return;
    setState(() => _saving = false);
    if (e != null) {
      snack(context, e);
      return;
    }
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await confirm(context, "O'chirish", "«${b.title}» (${b.timeText}) o'chirilsinmi?", ok: "O'chirish");
    if (!ok) return;
    setState(() => _saving = true);
    final e = await ble.run({'c': 'delbrk', 'i': b.i});
    await ble.request({'c': 'sched'});
    if (!mounted) return;
    setState(() => _saving = false);
    if (e != null) {
      snack(context, e);
      return;
    }
    Navigator.pop(context);
  }

  Widget _timeTile(String label, String value, VoidCallback onTap) {
    final t = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        child: Text(value, style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final editing = b.i >= 0;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(editing ? 'Tahrirlash' : "Yangi qo'ng'iroq", style: t.textTheme.titleLarge),
          const SizedBox(height: 12),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Tanaffus'), icon: Icon(Icons.free_breakfast)),
              ButtonSegment(value: 1, label: Text("Oddiy qo'ng'iroq"), icon: Icon(Icons.notifications)),
            ],
            selected: {b.k},
            onSelectionChanged: (v) => setState(() => b.k = v.first),
          ),
          const SizedBox(height: 6),
          Text(
            b.isBreak
                ? "Tanaffus: boshida zvonok → musiqa → oxirida zvonok. Usilitel oldindan yoqiladi."
                : "Oddiy qo'ng'iroq: faqat bir marta zvonok chalinadi (masalan dars boshi).",
            style: t.textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _lbl,
            maxLength: 19,
            decoration: const InputDecoration(labelText: 'Nomi', border: OutlineInputBorder()),
          ),
          Wrap(spacing: 6, runSpacing: 0, children: [
            for (final s in _suggest)
              ActionChip(
                label: Text(s),
                onPressed: () => setState(() => _lbl.text = s),
              ),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: _timeTile(b.isBreak ? 'Boshlanishi' : 'Vaqti', hhmm(b.sh, b.sm), () => _pick(true)),
            ),
            if (b.isBreak) ...[
              const SizedBox(width: 10),
              Expanded(child: _timeTile('Tugashi', hhmm(b.eh, b.em), () => _pick(false))),
            ],
          ]),
          if (b.isBreak && b.endMin > b.startMin)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('Uzunligi: ${b.endMin - b.startMin} daqiqa', style: t.textTheme.bodySmall),
            ),
          if (b.isBreak) ...[
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tanaffusda musiqa chalinsin'),
              value: b.m,
              onChanged: (v) => setState(() => b.m = v),
            ),
            if (b.m)
              DropdownButton<int>(
                isExpanded: true,
                value: b.t,
                items: [
                  for (int n = 0; n <= 30; n++)
                    DropdownMenuItem(value: n, child: Text(ble.trackLabel(n), overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => b.t = v ?? 0),
              ),
          ],
          const SizedBox(height: 12),
          Text('Kunlar', style: t.textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final dw in kColDow)
              FilterChip(
                label: Text(kDowShort[dw]),
                selected: (b.d & (1 << dw)) != 0,
                onSelected: (v) => setState(() => b.d = v ? (b.d | (1 << dw)) : (b.d & ~(1 << dw))),
              ),
          ]),
          const SizedBox(height: 4),
          Wrap(spacing: 4, children: [
            TextButton(onPressed: () => setState(() => b.d = kDaysSchool), child: const Text("O'quv kunlari (Du–Sh)")),
            TextButton(onPressed: () => setState(() => b.d = kDaysWork), child: const Text('Du–Ju')),
            TextButton(onPressed: () => setState(() => b.d = kDaysAll), child: const Text('Har kuni')),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            if (editing) ...[
              OutlinedButton.icon(
                onPressed: _saving ? null : _delete,
                icon: const Icon(Icons.delete_outline),
                label: const Text("O'chirish"),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save),
                label: Text(editing ? 'Saqlash' : "Qo'shish"),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
