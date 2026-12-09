// "Uy" bo'limi: soat, keyingi qo'ng'iroq, zvonok va musiqa

import 'dart:async';

import 'package:flutter/material.dart';

import 'ble.dart';
import 'models.dart';
import 'theme.dart';
import 'widgets.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  Timer? _ringTimer;
  bool _ringing = false;
  int _track = 0;

  @override
  void dispose() {
    _ringTimer?.cancel();
    super.dispose();
  }

  // Bosib turilgan vaqt davomida har 400 ms da "chal" signali yuboriladi
  void _ringStart() {
    if (_ringing) return;
    setState(() => _ringing = true);
    ble.send({'c': 'ring', 'on': 1});
    _ringTimer = Timer.periodic(const Duration(milliseconds: 400), (_) => ble.send({'c': 'ring', 'on': 1}));
  }

  void _ringStop() {
    if (!_ringing) return;
    _ringTimer?.cancel();
    _ringTimer = null;
    setState(() => _ringing = false);
    ble.send({'c': 'ring', 'on': 0});
  }

  Future<void> _do(Map<String, dynamic> cmd, String okMsg) async {
    final e = await ble.run(cmd);
    if (mounted) snack(context, e ?? okMsg);
  }

  Future<void> _syncTime() async {
    final n = DateTime.now();
    await _do({'c': 'settime', 'y': n.year, 'mo': n.month, 'd': n.day, 'h': n.hour, 'mi': n.minute, 's': n.second},
        'Vaqt telefon bilan sozlandi');
  }

  Future<void> _toggleSchedule(bool v) async {
    if (!v) {
      final ok = await confirm(context, "Ta'til rejimi",
          "Jadval bo‘yicha qo‘ng‘iroqlar chalinmaydi. Qayta yoqmaguningizcha shunday qoladi.",
          ok: "O'chirish", danger: true);
      if (!ok) return;
    }
    await _do({'c': 'setcfg', 'en': v}, v ? 'Jadval yoqildi' : "Ta'til rejimi yoqildi");
    ble.request({'c': 'status'});
  }

  Future<void> _showLog() async {
    final r = await ble.request({'c': 'log'});
    if (!mounted) return;
    if (r['r'] != 'log') {
      snack(context, sv(r, 'm'));
      return;
    }
    final c = C.of(context);
    final items = (r['items'] as List?) ?? [];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (ctx, sc) => ListView(
          controller: sc,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text('Oxirgi chalinganlar', style: disp(19)),
            const SizedBox(height: 6),
            Text(
              'Yonganidan beri: ${iv(r, 'total')} ta · ishga tushish №${iv(r, 'boot')}',
              style: TextStyle(color: c.muted, fontSize: 14),
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text("Hali hech narsa chalinmadi", style: TextStyle(color: c.muted)),
              ),
            for (final e in items)
              if (e is List && e.length >= 2)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
                  child: Row(children: [
                    SizedBox(width: 86, child: Text('${e[0]}', style: disp(14, color: c.ink))),
                    Expanded(child: Text('${e[1]}')),
                  ]),
                ),
          ],
        ),
      ),
    );
  }

  static int _cl(int v) => v < 0 ? 0 : (v > 4 ? 4 : v);
  String _wifiText(int w) => const ["O‘chiq", 'Ulanmoqda...', 'Ulangan', 'Tarmoq topilmadi', 'Parol xato'][_cl(w)];
  String _tgText(int t) => const ["O‘chiq", 'Ulanmoqda...', 'Ishlayapti', 'Token xato', 'Konflikt'][_cl(t)];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ble,
      builder: (context, _) {
        final c = C.of(context);
        final s = ble.status;
        final en = s.isEmpty ? true : bv(s, 'en');
        final busy = bv(s, 'busy');
        final ns = iv(s, 'ns', -1);
        final wifi = iv(s, 'wifi');
        final tg = iv(s, 'tg');

        return SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: ble.refreshAll,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              children: [
                const PageHeader('Qo‘ng‘iroq'),

                // ---------- Soat ----------
                const SizedBox(height: 6),
                Text(s.isEmpty ? '--:--:--' : sv(s, 't'), style: disp(54, weight: FontWeight.w300, color: c.ink)),
                Text(
                  s.isEmpty ? "Ma'lumot kutilmoqda" : '${sv(s, 'w')} · ${sv(s, 'd')}',
                  style: TextStyle(color: c.muted, fontSize: 15),
                ),
                const SizedBox(height: 12),
                Text(
                  sv(s, 'st'),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: (bv(s, 'bell') || busy) ? c.hot : (en ? c.ink : c.muted),
                  ),
                ),
                if (s.isNotEmpty && !bv(s, 'rtc'))
                  const AlarmBox('Soat moduli (DS3231) topilmadi. Simlarni tekshiring: SDA → 5, SCL → 6.'),
                if (bv(s, 'lost'))
                  const AlarmBox(
                      "Soat moduli quvvatsiz qolgan — vaqt noto‘g‘ri bo‘lishi mumkin. «Vaqtni sozlash»ni bosing va CR2032 batareyani tekshiring."),
                if (bv(s, 'frz')) const AlarmBox("Soat moduli javob bermayapti — qo‘ng‘iroqlar chalinmasligi mumkin!"),

                // ---------- Keyingi qo'ng'iroq ----------
                const SizedBox(height: 18),
                Group(
                  padding: const EdgeInsets.all(16),
                  divided: false,
                  children: [
                    Text("Keyingi qo‘ng‘iroq",
                        style: TextStyle(color: c.muted, fontSize: 13, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 4),
                    Text(
                      sv(s, 'nx').isNotEmpty ? sv(s, 'nx') : (en ? "Jadvalda qo‘ng‘iroq yo‘q" : "Ta'til rejimi — jadval o‘chiq"),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    if (ns >= 0) ...[
                      const SizedBox(height: 6),
                      Text(fmtLeft(ns), style: disp(22, color: c.cold)),
                    ],
                  ],
                ),

                // ---------- Zvonok ----------
                const SizedBox(height: 18),
                Listener(
                  onPointerDown: (_) => _ringStart(),
                  onPointerUp: (_) => _ringStop(),
                  onPointerCancel: (_) => _ringStop(),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: 60,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _ringing ? Colors.transparent : c.hot,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: _ringing ? c.ink : c.hot, width: 1.5),
                    ),
                    child: Text(
                      _ringing ? 'Chalinmoqda — qo‘yib yuboring' : 'Zvonok — bosib turing',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: _ringing ? c.ink : Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: OutlineBtn('Haqiqiy zvonok',
                        icon: Icons.notifications_active_outlined,
                        onTap: busy ? null : () => _do({'c': 'beep'}, 'Zvonok chalinmoqda')),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: OutlineBtn('Vaqtni sozlash', icon: Icons.schedule, onTap: _syncTime)),
                ]),

                // ---------- Musiqa ----------
                const SizedBox(height: 26),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  const Text('Musiqa', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Text(
                    bv(s, 'mp3') ? 'SD kartada ${iv(s, 'nf')} ta fayl' : "MP3 modul yo‘q",
                    style: TextStyle(color: bv(s, 'mp3') || s.isEmpty ? c.muted : c.danger, fontSize: 13),
                  ),
                ]),
                const SizedBox(height: 10),
                TrackPicker(value: _track, onChanged: (v) => setState(() => _track = v)),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: DarkButton('Chalish',
                        icon: Icons.play_arrow_rounded,
                        onTap: () => _do({'c': 'music', 'n': _track}, 'Musiqa yoqildi (usilitel ham yonadi)')),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlineBtn("To‘xtatish",
                        icon: Icons.stop_rounded, onTap: () => _do({'c': 'musicoff'}, "To‘xtatildi")),
                  ),
                ]),

                // ---------- Jadval / ta'til ----------
                const SizedBox(height: 26),
                Group(
                  padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                  divided: false,
                  children: [
                    Row(children: [
                      IconTile(en ? Icons.event_available_outlined : Icons.beach_access_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text("Jadval bo‘yicha chalish", style: TextStyle(fontSize: 16)),
                          Text(en ? 'Yoqilgan' : "O‘chiq — ta’til rejimi",
                              style: TextStyle(color: c.muted, fontSize: 13)),
                        ]),
                      ),
                      Switch(value: en, onChanged: s.isEmpty ? null : _toggleSchedule),
                    ]),
                  ],
                ),

                // ---------- Holat ----------
                const GroupTitle('Holat'),
                Group(children: [
                  ItemRow('Zvonok', value: bv(s, 'bell') ? 'chalinmoqda' : 'tinch', valueColor: bv(s, 'bell') ? c.hot : null),
                  ItemRow('Usilitel', value: bv(s, 'amp') ? 'yoniq' : "o‘chiq", valueColor: bv(s, 'amp') ? c.hot : null),
                  ItemRow('Wi-Fi',
                      value: wifi == 2 ? 'Ulangan · ${sv(s, 'ip')}' : _wifiText(wifi),
                      valueColor: wifi == 2 ? c.ok : (wifi >= 3 ? c.danger : null)),
                  ItemRow('Telegram bot',
                      value: _tgText(tg), valueColor: tg == 2 ? c.ok : (tg >= 3 ? c.danger : null)),
                  ItemRow('Internetdan vaqt',
                      value: bv(s, 'ntp') ? '${fmtLeft(iv(s, 'ntpa'))} oldin' : '—'),
                ]),
                const SizedBox(height: 10),
                Center(
                  child: TextButton.icon(
                    onPressed: _showLog,
                    icon: Icon(Icons.history, color: c.muted, size: 20),
                    label: Text('Oxirgi chalinganlar (${iv(s, 'ring')})', style: TextStyle(color: c.muted)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
