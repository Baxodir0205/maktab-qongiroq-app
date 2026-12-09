// "Holat" bo'limi: soat, keyingi qo'ng'iroq, qo'lda boshqarish

import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import 'ble.dart';
import 'models.dart';
import 'widgets.dart';

class StatusTab extends StatefulWidget {
  const StatusTab({super.key});

  @override
  State<StatusTab> createState() => _StatusTabState();
}

class _StatusTabState extends State<StatusTab> {
  Timer? _ringTimer;
  bool _ringing = false;
  int _track = 0;

  @override
  void dispose() {
    _ringTimer?.cancel();
    super.dispose();
  }

  // --- Bosib turish tugmasi: bosilgan vaqt davomida har 400 ms da signal yuboradi ---
  void _ringStart() {
    if (_ringing) return;
    setState(() => _ringing = true);
    ble.send({'c': 'ring', 'on': 1});
    _ringTimer = Timer.periodic(const Duration(milliseconds: 400), (_) {
      ble.send({'c': 'ring', 'on': 1});
    });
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
    if (!mounted) return;
    snack(context, e ?? okMsg);
  }

  Future<void> _syncTime() async {
    final n = DateTime.now();
    await _do({
      'c': 'settime',
      'y': n.year,
      'mo': n.month,
      'd': n.day,
      'h': n.hour,
      'mi': n.minute,
      's': n.second,
    }, 'Vaqt telefon bilan sozlandi');
  }

  Future<void> _showLog() async {
    final r = await ble.request({'c': 'log'});
    if (!mounted) return;
    if (r['r'] != 'log') {
      snack(context, sv(r, 'm'));
      return;
    }
    final items = (r['items'] as List?) ?? [];
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
        children: [
          ListTile(
            title: Text('Yonganidan beri chalingan: ${iv(r, 'total')} ta'),
            subtitle: Text('Ishga tushish raqami: ${iv(r, 'boot')} · '
                'RTC xatolari: ${iv(r, 'rtcbad')} · '
                'Eng kam xotira: ${iv(r, 'minheap') ~/ 1024} KB'),
          ),
          const Divider(),
          if (items.isEmpty)
            const ListTile(title: Text("Hali hech narsa chalinmadi")),
          for (final e in items)
            if (e is List && e.length >= 2)
              ListTile(
                dense: true,
                leading: Text('${e[0]}', style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
                title: Text('${e[1]}'),
              ),
        ],
      ),
    );
  }

  String _wifiText(int w) {
    switch (w) {
      case 1:
        return 'Wi-Fi: ulanmoqda';
      case 2:
        return 'Wi-Fi';
      case 3:
        return 'Wi-Fi: tarmoq topilmadi';
      case 4:
        return 'Wi-Fi: parol xato';
      default:
        return "Wi-Fi o'chiq";
    }
  }

  String _tgText(int t) {
    switch (t) {
      case 1:
        return 'Bot: ulanmoqda';
      case 2:
        return 'Bot';
      case 3:
        return 'Bot: token xato';
      case 4:
        return 'Bot: konflikt';
      default:
        return "Bot o'chiq";
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ble,
      builder: (context, _) {
        final s = ble.status;
        final t = Theme.of(context);
        final cs = t.colorScheme;
        final en = bv(s, 'en');
        final busy = bv(s, 'busy');
        final wifi = iv(s, 'wifi');
        final tg = iv(s, 'tg');
        final ns = iv(s, 'ns', -1);

        return RefreshIndicator(
          onRefresh: ble.refreshAll,
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              // ---------------- Soat ----------------
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      s.isEmpty ? '--:--:--' : sv(s, 't'),
                      style: t.textTheme.displayMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text('${sv(s, 'd')}  ·  ${sv(s, 'w')}', style: t.textTheme.titleMedium),
                    if (s.isNotEmpty && !bv(s, 'rtc'))
                      _warn(context, 'Soat moduli (DS3231) topilmadi. Simlarni tekshiring: SDA→5, SCL→6.'),
                    if (bv(s, 'lost'))
                      _warn(context,
                          "Soat moduli quvvatsiz qolgan — vaqt noto'g'ri bo'lishi mumkin. Pastdagi tugma bilan vaqtni sozlang va CR2032 batareyani tekshiring."),
                    if (bv(s, 'frz'))
                      _warn(context, "Soat moduli javob bermayapti — qo'ng'iroqlar chalinmasligi mumkin!"),
                  ]),
                ),
              ),

              // ---------------- Holat ----------------
              SectionCard(title: 'Holat', icon: Icons.info_outline, children: [
                Text(sv(s, 'st'), style: t.textTheme.titleMedium),
                const SizedBox(height: 6),
                if (sv(s, 'nx').isNotEmpty) ...[
                  Text('Keyingi: ${sv(s, 'nx')}'),
                  Text('Qolgan vaqt: ${fmtLeft(ns)}',
                      style: TextStyle(color: cs.tertiary, fontWeight: FontWeight.w600)),
                ] else
                  Text(en ? "Keyingi qo'ng'iroq yo'q" : "Ta'til rejimi — jadval o'chiq"),
                const SizedBox(height: 10),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  StateChip('Zvonok', on: bv(s, 'bell')),
                  StateChip('Usilitel', on: bv(s, 'amp')),
                  StateChip(bv(s, 'mp3') ? 'MP3 (${iv(s, 'nf')} fayl)' : "MP3 yo'q",
                      on: bv(s, 'mp3'), bad: s.isNotEmpty && !bv(s, 'mp3')),
                  StateChip(_wifiText(wifi), on: wifi == 2, bad: wifi >= 3),
                  StateChip(_tgText(tg), on: tg == 2, bad: tg >= 3),
                ]),
                if (wifi == 2 && sv(s, 'ip').isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('IP: ${sv(s, 'ip')} · signal ${iv(s, 'rssi')} dBm', style: t.textTheme.bodySmall),
                  ),
              ]),

              // ---------------- Jadval yoqilgan / ta'til ----------------
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: SwitchListTile(
                  secondary: Icon(en ? Icons.event_available : Icons.beach_access),
                  title: const Text("Jadval bo'yicha chalish"),
                  subtitle: Text(en ? 'Yoqilgan' : "O'chiq — ta'til rejimi"),
                  value: en,
                  onChanged: s.isEmpty
                      ? null
                      : (v) async {
                          if (!v) {
                            final ok = await confirm(context, "Ta'til rejimi",
                                "Jadval bo'yicha qo'ng'iroqlar chalinmaydi. Qayta yoqmaguningizcha shunday qoladi.",
                                ok: "O'chirish");
                            if (!ok) return;
                          }
                          await _do({'c': 'setcfg', 'en': v}, v ? 'Jadval yoqildi' : "Ta'til rejimi yoqildi");
                          ble.request({'c': 'status'});
                        },
                ),
              ),

              // ---------------- Vaqt ----------------
              SectionCard(title: 'Vaqtni sozlash', icon: Icons.schedule, children: [
                FilledButton.icon(
                  onPressed: _syncTime,
                  icon: const Icon(Icons.phone_android),
                  label: const Text('Telefon vaqti bilan sozlash'),
                ),
                const SizedBox(height: 6),
                Text(
                  bv(s, 'ntp')
                      ? 'Internet orqali tekshirilgan: ${fmtLeft(iv(s, 'ntpa'))} oldin'
                      : "Wi-Fi ulansa, vaqt internetdan avtomatik to'g'rilanadi",
                  style: t.textTheme.bodySmall,
                ),
              ]),

              // ---------------- Qo'lda ----------------
              SectionCard(title: "Qo'lda boshqarish", icon: Icons.touch_app, children: [
                Listener(
                  onPointerDown: (_) => _ringStart(),
                  onPointerUp: (_) => _ringStop(),
                  onPointerCancel: (_) => _ringStop(),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    height: 88,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _ringing ? Colors.green.shade600 : Colors.orange.shade800,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Text(
                      '🔔  ZVONOK (bosib turing)',
                      style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text("Bosib turgan vaqtingizda chaladi, qo'yib yuborsangiz to'xtaydi.",
                    style: t.textTheme.bodySmall),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: busy ? null : () => _do({'c': 'beep'}, 'Zvonok chalinmoqda'),
                  icon: const Icon(Icons.notifications_active),
                  label: const Text("Haqiqiy zvonok (sozlamadagi signal soni)"),
                ),
                const Divider(height: 28),
                Row(children: [
                  Expanded(
                    child: DropdownButton<int>(
                      isExpanded: true,
                      value: _track,
                      items: [
                        for (int n = 0; n <= 30; n++)
                          DropdownMenuItem(value: n, child: Text(ble.trackLabel(n), overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) => setState(() => _track = v ?? 0),
                    ),
                  ),
                ]),
                const SizedBox(height: 6),
                Row(children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _do({'c': 'music', 'n': _track}, 'Musiqa yoqildi (usilitel ham yonadi)'),
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Chalish'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => _do({'c': 'musicoff'}, "To'xtatildi"),
                      icon: const Icon(Icons.stop),
                      label: const Text("To'xtatish"),
                    ),
                  ),
                ]),
              ]),

              // ---------------- Tarix ----------------
              Card(
                child: ListTile(
                  leading: const Icon(Icons.history),
                  title: const Text('Oxirgi chalinganlar'),
                  subtitle: Text('Yonganidan beri: ${iv(s, 'ring')} ta · ishga tushish №${iv(s, 'boot')}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _showLog,
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _warn(BuildContext context, String text) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: cs.errorContainer, borderRadius: BorderRadius.circular(10)),
      child: Row(children: [
        Icon(Icons.warning_amber, color: cs.onErrorContainer),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: TextStyle(color: cs.onErrorContainer))),
      ]),
    );
  }
}
