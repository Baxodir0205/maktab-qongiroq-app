// Dars jadvali modeli.
// Qurilma faqat qo'ng'iroqlarni saqlaydi (oddiy qo'ng'iroq va tanaffus).
// Ilova ulardan har kun uchun darslar ro'yxatini tiklaydi va aksincha:
//   1-dars boshi  -> oddiy qo'ng'iroq
//   darslar orasi -> tanaffus (chiqishda zvonok, musiqa, kirishda zvonok)
//   oxirgi dars   -> oddiy qo'ng'iroq ("Darslar tugadi")

import 'ble.dart';
import 'models.dart';

class Lesson {
  int s; // boshlanishi (kunning daqiqasi)
  int e; // tugashi
  Lesson(this.s, this.e);
  Lesson copy() => Lesson(s, e);
  int get len => e - s;
}

String mm(int m) => hhmm(m ~/ 60, m % 60);

/// Hafta: kun (0 = Yakshanba ... 6 = Shanba) -> darslar
class Week {
  final Map<int, List<Lesson>> days;
  Week(this.days);

  List<Lesson> of(int dw) => days[dw] ?? <Lesson>[];

  int get maxLessons {
    int m = 0;
    for (final l in days.values) {
      if (l.length > m) m = l.length;
    }
    return m;
  }

  bool get usesSunday => of(0).isNotEmpty;

  Week copy() => Week({for (final e in days.entries) e.key: [for (final l in e.value) l.copy()]});

  /// Qurilmadagi qo'ng'iroqlardan darslarni tiklash
  static Week fromBells(List<Bell> bells) {
    final out = <int, List<Lesson>>{};
    for (int dw = 0; dw < 7; dw++) {
      // (vaqt, tur): 0 = tanaffus tugadi (kirish), 1 = oddiy qo'ng'iroq, 2 = tanaffus boshlandi (chiqish)
      final ev = <(int, int)>[];
      for (final b in bells) {
        if (b.d & (1 << dw) == 0) continue;
        if (b.isBreak) {
          ev.add((b.startMin, 2));
          ev.add((b.endMin, 0));
        } else {
          ev.add((b.startMin, 1));
        }
      }
      ev.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
      final lessons = <Lesson>[];
      int? cur;
      for (final e in ev) {
        switch (e.$2) {
          case 1:
            if (cur == null) {
              cur = e.$1;
            } else {
              if (e.$1 > cur) lessons.add(Lesson(cur, e.$1));
              cur = null;
            }
            break;
          case 2:
            if (cur != null && e.$1 > cur) lessons.add(Lesson(cur, e.$1));
            cur = null;
            break;
          case 0:
            cur = e.$1;
            break;
        }
      }
      if (cur != null) {
        final end = cur + 45 < 24 * 60 ? cur + 45 : 24 * 60 - 1;
        if (end > cur) lessons.add(Lesson(cur, end));
      }
      if (lessons.isNotEmpty) out[dw] = lessons;
    }
    return Week(out);
  }

  /// Xatolarni tekshirish: null = hammasi joyida
  String? validate() {
    for (final entry in days.entries) {
      final l = entry.value;
      for (int i = 0; i < l.length; i++) {
        if (l[i].e <= l[i].s) {
          return "${kDowShort[entry.key]}, ${i + 1}-dars: chiqish kirishdan keyin bo'lishi kerak";
        }
        if (i > 0 && l[i].s < l[i - 1].e) {
          return "${kDowShort[entry.key]}, ${i + 1}-dars oldingi dars tugamasdan boshlanyapti";
        }
        if (i > 0 && l[i].s == l[i - 1].e) {
          return "${kDowShort[entry.key]}: ${i}- va ${i + 1}-dars orasida tanaffus yo'q (kamida 1 daqiqa bo'lsin)";
        }
      }
    }
    return null;
  }

  /// Darslardan qurilma qo'ng'iroqlarini hosil qilish.
  /// [old] - avvalgi qo'ng'iroqlar (nom va musiqa sozlamasini saqlab qolish uchun)
  /// [musicFor] - shu kunlardagi tanaffuslar uchun musiqani majburan belgilash
  List<Bell> toBells(List<Bell> old, {Set<int> musicDays = const {}, bool music = true}) {
    final merged = <String, Bell>{};
    final order = <String>[];

    Bell? findOld(int k, int s, int e, int dw) {
      for (final b in old) {
        if (b.k == k && b.startMin == s && (k == 1 || b.endMin == e) && (b.d & (1 << dw)) != 0) return b;
      }
      return null;
    }

    void add(int dw, int k, int s, int e, String label) {
      final o = findOld(k, s, e, dw);
      bool m = false;
      int t = 0;
      if (k == 0) {
        if (musicDays.contains(dw)) {
          m = music;
          t = o?.t ?? 0;
        } else if (o != null) {
          m = o.m;
          t = o.t;
        } else {
          m = true;
        }
      }
      final l = (o != null && o.l.isNotEmpty) ? o.l : label;
      final key = '$k-$s-$e-${m ? 1 : 0}-$t';
      final ex = merged[key];
      if (ex != null) {
        ex.d |= (1 << dw);
      } else {
        merged[key] = Bell(
          k: k,
          sh: s ~/ 60,
          sm: s % 60,
          eh: (k == 0 ? e : s) ~/ 60,
          em: (k == 0 ? e : s) % 60,
          d: 1 << dw,
          m: m,
          t: t,
          l: l,
        );
        order.add(key);
      }
    }

    for (int dw = 0; dw < 7; dw++) {
      final l = [...of(dw)]..sort((a, b) => a.s.compareTo(b.s));
      if (l.isEmpty) continue;
      add(dw, 1, l.first.s, l.first.s, '1-dars');
      int br = 0;
      for (int i = 0; i + 1 < l.length; i++) {
        final gap = l[i + 1].s - l[i].e;
        if (gap > 0) {
          br++;
          add(dw, 0, l[i].e, l[i + 1].s, gap >= 10 ? 'Katta tanaffus' : '$br-tanaffus');
        } else {
          add(dw, 1, l[i + 1].s, l[i + 1].s, '${i + 2}-dars');
        }
      }
      add(dw, 1, l.last.e, l.last.e, 'Darslar tugadi');
    }
    final list = [for (final k in order) merged[k]!];
    list.sort((a, b) => a.startMin.compareTo(b.startMin));
    return list;
  }
}

/// Tez to'ldirish: birinchi dars, uzunlik, tanaffus, katta tanaffus
List<Lesson> generateLessons({
  required int first,
  required int count,
  required int length,
  required int gap,
  required int bigAfter, // shu darsdan keyin katta tanaffus (0 = yo'q)
  required int bigGap,
}) {
  final out = <Lesson>[];
  int t = first;
  for (int i = 1; i <= count; i++) {
    final e = t + length;
    if (e >= 24 * 60) break;
    out.add(Lesson(t, e));
    t = e + ((bigAfter > 0 && i == bigAfter) ? bigGap : gap);
  }
  return out;
}

/// Haftani qurilmaga yozish. null = muvaffaqiyatli, aks holda xato matni.
Future<String?> saveWeek(Week w, {Set<int> musicDays = const {}, bool music = true}) async {
  final err = w.validate();
  if (err != null) return err;
  final bells = w.toBells(ble.bells, musicDays: musicDays, music: music);
  if (bells.length > ble.maxBells) {
    return "Qo'ng'iroqlar soni ${bells.length} ta, qurilma ${ble.maxBells} tagacha saqlaydi. "
        "Kunlar orasidagi farqlarni kamaytiring.";
  }
  final payload = [
    for (final b in bells)
      {
        'k': b.k,
        'sh': b.sh,
        'sm': b.sm,
        'eh': b.eh,
        'em': b.em,
        'd': b.d,
        'm': b.m ? 1 : 0,
        't': b.t,
        'l': b.l,
      }
  ];
  String? e = await ble.run({'c': 'setsched', 'b': payload});
  if (e != null && e.contains("Noma'lum")) {
    // Eski firmware: birma-bir yozamiz
    e = await ble.run({'c': 'wipe'});
    if (e == null) {
      for (final b in bells) {
        e = await ble.run(b.toCmd());
        if (e != null) break;
      }
    }
  }
  await ble.request({'c': 'sched'});
  return e;
}
