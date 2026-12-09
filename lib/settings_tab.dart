// "Sozlamalar" bo'limi: ro'yxat va har bir band uchun alohida sahifa

import 'package:flutter/material.dart';

import 'ble.dart';
import 'internet_page.dart';
import 'models.dart';
import 'theme.dart';
import 'widgets.dart';

const String kAppVersion = '1.3.3';

class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  void _go(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ble,
      builder: (context, _) {
        final c = C.of(context);
        final cfg = ble.cfg;
        final s = ble.status;

        // Wi-Fi
        final wifi = iv(s, 'wifi');
        String wTxt;
        Color wDot;
        if (!bv(cfg, 'won')) {
          wTxt = "O‘chirilgan";
          wDot = c.muted;
        } else if (wifi == 2) {
          wTxt = '${sv(cfg, 'wssid')}, ${sv(s, 'ip')}';
          wDot = c.ok;
        } else if (wifi >= 3) {
          wTxt = '${sv(cfg, 'wssid')}, ${wifi == 3 ? 'topilmadi' : 'ulanmadi'}';
          wDot = c.danger;
        } else {
          wTxt = '${sv(cfg, 'wssid')}, ulanmoqda';
          wDot = c.warn;
        }

        // Telegram
        final tg = iv(s, 'tg');
        String tTxt;
        Color tDot;
        if (!bv(cfg, 'tgon')) {
          tTxt = "O‘chirilgan";
          tDot = c.muted;
        } else if (tg == 2) {
          tTxt = sv(s, 'tgu').isNotEmpty ? '@${sv(s, 'tgu')}' : 'Ishlayapti';
          tDot = c.ok;
        } else if (tg >= 3) {
          tTxt = tg == 3 ? "Token noto‘g‘ri" : 'Konflikt';
          tDot = c.danger;
        } else {
          tTxt = iv(s, 'wifi') == 2 ? 'Ulanmoqda' : 'Wi-Fi kutilmoqda';
          tDot = c.warn;
        }

        return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            children: [
              const PageHeader('Sozlamalar'),
              const SizedBox(height: 4),
              Group(padding: const EdgeInsets.fromLTRB(14, 0, 6, 0), children: [
                ListRow(
                  icon: Icons.link,
                  title: 'Ulanish',
                  subtitle: 'Bluetooth, ${ble.deviceName.isEmpty ? 'qurilma' : ble.deviceName}',
                  dot: c.ok,
                  onTap: () => _go(context, const ConnectionPage()),
                ),
                ListRow(
                  icon: Icons.wifi,
                  title: 'Wi-Fi',
                  subtitle: wTxt,
                  dot: wDot,
                  onTap: () => _go(context, const WifiPage()),
                ),
                ListRow(
                  icon: Icons.near_me_outlined,
                  title: 'Telegram bot',
                  subtitle: tTxt,
                  dot: tDot,
                  onTap: () => _go(context, const TelegramPage()),
                ),
                ListRow(
                  icon: Icons.notifications_none,
                  title: "Qo‘ng‘iroq",
                  subtitle: '${iv(cfg, 'bc', 2)} marta × ${iv(cfg, 'bl', 3)} sek',
                  dot: c.ok,
                  onTap: () => _go(context, const SignalPage()),
                ),
                ListRow(
                  icon: Icons.speaker_outlined,
                  title: 'Musiqa va usilitel',
                  subtitle: bv(s, 'mp3') ? 'Ovoz ${iv(cfg, 'vol', 20)}, ${iv(s, 'nf')} ta fayl' : "MP3 modul yo‘q",
                  dot: bv(s, 'mp3') ? c.ok : c.danger,
                  onTap: () => _go(context, const AudioPage()),
                ),
                ListRow(
                  icon: Icons.memory,
                  title: 'Qurilma',
                  subtitle: 'Rele ${bv(cfg, 'rh') ? 'Active HIGH' : 'Active LOW'}, parol',
                  dot: c.ok,
                  onTap: () => _go(context, const DevicePage()),
                ),
              ]),
              const SizedBox(height: 14),
              Text(
                'Ilova $kAppVersion${ble.fw.isEmpty ? '' : ', proshivka ${ble.fw.replaceAll('-C3', '')}'}',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.muted, fontSize: 14),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ================================================================
//  Saqlash yordamchisi
// ================================================================
Future<bool> saveCfg(BuildContext context, Map<String, dynamic> values) async {
  final e = await ble.run({'c': 'setcfg', ...values});
  await ble.request({'c': 'cfg'});
  if (context.mounted) snack(context, e ?? 'Saqlandi');
  return e == null;
}

// ================================================================
//  Ulanish
// ================================================================
class ConnectionPage extends StatelessWidget {
  const ConnectionPage({super.key});

  String _uptime(int s) {
    final d = s ~/ 86400, h = (s % 86400) ~/ 3600, m = (s % 3600) ~/ 60;
    if (d > 0) return '$d kun $h soat';
    if (h > 0) return '$h soat $m daq';
    return '$m daq';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ble,
      builder: (context, _) {
        final c = C.of(context);
        final s = ble.status;
        return SubPage(title: 'Ulanish', children: [
          const SizedBox(height: 4),
          Group(padding: const EdgeInsets.all(16), divided: false, children: [
            Row(children: [
              const IconTile(Icons.notifications_active_outlined, size: 48),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(ble.deviceName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 17)),
                  const SizedBox(height: 2),
                  Row(children: [
                    Container(width: 7, height: 7, decoration: BoxDecoration(color: c.ok, shape: BoxShape.circle)),
                    const SizedBox(width: 7),
                    Text('Bluetooth orqali ulangan', style: TextStyle(color: c.muted, fontSize: 14)),
                  ]),
                ]),
              ),
            ]),
          ]),
          const GroupTitle("Ma'lumot"),
          Group(children: [
            ItemRow('Dastur versiyasi', value: ble.fw.isEmpty ? '—' : ble.fw),
            ItemRow('Qurilma manzili', value: ble.device?.remoteId.str ?? '—'),
            ItemRow('Uzluksiz ishlayapti', value: _uptime(iv(s, 'up'))),
            ItemRow('Ishga tushish raqami', value: '${iv(s, 'boot')}'),
            ItemRow("Bo‘sh xotira", value: '${iv(s, 'heap') ~/ 1024} KB'),
          ]),
          const SizedBox(height: 20),
          DarkButton('Boshqa qurilmaga ulanish', icon: Icons.bluetooth_searching, onTap: () => ble.disconnect()),
          const SizedBox(height: 10),
          OutlineBtn('Qurilmani qayta yoqish', icon: Icons.restart_alt, onTap: () async {
            final ok = await confirm(context, 'Qayta yoqish',
                "Qurilma qayta yuklanadi va aloqa uziladi. 10–15 soniyadan keyin qayta ulaning.",
                ok: 'Qayta yoqish');
            if (ok) await ble.send({'c': 'reboot'});
          }),
        ]);
      },
    );
  }
}

// ================================================================
//  Qo'ng'iroq signali
// ================================================================
class SignalPage extends StatefulWidget {
  const SignalPage({super.key});

  @override
  State<SignalPage> createState() => _SignalPageState();
}

class _SignalPageState extends State<SignalPage> {
  late int bc = iv(ble.cfg, 'bc', 2), bl = iv(ble.cfg, 'bl', 3), bg = iv(ble.cfg, 'bg', 800);
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    final ok = await saveCfg(context, {'bc': bc, 'bl': bl, 'bg': bg});
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    return SubPage(
      title: "Qo‘ng‘iroq",
      bottom: DarkButton('Saqlash', busy: _saving, onTap: _save),
      children: [
        Text(
          "Maktab zvonogi bir uzun signal emas, o‘rta uzunlikdagi bir necha signal beradi.",
          style: TextStyle(color: c.muted, fontSize: 15),
        ),
        const SizedBox(height: 14),
        Group(children: [
          ItemRow('Signal soni', hint: 'necha marta chalinadi',
              trailing: MiniStepper(value: bc, min: 1, max: 5, unit: 'marta', onChanged: (v) => setState(() => bc = v))),
          ItemRow('Har signal', hint: 'bitta signal uzunligi',
              trailing: MiniStepper(value: bl, min: 1, max: 30, unit: 'sek', onChanged: (v) => setState(() => bl = v))),
          ItemRow('Orasidagi tanaffus', hint: 'signallar orasi',
              trailing: MiniStepper(
                  value: bg, min: 100, max: 5000, step: 100, unit: 'ms', onChanged: (v) => setState(() => bg = v))),
        ]),
        const SizedBox(height: 12),
        Text(
          'Hozir: $bc marta × $bl sek, orasi ${(bg / 1000).toStringAsFixed(1)} sek',
          textAlign: TextAlign.center,
          style: TextStyle(color: c.muted, fontSize: 14),
        ),
      ],
    );
  }
}

// ================================================================
//  Usilitel va musiqa
// ================================================================
class AudioPage extends StatefulWidget {
  const AudioPage({super.key});

  @override
  State<AudioPage> createState() => _AudioPageState();
}

class _AudioPageState extends State<AudioPage> {
  late int ph = iv(ble.cfg, 'ph', 120),
      md = iv(ble.cfg, 'md', 10),
      ms = iv(ble.cfg, 'ms', 10),
      tl = iv(ble.cfg, 'tl', 2000),
      rf = iv(ble.cfg, 'rf', 1),
      rt = iv(ble.cfg, 'rt', 30);
  late double vol = iv(ble.cfg, 'vol', 20).toDouble();
  late bool ra = ble.cfg.containsKey('ra') ? bv(ble.cfg, 'ra') : true;
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    final ok = await saveCfg(context, {
      'ph': ph,
      'md': md,
      'ms': ms,
      'tl': tl,
      'vol': vol.round(),
      'ra': ra,
      'rf': rf,
      'rt': rt < rf ? rf : rt,
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    return SubPage(
      title: 'Musiqa va usilitel',
      bottom: DarkButton('Saqlash', busy: _saving, onTap: _save),
      children: [
        const GroupTitle('Ovoz balandligi'),
        Group(padding: const EdgeInsets.fromLTRB(8, 8, 16, 8), divided: false, children: [
          Row(children: [
            Expanded(
              child: Slider(
                value: vol,
                min: 0,
                max: 30,
                divisions: 30,
                onChanged: (v) => setState(() => vol = v),
              ),
            ),
            SizedBox(width: 40, child: Text('${vol.round()}', textAlign: TextAlign.right, style: disp(16, color: c.ink))),
          ]),
        ]),
        const GroupTitle('Tanaffus vaqtlari'),
        Group(children: [
          ItemRow('Usilitelni oldin yoqish', hint: 'tanaffusdan oldin qizishi uchun',
              trailing: MiniStepper(value: ph, min: 5, max: 600, step: 5, unit: 'sek', onChanged: (v) => setState(() => ph = v))),
          ItemRow('Musiqa boshlanishi', hint: 'zvonokdan keyin',
              trailing: MiniStepper(value: md, min: 0, max: 60, unit: 'sek', onChanged: (v) => setState(() => md = v))),
          ItemRow("Musiqani o‘chirish", hint: 'tanaffus tugashidan oldin',
              trailing: MiniStepper(value: ms, min: 0, max: 120, unit: 'sek', onChanged: (v) => setState(() => ms = v))),
          ItemRow("Usilitelni o‘chirish", hint: 'oxirgi zvonokdan keyin',
              trailing: MiniStepper(
                  value: tl, min: 0, max: 20000, step: 500, unit: 'ms', onChanged: (v) => setState(() => tl = v))),
        ]),
        const GroupTitle('Tasodifiy musiqa'),
        Group(children: [
          ItemRow('Kartadagi hamma fayldan',
              hint: "e’lon fayllari bo‘lsa, o‘chirib oraliq bering",
              trailing: Switch(value: ra, onChanged: (v) => setState(() => ra = v))),
          ItemRow('Birinchi trek',
              trailing: MiniStepper(value: rf, min: 1, max: 30, enabled: !ra, onChanged: (v) => setState(() => rf = v))),
          ItemRow('Oxirgi trek',
              trailing: MiniStepper(value: rt, min: 1, max: 30, enabled: !ra, onChanged: (v) => setState(() => rt = v))),
        ]),
        const SizedBox(height: 14),
        Group(padding: const EdgeInsets.fromLTRB(14, 0, 6, 0), children: [
          ListRow(
            icon: Icons.queue_music,
            title: 'Trek nomlari',
            subtitle: '0001.mp3 = 1-trek, 0002.mp3 = 2-trek ...',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TrackNamesPage())),
          ),
        ]),
      ],
    );
  }
}

class TrackNamesPage extends StatefulWidget {
  const TrackNamesPage({super.key});

  @override
  State<TrackNamesPage> createState() => _TrackNamesPageState();
}

class _TrackNamesPageState extends State<TrackNamesPage> {
  late final List<TextEditingController> _c =
      List.generate(30, (i) => TextEditingController(text: ble.tracks[i]));
  bool _saving = false;

  @override
  void dispose() {
    for (final c in _c) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final e = await ble.run({'c': 'tracknames', 'n': [for (final c in _c) c.text.trim()]});
    await ble.request({'c': 'tracks'});
    if (!mounted) return;
    setState(() => _saving = false);
    snack(context, e ?? 'Saqlandi');
    if (e == null) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    return SubPage(
      title: 'Trek nomlari',
      bottom: DarkButton('Saqlash', busy: _saving, onTap: _save),
      children: [
        Text("SD kartadagi fayllar tartibi bo‘yicha nom bering. Bo‘sh qoldirilsa, raqam bilan ko‘rinadi.",
            style: TextStyle(color: c.muted, fontSize: 15)),
        const SizedBox(height: 14),
        Group(padding: const EdgeInsets.fromLTRB(16, 6, 16, 6), divided: false, children: [
          for (int i = 0; i < 30; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(children: [
                SizedBox(width: 34, child: Text('${i + 1}', style: disp(14, color: c.muted))),
                Expanded(
                  child: TextField(
                    controller: _c[i],
                    maxLength: 23,
                    decoration: const InputDecoration(hintText: 'nom yo‘q', counterText: ''),
                  ),
                ),
              ]),
            ),
        ]),
      ],
    );
  }
}

// ================================================================
//  Qurilma: rele turi, profilaktika, nomi, parol
// ================================================================
class DevicePage extends StatefulWidget {
  const DevicePage({super.key});

  @override
  State<DevicePage> createState() => _DevicePageState();
}

class _DevicePageState extends State<DevicePage> {
  late bool rh = ble.cfg.containsKey('rh') ? bv(ble.cfg, 'rh') : true;
  late bool nr = bv(ble.cfg, 'nr');
  late int nh = iv(ble.cfg, 'nh', 3);
  late final TextEditingController _name = TextEditingController(text: sv(ble.cfg, 'name'));
  final _p1 = TextEditingController();
  final _p2 = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _p1.dispose();
    _p2.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final p1 = _p1.text.trim(), p2 = _p2.text.trim();
    if (p1.isNotEmpty || p2.isNotEmpty) {
      if (p1.length < 4) {
        snack(context, "Yangi parol kamida 4 belgi bo‘lsin");
        return;
      }
      if (p1 != p2) {
        snack(context, 'Parollar bir xil emas');
        return;
      }
    }
    final v = <String, dynamic>{'rh': rh, 'nr': nr, 'nh': nh};
    if (_name.text.trim().isNotEmpty) v['name'] = _name.text.trim();
    if (p1.isNotEmpty) v['pin'] = p1;
    setState(() => _saving = true);
    final ok = await saveCfg(context, v);
    if (ok && p1.isNotEmpty && ble.device != null) {
      await BleService.savePin(ble.device!.remoteId.str, p1, ble.deviceName);
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    return SubPage(
      title: 'Qurilma',
      bottom: DarkButton('Saqlash', busy: _saving, onTap: _save),
      children: [
        const GroupTitle('Rele turi'),
        Seg<bool>(
          options: const [(true, 'Active HIGH', null), (false, 'Active LOW', null)],
          value: rh,
          onChanged: (v) => setState(() => rh = v),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Text("Rele tinch holatda o‘chiq turadigan variantni tanlang.",
              style: TextStyle(color: c.muted, fontSize: 13)),
        ),
        const GroupTitle('Kechki profilaktika'),
        Group(children: [
          ItemRow('Har kecha qayta yoqilsin',
              hint: "uzoq ishlaganda qotib qolmasligi uchun",
              trailing: Switch(value: nr, onChanged: (v) => setState(() => nr = v))),
          ItemRow('Soat',
              trailing: MiniStepper(value: nh, min: 0, max: 23, unit: 'soat', enabled: nr, onChanged: (v) => setState(() => nh = v))),
        ]),
        const GroupTitle('Bluetooth nomi'),
        Group(padding: const EdgeInsets.all(16), divided: false, children: [
          TextField(controller: _name, maxLength: 20, decoration: const InputDecoration(counterText: '')),
          const SizedBox(height: 6),
          Text('Qurilma qayta yoqilgandan keyin kuchga kiradi', style: TextStyle(color: c.muted, fontSize: 13)),
        ]),
        const GroupTitle('Parol'),
        Group(padding: const EdgeInsets.all(16), divided: false, children: [
          TextField(controller: _p1, obscureText: true, decoration: const InputDecoration(hintText: 'Yangi parol')),
          const SizedBox(height: 10),
          TextField(controller: _p2, obscureText: true, decoration: const InputDecoration(hintText: 'Yangi parolni takrorlang')),
          const SizedBox(height: 8),
          Text("Ilova va Telegram bot (/login) uchun bitta parol. O‘zgartirmaslik uchun bo‘sh qoldiring.",
              style: TextStyle(color: c.muted, fontSize: 13)),
        ]),
      ],
    );
  }
}
