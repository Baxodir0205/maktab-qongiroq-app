// Barcha qo'ng'iroqlar ro'yxati (qo'shimcha): har bir qo'ng'iroqni alohida tahrirlash

import 'package:flutter/material.dart';

import 'ble.dart';
import 'models.dart';
import 'theme.dart';
import 'widgets.dart';

class RawBellsPage extends StatelessWidget {
  const RawBellsPage({super.key});

  void _open(BuildContext context, Bell? b) {
    if (b == null && ble.bells.length >= ble.maxBells) {
      snack(context, 'Jadval to‘la (${ble.maxBells} ta)');
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => BellEditor(bell: b?.copy() ?? Bell()),
    );
  }

  Future<void> _seed(BuildContext context) async {
    final ok = await confirm(context, 'Namunaviy jadval',
        "Hozirgi jadval o‘chirilib, o‘rniga 23-maktabning tayyor jadvali (1- va 2-navbat) yoziladi.",
        ok: 'Tiklash');
    if (!ok) return;
    final e = await ble.run({'c': 'seed'});
    await ble.request({'c': 'sched'});
    if (context.mounted) snack(context, e ?? 'Namunaviy jadval tiklandi');
  }

  Future<void> _wipe(BuildContext context) async {
    final ok = await confirm(context, "Hammasini o‘chirish",
        "Jadvaldagi barcha qo‘ng‘iroqlar o‘chiriladi. Davom etasizmi?",
        ok: "O‘chirish", danger: true);
    if (!ok) return;
    final e = await ble.run({'c': 'wipe'});
    await ble.request({'c': 'sched'});
    if (context.mounted) snack(context, e ?? 'Jadval tozalandi');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ble,
      builder: (context, _) {
        final c = C.of(context);
        final list = [...ble.bells]..sort((a, b) => a.startMin.compareTo(b.startMin));
        return SubPage(title: "Qo‘ng‘iroqlar", children: [
          Text(
            "Qurilmadagi barcha qo‘ng‘iroqlar. Odatda dars jadvali orqali sozlanadi, bu yerda alohida qo‘ng‘iroq qo‘shish yoki o‘zgartirish mumkin.",
            style: TextStyle(color: c.muted, fontSize: 14),
          ),
          const SizedBox(height: 14),
          if (list.isEmpty)
            const EmptyCard(icon: Icons.notifications_none, title: "Qo‘ng‘iroq yo‘q", text: "Jadval bo‘sh.")
          else
            Group(children: [
              for (final b in list)
                InkWell(
                  onTap: () => _open(context, b),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(children: [
                      Icon(b.isBreak ? Icons.free_breakfast_outlined : Icons.notifications_none, color: c.cold, size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(b.timeText, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                          Text('${b.title} · ${daysText(b.d)}',
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.muted, fontSize: 13)),
                        ]),
                      ),
                      if (b.isBreak && b.m) Icon(Icons.music_note, size: 18, color: c.cold),
                      Icon(Icons.chevron_right, color: c.muted),
                    ]),
                  ),
                ),
            ]),
          const SizedBox(height: 14),
          DashedAddButton("Alohida qo‘ng‘iroq qo‘shish", onTap: () => _open(context, null)),
          const SizedBox(height: 8),
          Text('${list.length} / ${ble.maxBells}', textAlign: TextAlign.center, style: TextStyle(color: c.muted, fontSize: 13)),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            TextButton(
              onPressed: () => _seed(context),
              child: Text('Namunaviy jadval', style: TextStyle(color: c.muted, decoration: TextDecoration.underline)),
            ),
            Text('·', style: TextStyle(color: c.muted)),
            TextButton(
              onPressed: list.isEmpty ? null : () => _wipe(context),
              child: Text("Hammasini o‘chirish",
                  style: TextStyle(color: list.isEmpty ? c.line : c.danger, decoration: TextDecoration.underline)),
            ),
          ]),
        ]);
      },
    );
  }
}

// ================================================================
//  Bitta yozuvni qo'shish / tahrirlash (pastdan chiqadigan oyna)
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

  static const _suggest = ['1-tanaffus', '2-tanaffus', 'Katta tanaffus', 'Tushlik', 'Dars boshi', 'Darslar tugadi'];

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
      helpText: start ? (b.isBreak ? 'Tanaffus boshlanishi' : "Qo‘ng‘iroq vaqti") : 'Tanaffus tugashi',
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
      snack(context, "Tugash vaqti boshlanishdan keyin bo‘lishi kerak");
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
    final ok = await confirm(context, "O‘chirish", "«${b.title}» (${b.timeText}) o‘chirilsinmi?",
        ok: "O‘chirish", danger: true);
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

  Widget _timeBox(String label, String value, VoidCallback onTap) {
    final c = C.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(color: c.muted, fontSize: 14)),
      const SizedBox(height: 6),
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.paper,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.line),
          ),
          child: Text(value, style: disp(30, color: c.ink)),
        ),
      ),
    ]);
  }

  Widget _chip(String t, bool on, VoidCallback onTap, {double? size}) {
    final c = C.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: size,
        height: size ?? 36,
        padding: size == null ? const EdgeInsets.symmetric(horizontal: 12) : null,
        alignment: size != null ? Alignment.center : null,
        decoration: BoxDecoration(
          color: on ? c.coldBg : Colors.transparent,
          shape: size != null ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: size != null ? null : BorderRadius.circular(18),
          border: Border.all(color: on ? c.cold : c.line),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(t, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: on ? c.cold : c.ink)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    final editing = b.i >= 0;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.paddingOf(context).bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(editing ? 'Tahrirlash' : "Yangi qo‘ng‘iroq", style: disp(19)),
          const SizedBox(height: 14),
          Seg<int>(
            options: const [
              (0, 'Tanaffus', Icons.free_breakfast_outlined),
              (1, "Oddiy qo‘ng‘iroq", Icons.notifications_none),
            ],
            value: b.k,
            onChanged: (v) => setState(() => b.k = v),
          ),
          const SizedBox(height: 8),
          Text(
            b.isBreak
                ? 'Boshida zvonok, keyin musiqa, oxirida yana zvonok. Usilitel oldindan yoqiladi.'
                : "Faqat bir marta zvonok chalinadi (masalan dars boshi).",
            style: TextStyle(color: c.muted, fontSize: 13),
          ),
          const SizedBox(height: 14),
          Text('Nomi', style: TextStyle(color: c.muted, fontSize: 14)),
          const SizedBox(height: 6),
          TextField(
            controller: _lbl,
            maxLength: 19,
            decoration: const InputDecoration(hintText: 'Masalan: Katta tanaffus', counterText: ''),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final s in _suggest) _chip(s, _lbl.text == s, () => setState(() => _lbl.text = s)),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _timeBox(b.isBreak ? 'Boshlanishi' : 'Vaqti', hhmm(b.sh, b.sm), () => _pick(true))),
            if (b.isBreak) ...[
              const SizedBox(width: 10),
              Expanded(child: _timeBox('Tugashi', hhmm(b.eh, b.em), () => _pick(false))),
            ],
          ]),
          if (b.isBreak && b.endMin > b.startMin)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('Uzunligi: ${b.endMin - b.startMin} daqiqa', style: TextStyle(color: c.muted, fontSize: 13)),
            ),
          if (b.isBreak) ...[
            const SizedBox(height: 12),
            Row(children: [
              const Expanded(child: Text('Tanaffusda musiqa chalinsin', style: TextStyle(fontSize: 16))),
              Switch(value: b.m, onChanged: (v) => setState(() => b.m = v)),
            ]),
            if (b.m) ...[
              const SizedBox(height: 4),
              TrackPicker(value: b.t, onChanged: (v) => setState(() => b.t = v)),
            ],
          ],
          const SizedBox(height: 16),
          Text('Kunlar', style: TextStyle(color: c.muted, fontSize: 14)),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            for (final dw in kColDow)
              _chip(kDowShort[dw], (b.d & (1 << dw)) != 0,
                  () => setState(() => b.d = (b.d & (1 << dw)) != 0 ? (b.d & ~(1 << dw)) : (b.d | (1 << dw))),
                  size: 40),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            _chip("O‘quv kunlari", b.d == kDaysSchool, () => setState(() => b.d = kDaysSchool)),
            _chip('Du–Ju', b.d == kDaysWork, () => setState(() => b.d = kDaysWork)),
            _chip('Har kuni', b.d == kDaysAll, () => setState(() => b.d = kDaysAll)),
          ]),
          const SizedBox(height: 20),
          Row(children: [
            if (editing) ...[
              TextButton(
                onPressed: _saving ? null : _delete,
                child: Text("O‘chirish", style: TextStyle(color: c.danger)),
              ),
              const SizedBox(width: 6),
            ],
            Expanded(child: DarkButton(editing ? 'Saqlash' : "Qo‘shish", busy: _saving, onTap: _save)),
          ]),
        ]),
      ),
    );
  }
}
