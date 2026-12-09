// "Jadval" bo'limi: o'qituvchi dars jadvali ko'rinishida.
// Qatorlar - dars raqami, ustunlar - kunlar, katakda kirish va chiqish vaqti.

import 'package:flutter/material.dart';

import 'ble.dart';
import 'models.dart';
import 'raw_bells.dart';
import 'theme.dart';
import 'timetable.dart';
import 'week_editor.dart';
import 'widgets.dart';

class ScheduleTab extends StatefulWidget {
  const ScheduleTab({super.key});

  @override
  State<ScheduleTab> createState() => _ScheduleTabState();
}

class _ScheduleTabState extends State<ScheduleTab> {
  int? _day; // tanaffuslar ro'yxati uchun tanlangan kun

  int _today() {
    final w = sv(ble.status, 'w');
    final i = kDowFull.indexOf(w);
    return i < 0 ? 1 : i;
  }

  void _editDays(Set<int> days, Week week) {
    int src = days.length == 1 ? days.first : 1;
    if (week.of(src).isEmpty) {
      for (final d in [1, 2, 3, 4, 5, 6, 0]) {
        if (week.of(d).isNotEmpty) {
          src = d;
          break;
        }
      }
    }
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => WeekEditor(days: days, initial: [for (final l in week.of(src)) l.copy()]),
    ));
  }

  Future<void> _pickDay(Week week) async {
    final c = C.of(context);
    final dw = await showModalBottomSheet<int>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Qaysi kunni o‘zgartirasiz?', style: disp(18)),
            const SizedBox(height: 10),
            for (final d in [1, 2, 3, 4, 5, 6, 0])
              InkWell(
                onTap: () => Navigator.pop(ctx, d),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(children: [
                    Expanded(child: Text(kDowFull[d], style: const TextStyle(fontSize: 16))),
                    Text(week.of(d).isEmpty ? 'dars yo‘q' : '${week.of(d).length} soat',
                        style: TextStyle(color: c.muted)),
                    const SizedBox(width: 6),
                    Icon(Icons.chevron_right, color: c.muted),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
    if (dw != null && mounted) _editDays({dw}, week);
  }

  void _openCell(Week week, int dw, int i) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => LessonSheet(week: week.copy(), dw: dw, index: i),
    );
  }

  Future<void> _toggleMusic(Bell b) async {
    final nb = b.copy()..m = !b.m;
    final e = await ble.run(nb.toCmd());
    await ble.request({'c': 'sched'});
    if (mounted && e != null) snack(context, e);
  }

  // ---------------- Panjara ----------------
  Widget _grid(Week week, List<int> days) {
    final c = C.of(context);
    final today = _today();
    final rows = week.maxLessons;
    final diffBg = c.hot.withAlpha(34);

    // har bir qator uchun eng ko'p uchraydigan vaqt (farq qiluvchi kunlar ajratib ko'rsatiladi)
    final mode = <int, String>{};
    for (int i = 0; i < rows; i++) {
      final cnt = <String, int>{};
      for (final d in days) {
        final l = week.of(d);
        if (i < l.length) cnt['${l[i].s}-${l[i].e}'] = (cnt['${l[i].s}-${l[i].e}'] ?? 0) + 1;
      }
      String best = '';
      int bc = 0;
      cnt.forEach((k, v) {
        if (v > bc) {
          bc = v;
          best = k;
        }
      });
      mode[i] = best;
    }

    Widget head(int d) => InkWell(
          onTap: () => _editDays({d}, week),
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 38,
            child: Center(
              child: Text(kDowShort[d],
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: d == today ? c.hot : c.ink,
                    decoration: TextDecoration.underline,
                    decorationColor: c.line,
                  )),
            ),
          ),
        );

    Widget cell(int d, int i) {
      final l = week.of(d);
      if (i >= l.length) {
        return InkWell(
          onTap: () => _openCell(week, d, i),
          child: const SizedBox(height: 50),
        );
      }
      final x = l[i];
      final diff = mode[i] != '${x.s}-${x.e}';
      return Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          color: diff ? diffBg : c.coldBg,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => _openCell(week, d, i),
            child: SizedBox(
              height: 46,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(mm(x.s), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.ink)),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(mm(x.e), style: TextStyle(fontSize: 12, color: c.muted)),
                ),
              ]),
            ),
          ),
        ),
      );
    }

    return Table(
      columnWidths: const {0: FixedColumnWidth(28)},
      defaultColumnWidth: const FlexColumnWidth(),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      border: TableBorder(horizontalInside: BorderSide(color: c.line.withAlpha(140))),
      children: [
        TableRow(children: [
          SizedBox(height: 38, child: Center(child: Text('#', style: TextStyle(color: c.muted, fontSize: 13)))),
          for (final d in days) head(d),
        ]),
        for (int i = 0; i < rows; i++)
          TableRow(children: [
            Center(child: Text('${i + 1}', style: disp(14, color: c.muted))),
            for (final d in days) cell(d, i),
          ]),
        TableRow(children: [
          SizedBox(height: 40, child: Center(child: Icon(Icons.functions, size: 16, color: c.muted))),
          for (final d in days)
            SizedBox(
              height: 40,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('${week.of(d).length}', style: disp(14, color: c.ink)),
                Text('soat', style: TextStyle(fontSize: 10.5, color: c.muted)),
              ]),
            ),
        ]),
      ],
    );
  }

  // ---------------- Tanlangan kundagi qo'ng'iroqlar ----------------
  Widget _dayBells(int dw) {
    final c = C.of(context);
    final list = ble.bells.where((b) => (b.d & (1 << dw)) != 0).toList()
      ..sort((a, b) => a.startMin.compareTo(b.startMin));
    if (list.isEmpty) {
      return Group(children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Text('${kDowFull[dw]} kuni qo‘ng‘iroq yo‘q', style: TextStyle(color: c.muted)),
        ),
      ]);
    }
    return Group(children: [
      for (final b in list)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            Icon(b.isBreak ? Icons.free_breakfast_outlined : Icons.notifications_none, size: 20, color: c.cold),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  b.isBreak ? 'Chiqish ${hhmm(b.sh, b.sm)}  ·  kirish ${hhmm(b.eh, b.em)}' : hhmm(b.sh, b.sm),
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
                Text(
                  b.isBreak ? '${b.title} · ${b.endMin - b.startMin} daq' : b.title,
                  style: TextStyle(color: c.muted, fontSize: 13),
                ),
              ]),
            ),
            if (b.isBreak)
              IconButton(
                tooltip: 'Tanaffusda musiqa',
                onPressed: () => _toggleMusic(b),
                icon: Icon(b.m ? Icons.music_note : Icons.music_off_outlined, color: b.m ? c.cold : c.line),
              ),
          ]),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ble,
      builder: (context, _) {
        final c = C.of(context);
        final week = Week.fromBells(ble.bells);
        final days = [1, 2, 3, 4, 5, 6, if (week.usesSunday) 0];
        final sel = _day ?? _today();

        return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            children: [
              const PageHeader('Jadval'),
              Text(
                'Katakda darsga kirish va chiqish vaqti. Katakni bosib bitta darsni, kun nomini bosib butun kunni o‘zgartiring.',
                style: TextStyle(color: c.muted, fontSize: 14),
              ),
              const SizedBox(height: 14),
              if (week.maxLessons == 0)
                EmptyCard(
                  icon: Icons.schedule,
                  title: 'Jadval bo‘sh',
                  text: 'Dars vaqtlarini bir marta sozlang — hamma kunlarga bir yo‘la yoziladi.',
                  action: DarkButton('Umumiy jadvalni sozlash', onTap: () => _editDays({1, 2, 3, 4, 5, 6}, week)),
                )
              else
                Group(
                  padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
                  divided: false,
                  children: [_grid(week, days)],
                ),
              if (week.maxLessons > 0) ...[
                const SizedBox(height: 8),
                Row(children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(color: c.hot.withAlpha(34), borderRadius: BorderRadius.circular(3)),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text('boshqa kunlardan farq qiladigan vaqt',
                        style: TextStyle(color: c.muted, fontSize: 12.5)),
                  ),
                ]),
              ],
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                  child: DarkButton('Umumiy jadval',
                      icon: Icons.tune, onTap: () => _editDays({1, 2, 3, 4, 5, 6}, week)),
                ),
                const SizedBox(width: 10),
                Expanded(child: OutlineBtn('Bitta kun', icon: Icons.today_outlined, onTap: () => _pickDay(week))),
              ]),

              // ---------- Tanaffuslar ----------
              const GroupTitle('Tanaffusga chiqish va kirish'),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (final d in [1, 2, 3, 4, 5, 6, 0])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(kDowShort[d]),
                        selected: d == sel,
                        showCheckmark: false,
                        selectedColor: c.coldBg,
                        backgroundColor: c.surface,
                        side: BorderSide(color: d == sel ? c.cold : c.line),
                        labelStyle: TextStyle(color: d == sel ? c.cold : c.ink, fontWeight: FontWeight.w600),
                        onSelected: (_) => setState(() => _day = d),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 10),
              _dayBells(sel),
              const SizedBox(height: 10),
              Center(
                child: TextButton(
                  onPressed: () =>
                      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RawBellsPage())),
                  child: Text('Barcha qo‘ng‘iroqlar ro‘yxati (${ble.bells.length})',
                      style: TextStyle(color: c.muted, decoration: TextDecoration.underline)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ================================================================
//  Bitta darsni o'zgartirish (katak bosilganda)
// ================================================================
class LessonSheet extends StatefulWidget {
  final Week week;
  final int dw;
  final int index;
  const LessonSheet({super.key, required this.week, required this.dw, required this.index});

  @override
  State<LessonSheet> createState() => _LessonSheetState();
}

class _LessonSheetState extends State<LessonSheet> {
  late final bool _isNew = widget.index >= widget.week.of(widget.dw).length;
  late int s, e;
  bool _allDays = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final l = widget.week.of(widget.dw);
    if (!_isNew) {
      s = l[widget.index].s;
      e = l[widget.index].e;
    } else {
      // yangi dars: boshqa kunlardagi shu qatordan yoki oxirgi darsdan keyin
      int? ss, ee;
      for (final d in [1, 2, 3, 4, 5, 6, 0]) {
        final o = widget.week.of(d);
        if (widget.index < o.length) {
          ss = o[widget.index].s;
          ee = o[widget.index].e;
          break;
        }
      }
      if (ss == null && l.isNotEmpty) {
        ss = l.last.e + 5;
        ee = ss + 45;
      }
      s = ss ?? 8 * 60;
      e = ee ?? s + 45;
    }
  }

  Future<void> _pick(bool start) async {
    final v = start ? s : e;
    final r = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: v ~/ 60, minute: v % 60),
      helpText: start ? 'Darsga kirish' : 'Darsdan chiqish',
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (r == null) return;
    setState(() {
      final nv = r.hour * 60 + r.minute;
      if (start) {
        final len = e - s;
        s = nv;
        if (s + len < 24 * 60) e = s + len;
      } else {
        e = nv;
      }
    });
  }

  Iterable<int> _targetDays() {
    if (!_allDays) return [widget.dw];
    final w = widget.week;
    // hamma kunlarda: shu dars bor kunlar (yangi bo'lsa - darslari shu raqamgacha bo'lgan kunlar)
    return [1, 2, 3, 4, 5, 6, 0].where((d) {
      final n = w.of(d).length;
      return _isNew ? (n == widget.index && n > 0) || d == widget.dw : n > widget.index;
    });
  }

  Future<void> _apply({bool delete = false}) async {
    final w = widget.week;
    for (final d in _targetDays().toList()) {
      final l = [...w.of(d)];
      if (delete) {
        if (widget.index < l.length) l.removeAt(widget.index);
      } else if (widget.index < l.length) {
        l[widget.index] = Lesson(s, e);
      } else {
        l.add(Lesson(s, e));
      }
      l.sort((a, b) => a.s.compareTo(b.s));
      if (l.isEmpty) {
        w.days.remove(d);
      } else {
        w.days[d] = l;
      }
    }
    setState(() => _saving = true);
    final err = await saveWeek(w);
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      snack(context, err);
      return;
    }
    Navigator.pop(context);
    snack(context, delete ? 'Dars o‘chirildi' : 'Saqlandi');
  }

  Widget _timeBox(String label, int v, VoidCallback onTap) {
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
          child: Text(mm(v), style: disp(30, color: c.ink)),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.paddingOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${kDowFull[widget.dw]}, ${widget.index + 1}-dars', style: disp(19)),
        if (_isNew)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('Yangi dars qo‘shiladi', style: TextStyle(color: c.muted, fontSize: 14)),
          ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: _timeBox('Kirish', s, () => _pick(true))),
          const SizedBox(width: 10),
          Expanded(child: _timeBox('Chiqish', e, () => _pick(false))),
        ]),
        const SizedBox(height: 6),
        Text('Dars uzunligi: ${e - s} daqiqa', style: TextStyle(color: c.muted, fontSize: 13)),
        const SizedBox(height: 14),
        Seg<bool>(
          options: const [(false, 'Faqat shu kun', null), (true, 'Hamma kunlarda', null)],
          value: _allDays,
          onChanged: (v) => setState(() => _allDays = v),
        ),
        const SizedBox(height: 20),
        Row(children: [
          if (!_isNew) ...[
            TextButton(
              onPressed: _saving ? null : () => _apply(delete: true),
              child: Text('O‘chirish', style: TextStyle(color: c.danger)),
            ),
            const SizedBox(width: 6),
          ],
          Expanded(child: DarkButton(_isNew ? 'Qo‘shish' : 'Saqlash', busy: _saving, onTap: () => _apply())),
        ]),
      ]),
    );
  }
}
