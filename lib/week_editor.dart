// Umumiy (yoki bitta kun uchun) dars jadvalini tuzish

import 'package:flutter/material.dart';

import 'ble.dart';
import 'models.dart';
import 'theme.dart';
import 'timetable.dart';
import 'widgets.dart';

class WeekEditor extends StatefulWidget {
  final Set<int> days; // qaysi kunlarga yoziladi
  final List<Lesson> initial;
  const WeekEditor({super.key, required this.days, required this.initial});

  @override
  State<WeekEditor> createState() => _WeekEditorState();
}

class _WeekEditorState extends State<WeekEditor> {
  late Set<int> _days = {...widget.days};
  late List<Lesson> _lessons = [for (final l in widget.initial) l.copy()];
  late bool _music = _initMusic();
  bool _saving = false;

  // Tez to'ldirish qiymatlari (mavjud jadvaldan taxmin qilinadi)
  late int _first = widget.initial.isNotEmpty ? widget.initial.first.s : 8 * 60;
  late int _count = widget.initial.isNotEmpty ? widget.initial.length : 6;
  late int _len = widget.initial.isNotEmpty ? widget.initial.first.len.clamp(20, 90).toInt() : 45;
  late int _gap = _guessGap();
  late int _bigAfter = _guessBig().$1;
  late int _bigGap = _guessBig().$2;

  bool _initMusic() {
    for (final b in ble.bells) {
      if (b.isBreak && widget.days.any((d) => (b.d & (1 << d)) != 0)) return b.m;
    }
    return true;
  }

  int _guessGap() {
    final l = widget.initial;
    if (l.length < 2) return 5;
    final cnt = <int, int>{};
    for (int i = 0; i + 1 < l.length; i++) {
      final g = l[i + 1].s - l[i].e;
      cnt[g] = (cnt[g] ?? 0) + 1;
    }
    int best = 5, bc = 0;
    cnt.forEach((g, n) {
      if (n > bc) {
        bc = n;
        best = g;
      }
    });
    return best < 1 ? 5 : (best > 30 ? 30 : best);
  }

  (int, int) _guessBig() {
    final l = widget.initial;
    int idx = 0, big = 10;
    final g0 = _guessGap();
    for (int i = 0; i + 1 < l.length; i++) {
      final g = l[i + 1].s - l[i].e;
      if (g > g0 && (idx == 0 || g > big)) {
        idx = i + 1;
        big = g;
      }
    }
    if (idx == 0) return (0, 10);
    return (idx, big > 60 ? 60 : big);
  }

  Future<int?> _pickTime(int v, String help) async {
    final r = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: v ~/ 60, minute: v % 60),
      helpText: help,
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    return r == null ? null : r.hour * 60 + r.minute;
  }

  void _generate() {
    setState(() {
      _lessons = generateLessons(
        first: _first,
        count: _count,
        length: _len,
        gap: _gap < 1 ? 1 : _gap,
        bigAfter: _bigAfter,
        bigGap: _bigGap,
      );
    });
    snack(context, '${_lessons.length} ta dars hosil qilindi. Saqlashni unutmang.');
  }

  void _addLesson() {
    setState(() {
      final s = _lessons.isEmpty ? _first : _lessons.last.e + (_gap < 1 ? 5 : _gap);
      final e = s + _len;
      if (e < 24 * 60) _lessons.add(Lesson(s, e));
    });
  }

  Future<void> _save() async {
    if (_days.isEmpty) {
      snack(context, 'Kamida bitta kunni tanlang');
      return;
    }
    final w = Week.fromBells(ble.bells).copy();
    final sorted = [..._lessons]..sort((a, b) => a.s.compareTo(b.s));
    for (final d in _days) {
      if (sorted.isEmpty) {
        w.days.remove(d);
      } else {
        w.days[d] = [for (final l in sorted) l.copy()];
      }
    }
    setState(() => _saving = true);
    final err = await saveWeek(w, musicDays: _days, music: _music);
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      snack(context, err);
      return;
    }
    Navigator.pop(context);
    snack(context, 'Jadval saqlandi');
  }

  Widget _dayChip(int d) {
    final c = C.of(context);
    final on = _days.contains(d);
    return InkWell(
      onTap: () => setState(() => on ? _days.remove(d) : _days.add(d)),
      customBorder: const CircleBorder(),
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? c.coldBg : Colors.transparent,
          shape: BoxShape.circle,
          border: Border.all(color: on ? c.cold : c.line),
        ),
        child: Text(kDowShort[d],
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: on ? c.cold : c.ink)),
      ),
    );
  }

  Widget _timeChip(int v, VoidCallback onTap) {
    final c = C.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: c.paper,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.line),
        ),
        child: Text(mm(v), style: disp(16, color: c.ink)),
      ),
    );
  }

  String get _title {
    if (_days.length == 1) return kDowFull[_days.first];
    return 'Umumiy jadval';
  }

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    final rows = <Widget>[];
    for (int i = 0; i < _lessons.length; i++) {
      final l = _lessons[i];
      if (i > 0) {
        final g = l.s - _lessons[i - 1].e;
        rows.add(Padding(
          padding: const EdgeInsets.only(left: 44, bottom: 2),
          child: Text(
            g > 0 ? 'tanaffus $g daq${g >= 10 ? ' · katta' : ''}' : 'tanaffus yo‘q!',
            style: TextStyle(fontSize: 12.5, color: g > 0 ? (g >= 10 ? c.hot : c.muted) : c.danger),
          ),
        ));
      }
      rows.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.coldBg, shape: BoxShape.circle),
            child: Text('${i + 1}', style: TextStyle(color: c.cold, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 12),
          _timeChip(l.s, () async {
            final v = await _pickTime(l.s, '${i + 1}-darsga kirish');
            if (v != null) {
              setState(() {
                final len = l.e - l.s;
                l.s = v;
                l.e = v + len < 24 * 60 ? v + len : l.e;
              });
            }
          }),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Text('–', style: TextStyle(color: c.muted))),
          _timeChip(l.e, () async {
            final v = await _pickTime(l.e, '${i + 1}-darsdan chiqish');
            if (v != null) setState(() => l.e = v);
          }),
          const Spacer(),
          IconButton(
            icon: Icon(Icons.close, color: c.muted, size: 20),
            onPressed: () => setState(() => _lessons.removeAt(i)),
          ),
        ]),
      ));
    }

    return SubPage(
      title: _title,
      bottom: DarkButton('Saqlash', busy: _saving, onTap: _save),
      children: [
        Text(
          'Dars vaqtlarini kiriting. Tanaffuslar darslar orasidan o‘zi hisoblanadi: chiqishda zvonok, o‘rtada musiqa, kirishda zvonok.',
          style: TextStyle(color: c.muted, fontSize: 14),
        ),

        const GroupTitle('Qaysi kunlarga yoziladi'),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (final d in [1, 2, 3, 4, 5, 6, 0]) _dayChip(d),
        ]),

        const GroupTitle('Tez to‘ldirish'),
        Group(children: [
          ItemRow('Birinchi dars',
              trailing: _timeChip(_first, () async {
                final v = await _pickTime(_first, 'Birinchi darsga kirish');
                if (v != null) setState(() => _first = v);
              })),
          ItemRow('Darslar soni',
              trailing: MiniStepper(value: _count, min: 1, max: 14, unit: 'ta', onChanged: (v) => setState(() => _count = v))),
          ItemRow('Dars uzunligi',
              trailing: MiniStepper(value: _len, min: 20, max: 90, step: 5, unit: 'daq', onChanged: (v) => setState(() => _len = v))),
          ItemRow('Tanaffus',
              trailing: MiniStepper(value: _gap, min: 1, max: 30, unit: 'daq', onChanged: (v) => setState(() => _gap = v))),
          ItemRow('Katta tanaffus',
              hint: _bigAfter == 0 ? 'yo‘q' : '$_bigAfter-darsdan keyin',
              trailing: MiniStepper(value: _bigAfter, min: 0, max: 13, unit: '-dars', onChanged: (v) => setState(() => _bigAfter = v))),
          ItemRow('Katta tanaffus uzunligi',
              trailing: MiniStepper(
                  value: _bigGap, min: 5, max: 60, step: 5, unit: 'daq', enabled: _bigAfter > 0,
                  onChanged: (v) => setState(() => _bigGap = v))),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: OutlineBtn('Jadvalni hosil qilish', icon: Icons.auto_fix_high, onTap: _generate),
          ),
        ]),

        GroupTitle('Darslar (${_lessons.length})'),
        Group(
          padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
          divided: false,
          children: rows.isEmpty
              ? [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text('Dars yo‘q — bu kunlarda qo‘ng‘iroq chalinmaydi.', style: TextStyle(color: c.muted)),
                  )
                ]
              : rows,
        ),
        const SizedBox(height: 12),
        DashedAddButton('Dars qo‘shish', onTap: _lessons.length >= 14 ? null : _addLesson),

        const GroupTitle('Tanaffus'),
        Group(children: [
          ItemRow('Tanaffuslarda musiqa',
              hint: 'tanlangan kunlardagi barcha tanaffuslar',
              trailing: Switch(value: _music, onChanged: (v) => setState(() => _music = v))),
        ]),
      ],
    );
  }
}
