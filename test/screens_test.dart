// Ekran rasmlarini olish uchun test (GitHub Actions'da ishlaydi).
// flutter test --update-goldens test/screens_test.dart
// Qurilmasiz, namunaviy ma'lumot bilan ekranlarni chizadi.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maktab_qongiroq/need_card.dart';
import 'package:maktab_qongiroq/ble.dart';
import 'package:maktab_qongiroq/home_page.dart';
import 'package:maktab_qongiroq/home_tab.dart';
import 'package:maktab_qongiroq/internet_page.dart';
import 'package:maktab_qongiroq/models.dart';
import 'package:maktab_qongiroq/raw_bells.dart';
import 'package:maktab_qongiroq/schedule_tab.dart';
import 'package:maktab_qongiroq/settings_tab.dart';
import 'package:maktab_qongiroq/theme.dart';
import 'package:maktab_qongiroq/timetable.dart';
import 'package:maktab_qongiroq/week_editor.dart';
import 'package:maktab_qongiroq/widgets.dart';

Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    final bytes = File(f).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

void _demo() {
  ble.link = Link.ready;
  ble.deviceName = 'MaktabQongiroq';
  ble.fw = '12.2-C3';
  ble.status = {
    'r': 'status', 't': '09:31:47', 'd': '09.12.2026', 'w': 'Chorshanba', 'rtc': true, 'lost': true,
    'frz': false, 'st': 'Kutish holatida', 'busy': false, 'nx': '09:35 · 2-tanaffus (boshlanishi)', 'ns': 193,
    'bell': false, 'amp': false, 'mp3': true, 'nf': 12, 'en': true, 'ring': 7, 'heap': 143360, 'up': 23400,
    'boot': 14, 'wifi': 2, 'ip': '192.168.43.64', 'rssi': -61, 'tg': 2, 'tgx': false, 'tgu': 'Maktab23_bot', 'ntp': true, 'ntpa': 1260,
  };
  ble.cfg = {
    'r': 'cfg', 'fw': '12.2-C3', 'name': 'MaktabQongiroq', 'rh': true, 'bc': 2, 'bl': 3, 'bg': 800, 'ph': 120,
    'md': 10, 'ms': 10, 'tl': 2000, 'vol': 20, 'ra': true, 'rf': 1, 'rt': 30, 'nr': true, 'nh': 3, 'en': true,
    'won': true, 'wssid': 'Maktab_23', 'wpset': true, 'ntp': true, 'tz': 5, 'tgon': true, 'tgset': true,
    'tgtok': '712345...k9Qw', 'adm': [
      {'id': 123456789, 'n': 'Baxodir'},
      {'id': 987654321, 'n': 'Direktor'},
    ],
  };
  // Du-Ju: 12 dars (2 navbat), Shanba: 8 dars, 7-8 darslar qisqa
  final full = generateLessons(first: 8 * 60, count: 6, length: 45, gap: 5, bigAfter: 3, bigGap: 10)
    ..addAll(generateLessons(first: 13 * 60 + 5, count: 6, length: 45, gap: 5, bigAfter: 0, bigGap: 10));
  final sat = [for (final l in full.take(6)) l.copy()]
    ..addAll(generateLessons(first: 13 * 60 + 5, count: 2, length: 40, gap: 5, bigAfter: 0, bigGap: 10));
  final week = Week({
    for (final d in [1, 2, 3, 4, 5]) d: [for (final l in full) l.copy()],
    6: sat,
  });
  ble.bells = week.toBells(const []);
  for (int i = 0; i < ble.bells.length; i++) {
    final b = ble.bells[i];
    ble.bells[i] = Bell(i: i, k: b.k, sh: b.sh, sm: b.sm, eh: b.eh, em: b.em, d: b.d, m: b.m, t: b.t, l: b.l);
  }
  // Tekshiruv: qo'ng'iroqlardan darslar qayta to'g'ri tiklanishi kerak
  final back = Week.fromBells(ble.bells);
  for (final d in [1, 2, 3, 4, 5, 6]) {
    final a = week.of(d), b = back.of(d);
    if (a.length != b.length) throw StateError('Tiklash xato: kun $d, ${a.length} != ${b.length}');
    for (int i = 0; i < a.length; i++) {
      if (a[i].s != b[i].s || a[i].e != b[i].e) throw StateError('Tiklash xato: kun $d, $i-dars');
    }
  }
  // ignore: avoid_print
  print('DEMO: ${ble.bells.length} ta qo\'ng\'iroq, tiklash to\'g\'ri');
  ble.tracks = List<String>.generate(30, (i) => i == 0 ? 'Marsh' : (i == 1 ? 'Bahor valsi' : ''));
}

Widget _app(Widget home, {bool dark = false, int? tab}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: 0.9,
        maxScaleFactor: 1.1,
        child: child ?? const SizedBox(),
      ),
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: tab == null
          ? home
          : Scaffold(body: home, bottomNavigationBar: BottomTabs(index: tab, onTap: (_) {})),
    );

Future<void> _shot(WidgetTester tester, Widget w, String name) async {
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2.0;
  await tester.pumpWidget(w);
  await tester.pump(const Duration(milliseconds: 300));
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/$name.png'));
}

void main() {
  setUpAll(() async {
    await _font('Unbounded', ['assets/fonts/Unbounded-Light.ttf', 'assets/fonts/Unbounded-Medium.ttf']);
    await _font('Onest', [
      'assets/fonts/Onest-Regular.ttf',
      'assets/fonts/Onest-Medium.ttf',
      'assets/fonts/Onest-SemiBold.ttf',
    ]);
    final root = Platform.environment['FLUTTER_ROOT'] ?? '';
    final mi = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (mi.existsSync()) await _font('MaterialIcons', [mi.path]);
    _demo();
  });

  tearDown(() {});

  testWidgets('1 uy', (t) async {
    addTearDown(t.view.reset);
    await _shot(t, _app(const HomeTab(), tab: 0), '1_uy');
  });
  testWidgets('2 jadval', (t) async {
    addTearDown(t.view.reset);
    await _shot(t, _app(const ScheduleTab(), tab: 1), '2_jadval');
  });
  testWidgets('3 sozlamalar', (t) async {
    addTearDown(t.view.reset);
    await _shot(t, _app(const SettingsTab(), tab: 2), '3_sozlamalar');
  });
  testWidgets('4 tahrirlash', (t) async {
    addTearDown(t.view.reset);
    await _shot(t, _app(Scaffold(body: SafeArea(child: BellEditor(bell: ble.bells[3].copy())))), '4_tahrirlash');
  });
  testWidgets('5 signal', (t) async {
    addTearDown(t.view.reset);
    await _shot(t, _app(const SignalPage()), '5_signal');
  });
  testWidgets('6 internet', (t) async {
    addTearDown(t.view.reset);
    await _shot(t, _app(const WifiPage()), '6_wifi');
  });
  testWidgets('8 uy katta shrift', (t) async {
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = 1.35;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await _shot(t, _app(const HomeTab(), tab: 0), '8_uy_katta_shrift');
  });
  testWidgets('9 umumiy jadval', (t) async {
    addTearDown(t.view.reset);
    final w = Week.fromBells(ble.bells);
    await _shot(t, _app(WeekEditor(days: const {1, 2, 3, 4, 5, 6}, initial: w.of(1))), '9_umumiy_jadval');
  });
  testWidgets('10 dars oynasi', (t) async {
    addTearDown(t.view.reset);
    final w = Week.fromBells(ble.bells);
    await _shot(t, _app(Scaffold(body: SafeArea(child: LessonSheet(week: w, dw: 6, index: 6)))), '10_dars_oynasi');
  });
  testWidgets('11 telegram', (t) async {
    addTearDown(t.view.reset);
    await _shot(t, _app(const TelegramPage()), '11_telegram');
  });
  Widget scanMock(Widget card, String dot) => Builder(builder: (context) {
        final c = C.of(context);
        return Scaffold(
          body: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 28), children: [
              PageHeader('Ulanish', trailing: StatusDot(dot, c.danger)),
              Text(
                "Maktab qo‘ng‘irog‘i qurilmasini tanlang. Ro‘yxatda faqat sizning qurilmalaringiz ko‘rinadi.",
                style: TextStyle(color: c.muted, fontSize: 15),
              ),
              const SizedBox(height: 16),
              card,
            ]),
          ),
        );
      });
  testWidgets('12 ulanish ikkalasi', (t) async {
    addTearDown(t.view.reset);
    await _shot(t, _app(scanMock(const NeedOnCard(btOn: false, locOn: false, showLoc: true), 'Bluetooth o‘chiq')),
        '12_ulanish_ikkalasi');
  });
  testWidgets('13 ulanish joylashuv', (t) async {
    addTearDown(t.view.reset);
    await _shot(t, _app(scanMock(const NeedOnCard(btOn: true, locOn: false, showLoc: true), 'Joylashuv o‘chiq')),
        '13_ulanish_joylashuv');
  });
  testWidgets('14 ulanish tungi', (t) async {
    addTearDown(t.view.reset);
    await _shot(
        t,
        _app(scanMock(const NeedOnCard(btOn: false, locOn: false, showLoc: true), 'Bluetooth o‘chiq'), dark: true),
        '14_ulanish_tungi');
  });
  testWidgets('15 ulanish katta shrift', (t) async {
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = 1.35;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await _shot(t, _app(scanMock(const NeedOnCard(btOn: false, locOn: false, showLoc: true), 'Bluetooth o‘chiq')),
        '15_ulanish_katta_shrift');
  });
  testWidgets('16 telegram qoshish', (t) async {
    addTearDown(t.view.reset);
    ble.status['tgj'] = 241;
    addTearDown(() => ble.status['tgj'] = 0);
    await _shot(t, _app(const TelegramPage()), '16_telegram_qoshish');
  });
  testWidgets('7 uy tungi', (t) async {
    addTearDown(t.view.reset);
    await _shot(t, _app(const HomeTab(), tab: 0, dark: true), '7_uy_tungi');
  });
}
