// Umumiy ma'lumot turlari va yordamchi funksiyalar

String two(int v) => v.toString().padLeft(2, '0');
String hhmm(int h, int m) => '${two(h)}:${two(m)}';

/// Kun bitlari: bit0 = Yakshanba ... bit6 = Shanba (qurilmadagi kabi)
const List<int> kColDow = [1, 2, 3, 4, 5, 6, 0]; // jadval ustunlari: Du..Sh, Ya
const List<String> kDowShort = ['Ya', 'Du', 'Se', 'Ch', 'Pa', 'Ju', 'Sh'];
const List<String> kDowFull = ['Yakshanba', 'Dushanba', 'Seshanba', 'Chorshanba', 'Payshanba', 'Juma', 'Shanba'];
const int kDaysAll = 0x7F; // har kuni
const int kDaysSchool = 0x7E; // Du..Sh (6 kunlik o'quv haftasi)
const int kDaysWork = 0x3E; // Du..Ju

int iv(Map m, String k, [int def = 0]) {
  final v = m[k];
  if (v is num) return v.toInt();
  if (v is bool) return v ? 1 : 0;
  return def;
}

bool bv(Map m, String k) => m[k] == true || m[k] == 1;

String sv(Map m, String k) => m[k] == null ? '' : '${m[k]}';

String fmtLeft(int s) {
  if (s < 0) return '-';
  final d = s ~/ 86400;
  s %= 86400;
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, x = s % 60;
  final b = StringBuffer();
  if (d > 0) b.write('$d kun ');
  if (h > 0 || d > 0) b.write('$h soat ');
  b.write('$m daq');
  if (d == 0 && h == 0) b.write(' $x sek');
  return b.toString();
}

String daysText(int d) {
  if (d == kDaysAll) return 'Har kuni';
  if (d == kDaysSchool) return "O'quv kunlari";
  if (d == kDaysWork) return 'Du–Ju';
  final parts = <String>[];
  for (final dw in kColDow) {
    if (d & (1 << dw) != 0) parts.add(kDowShort[dw]);
  }
  return parts.isEmpty ? '-' : parts.join(' ');
}

/// Jadvaldagi bitta yozuv. k = 0 tanaffus, k = 1 oddiy qo'ng'iroq.
class Bell {
  final int i; // qurilmadagi tartib raqami, yangi yozuv uchun -1
  int k;
  int sh, sm, eh, em;
  int d;
  bool m;
  int t;
  String l;

  Bell({
    this.i = -1,
    this.k = 0,
    this.sh = 8,
    this.sm = 45,
    this.eh = 8,
    this.em = 50,
    this.d = kDaysSchool,
    this.m = true,
    this.t = 0,
    this.l = '',
  });

  factory Bell.fromJson(Map<String, dynamic> j) => Bell(
        i: iv(j, 'i', -1),
        k: iv(j, 'k'),
        sh: iv(j, 'sh'),
        sm: iv(j, 'sm'),
        eh: iv(j, 'eh'),
        em: iv(j, 'em'),
        d: iv(j, 'd'),
        m: iv(j, 'm') == 1,
        t: iv(j, 't'),
        l: sv(j, 'l'),
      );

  Bell copy() => Bell(i: i, k: k, sh: sh, sm: sm, eh: eh, em: em, d: d, m: m, t: t, l: l);

  bool get isBreak => k == 0;
  int get startMin => sh * 60 + sm;
  int get endMin => eh * 60 + em;
  String get timeText => isBreak ? '${hhmm(sh, sm)}–${hhmm(eh, em)}' : hhmm(sh, sm);
  String get title => l.isNotEmpty ? l : (isBreak ? 'Tanaffus' : "Qo'ng'iroq");

  Map<String, dynamic> toCmd() => {
        'c': 'addbrk',
        'i': i,
        'k': k,
        'sh': sh,
        'sm': sm,
        'eh': isBreak ? eh : sh,
        'em': isBreak ? em : sm,
        'd': d,
        'm': (isBreak && m) ? 1 : 0,
        't': t,
        'l': l,
      };
}
