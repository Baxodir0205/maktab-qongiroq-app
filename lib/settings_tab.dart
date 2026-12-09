// "Sozlamalar" bo'limi: signal, usilitel, musiqa, rele, parol va h.k.

import 'dart:convert';

import 'package:flutter/material.dart';

import 'ble.dart';
import 'models.dart';
import 'widgets.dart';

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  static const _intKeys = ['bc', 'bl', 'bg', 'ph', 'md', 'ms', 'tl', 'rf', 'rt', 'nh'];

  final _form = GlobalKey<FormState>();
  final Map<String, TextEditingController> _c = {};
  final _name = TextEditingController();
  final _pin1 = TextEditingController();
  final _pin2 = TextEditingController();
  bool _ra = true, _rh = true, _nr = true;
  double _vol = 20;
  bool _dirty = false;
  bool _saving = false;
  String _sig = '';

  TextEditingController _t(String k) => _c.putIfAbsent(k, () => TextEditingController());

  @override
  void initState() {
    super.initState();
    _load();
    ble.addListener(_onBle);
  }

  @override
  void dispose() {
    ble.removeListener(_onBle);
    for (final c in _c.values) {
      c.dispose();
    }
    _name.dispose();
    _pin1.dispose();
    _pin2.dispose();
    super.dispose();
  }

  void _onBle() {
    final s = jsonEncode(ble.cfg);
    if (s != _sig && !_dirty && mounted) setState(_load);
  }

  void _load() {
    final c = ble.cfg;
    _sig = jsonEncode(c);
    for (final k in _intKeys) {
      _t(k).text = sv(c, k);
    }
    _name.text = sv(c, 'name');
    _ra = bv(c, 'ra');
    _rh = c.containsKey('rh') ? bv(c, 'rh') : true;
    _nr = bv(c, 'nr');
    _vol = iv(c, 'vol', 20).toDouble();
    _dirty = false;
  }

  void _touch() {
    if (!_dirty) setState(() => _dirty = true);
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) {
      snack(context, "Ba'zi maydonlar noto'g'ri to'ldirilgan");
      return;
    }
    final p1 = _pin1.text.trim(), p2 = _pin2.text.trim();
    if (p1.isNotEmpty || p2.isNotEmpty) {
      if (p1.length < 4) {
        snack(context, "Yangi parol kamida 4 belgi bo'lsin");
        return;
      }
      if (p1 != p2) {
        snack(context, 'Parollar bir xil emas');
        return;
      }
    }
    final cmd = <String, dynamic>{
      'c': 'setcfg',
      for (final k in _intKeys) k: int.parse(_t(k).text),
      'vol': _vol.round(),
      'ra': _ra,
      'rh': _rh,
      'nr': _nr,
    };
    if (_name.text.trim().isNotEmpty) cmd['name'] = _name.text.trim();
    if (p1.isNotEmpty) cmd['pin'] = p1;

    setState(() => _saving = true);
    final e = await ble.run(cmd);
    if (e == null && p1.isNotEmpty && ble.device != null) {
      await BleService.savePin(ble.device!.remoteId.str, p1, ble.deviceName);
    }
    _dirty = false;
    await ble.request({'c': 'cfg'});
    if (!mounted) return;
    setState(() {
      _saving = false;
      _load();
    });
    _pin1.clear();
    _pin2.clear();
    snack(context, e ?? 'Saqlandi');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          SectionCard(title: "Qo'ng'iroq signali", icon: Icons.notifications, children: [
            IntField(label: 'Signal soni', controller: _t('bc'), min: 1, max: 5, suffix: 'marta', onChanged: _touch),
            IntField(label: 'Har signal uzunligi', controller: _t('bl'), min: 1, max: 30, suffix: 'sek', onChanged: _touch),
            IntField(label: 'Signallar orasidagi tanaffus', controller: _t('bg'), min: 100, max: 5000, suffix: 'ms', onChanged: _touch),
            Text('Masalan: 2 marta × 3 sek, orasi 800 ms — maktab zvonogiga o‘xshash.', style: t.textTheme.bodySmall),
          ]),
          SectionCard(title: 'Usilitel va musiqa', icon: Icons.speaker, children: [
            IntField(label: 'Usilitelni tanaffusdan oldin yoqish', controller: _t('ph'), min: 5, max: 600, suffix: 'sek', onChanged: _touch),
            IntField(label: 'Zvonokdan keyin musiqa boshlanishi', controller: _t('md'), min: 0, max: 60, suffix: 'sek', onChanged: _touch),
            IntField(label: 'Tanaffus tugashidan oldin musiqani o‘chirish', controller: _t('ms'), min: 0, max: 120, suffix: 'sek', onChanged: _touch),
            IntField(label: 'Usilitelni o‘chirishdan oldin kutish', controller: _t('tl'), min: 0, max: 20000, suffix: 'ms', onChanged: _touch),
            Text('Ovoz balandligi: ${_vol.round()} / 30'),
            Slider(
              value: _vol,
              min: 0,
              max: 30,
              divisions: 30,
              label: '${_vol.round()}',
              onChanged: (v) {
                _dirty = true;
                setState(() => _vol = v);
              },
            ),
          ]),
          SectionCard(title: 'Tasodifiy musiqa', icon: Icons.shuffle, children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('SD kartadagi hamma fayldan tanlansin'),
              subtitle: const Text("Kartada e'lon fayllari ham bo'lsa, o'chirib oraliqni ko'rsating"),
              value: _ra,
              onChanged: (v) {
                _dirty = true;
                setState(() => _ra = v);
              },
            ),
            Row(children: [
              Expanded(child: IntField(label: 'Birinchi trek', controller: _t('rf'), min: 1, max: 30, enabled: !_ra, onChanged: _touch)),
              const SizedBox(width: 10),
              Expanded(child: IntField(label: 'Oxirgi trek', controller: _t('rt'), min: 1, max: 30, enabled: !_ra, onChanged: _touch)),
            ]),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.queue_music),
              title: const Text('Trek nomlari'),
              subtitle: const Text('0001.mp3 = 1-trek, 0002.mp3 = 2-trek ...'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TrackNamesPage())),
            ),
          ]),
          SectionCard(title: 'Rele turi', icon: Icons.electrical_services, children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Active HIGH')),
                ButtonSegment(value: false, label: Text('Active LOW')),
              ],
              selected: {_rh},
              onSelectionChanged: (v) {
                _dirty = true;
                setState(() => _rh = v.first);
              },
            ),
            const SizedBox(height: 6),
            Text('Rele tinch holatda o‘chiq turadigan variantni tanlang.', style: t.textTheme.bodySmall),
          ]),
          SectionCard(title: 'Kechki profilaktika', icon: Icons.nightlight_round, children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Har kecha avtomatik qayta yoqilsin'),
              subtitle: const Text("Uzoq ishlaganda qotib qolishning oldini oladi. Jadval va sozlamalar saqlanadi."),
              value: _nr,
              onChanged: (v) {
                _dirty = true;
                setState(() => _nr = v);
              },
            ),
            IntField(label: 'Soat', controller: _t('nh'), min: 0, max: 23, enabled: _nr, onChanged: _touch),
          ]),
          SectionCard(title: 'Qurilma', icon: Icons.memory, children: [
            TextField(
              controller: _name,
              maxLength: 20,
              decoration: const InputDecoration(
                labelText: 'Bluetooth nomi',
                helperText: 'Qurilma qayta yoqilgandan keyin kuchga kiradi',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => _touch(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _pin1,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Yangi parol (o‘zgartirmaslik uchun bo‘sh qoldiring)',
                helperText: 'Ilova va Telegram bot (/login) uchun bitta parol',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => _touch(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _pin2,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Yangi parolni takrorlang',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => _touch(),
            ),
          ]),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.save),
            label: const Text('Barchasini saqlash'),
          ),
          if (_dirty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('Saqlanmagan o‘zgarishlar bor', textAlign: TextAlign.center, style: TextStyle(color: t.colorScheme.error)),
            ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ================================================================
//  Trek nomlari
// ================================================================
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
    return Scaffold(
      appBar: AppBar(title: const Text('Trek nomlari')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Text(
            "SD kartadagi fayllar tartibi bo'yicha nom bering. Bo'sh qoldirilsa, raqam bilan ko'rinadi.",
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < 30; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TextField(
                controller: _c[i],
                maxLength: 23,
                decoration: InputDecoration(
                  labelText: '${i + 1}-trek',
                  border: const OutlineInputBorder(),
                  isDense: true,
                  counterText: '',
                ),
              ),
            ),
          const SizedBox(height: 70),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saving ? null : _save,
        icon: const Icon(Icons.save),
        label: const Text('Saqlash'),
      ),
    );
  }
}
