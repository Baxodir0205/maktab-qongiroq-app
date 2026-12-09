// "Internet" bo'limi: maktab Wi-Fi'si, internetdan vaqt (NTP), Telegram bot

import 'dart:convert';

import 'package:flutter/material.dart';

import 'ble.dart';
import 'models.dart';
import 'widgets.dart';

class InternetTab extends StatefulWidget {
  const InternetTab({super.key});

  @override
  State<InternetTab> createState() => _InternetTabState();
}

class _InternetTabState extends State<InternetTab> {
  final _ssid = TextEditingController();
  final _wpass = TextEditingController();
  final _token = TextEditingController();
  bool _won = false, _ntp = true, _tgon = false;
  int _tz = 5;
  bool _showPass = false;
  bool _dirty = false;
  bool _saving = false;
  String _sig = '';

  @override
  void initState() {
    super.initState();
    _load();
    ble.addListener(_onBle);
  }

  @override
  void dispose() {
    ble.removeListener(_onBle);
    _ssid.dispose();
    _wpass.dispose();
    _token.dispose();
    super.dispose();
  }

  void _onBle() {
    final s = jsonEncode(ble.cfg);
    if (s != _sig && !_dirty && mounted) setState(_load);
  }

  void _load() {
    final c = ble.cfg;
    _sig = jsonEncode(c);
    _won = bv(c, 'won');
    _ssid.text = sv(c, 'wssid');
    _wpass.clear();
    _ntp = c.containsKey('ntp') ? bv(c, 'ntp') : true;
    final z = iv(c, 'tz', 5);
    _tz = z < -12 ? -12 : (z > 14 ? 14 : z);
    _tgon = bv(c, 'tgon');
    _token.clear();
    _dirty = false;
  }

  void _touch() {
    if (!_dirty) setState(() => _dirty = true);
  }

  Future<void> _save() async {
    if (_won && _ssid.text.trim().isEmpty) {
      snack(context, 'Wi-Fi tarmog‘i nomini kiriting');
      return;
    }
    final tokenSaved = bv(ble.cfg, 'tgset');
    if (_tgon && !tokenSaved && _token.text.trim().isEmpty) {
      snack(context, 'Telegram bot tokenini kiriting');
      return;
    }
    if (_tgon && !_won) {
      final ok = await confirm(context, 'Wi-Fi o‘chiq',
          "Telegram bot ishlashi uchun qurilma Wi-Fi orqali internetga ulanishi kerak. Baribir saqlaysizmi?",
          ok: 'Saqlash');
      if (!ok) return;
    }
    final old = ble.cfg;
    final cmd = <String, dynamic>{
      'c': 'setcfg',
      'ntp': _ntp,
      'tz': _tz,
      'tgon': _tgon,
    };
    // Wi-Fi faqat o'zgargan bo'lsa yuboriladi (aks holda qurilma qayta ulanadi)
    if (_won != bv(old, 'won')) cmd['won'] = _won;
    if (_ssid.text.trim() != sv(old, 'wssid')) cmd['wssid'] = _ssid.text.trim();
    if (_wpass.text.isNotEmpty) cmd['wpass'] = _wpass.text;
    if (_token.text.trim().isNotEmpty) cmd['tgtok'] = _token.text.trim();

    setState(() => _saving = true);
    final e = await ble.run(cmd);
    _dirty = false;
    await ble.request({'c': 'cfg'});
    if (!mounted) return;
    setState(() {
      _saving = false;
      _load();
    });
    snack(context, e ?? 'Saqlandi. Wi-Fi ulanishi 10–20 soniya olishi mumkin.');
  }

  Future<void> _clearWifiPass() async {
    final e = await ble.run({'c': 'setcfg', 'wpass': ''});
    await ble.request({'c': 'cfg'});
    if (mounted) snack(context, e ?? 'Wi-Fi paroli o‘chirildi (ochiq tarmoq)');
  }

  Future<void> _clearToken() async {
    final ok = await confirm(context, 'Tokenni o‘chirish', 'Bot o‘chiriladi va token qurilmadan o‘chiriladi.', ok: "O'chirish");
    if (!ok) return;
    final e = await ble.run({'c': 'setcfg', 'tgtok': '', 'tgon': false});
    await ble.request({'c': 'cfg'});
    if (mounted) snack(context, e ?? 'Token o‘chirildi');
  }

  Future<void> _delAdmin(int id, String name) async {
    final ok = await confirm(context, 'Ruxsatni olish', '«$name» endi botni boshqara olmaydi.', ok: 'Olib tashlash');
    if (!ok) return;
    final e = await ble.run({'c': 'tgdel', 'id': id});
    await ble.request({'c': 'cfg'});
    if (mounted) snack(context, e ?? 'Olib tashlandi');
  }

  String _wifiStatus(Map s) {
    switch (iv(s, 'wifi')) {
      case 1:
        return 'Ulanmoqda...';
      case 2:
        return 'Ulangan · IP ${sv(s, 'ip')} · signal ${iv(s, 'rssi')} dBm';
      case 3:
        return 'Tarmoq topilmadi (nomi to‘g‘rimi? qurilma routerga yaqinmi?)';
      case 4:
        return 'Ulanib bo‘lmadi (parol xato bo‘lishi mumkin)';
      default:
        return "O'chiq";
    }
  }

  String _tgStatus(Map s) {
    switch (iv(s, 'tg')) {
      case 1:
        return iv(s, 'wifi') == 2 ? 'Telegram serveriga ulanmoqda...' : 'Wi-Fi ulanishini kutmoqda';
      case 2:
        return bv(s, 'tgx') ? 'Ishlayapti (sertifikat tekshiruvisiz)' : 'Ishlayapti ✓';
      case 3:
        return "Token noto'g'ri — @BotFather dagi tokenni qayta tekshiring";
      case 4:
        return 'Konflikt: shu token boshqa joyda ham ishlatilyapti (webhook yoki boshqa qurilma)';
      default:
        return "O'chiq";
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ble,
      builder: (context, _) {
        final t = Theme.of(context);
        final s = ble.status;
        final c = ble.cfg;
        final admins = ((c['adm'] as List?) ?? []).whereType<Map>().toList();

        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            // ---------------- Wi-Fi ----------------
            SectionCard(title: 'Maktab Wi-Fi tarmog‘i', icon: Icons.wifi, children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Wi-Fi ga ulanish'),
                subtitle: const Text('Telegram bot va internetdan vaqt uchun kerak'),
                value: _won,
                onChanged: (v) {
                  _dirty = true;
                  setState(() => _won = v);
                },
              ),
              TextField(
                controller: _ssid,
                maxLength: 32,
                decoration: const InputDecoration(
                  labelText: 'Tarmoq nomi (SSID)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (_) => _touch(),
              ),
              TextField(
                controller: _wpass,
                obscureText: !_showPass,
                maxLength: 64,
                decoration: InputDecoration(
                  labelText: 'Wi-Fi paroli',
                  hintText: bv(c, 'wpset') ? "Saqlangan — o'zgartirmaslik uchun bo'sh qoldiring" : 'Parol',
                  border: const OutlineInputBorder(),
                  isDense: true,
                  suffixIcon: IconButton(
                    icon: Icon(_showPass ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _showPass = !_showPass),
                  ),
                ),
                onChanged: (_) => _touch(),
              ),
              if (bv(c, 'wpset'))
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(onPressed: _clearWifiPass, child: const Text('Saqlangan parolni o‘chirish (ochiq tarmoq)')),
                ),
              Text('Holat: ${_wifiStatus(s)}', style: t.textTheme.bodyMedium),
              const SizedBox(height: 4),
              Text('Faqat 2.4 GHz tarmoqlar ishlaydi (5 GHz emas).', style: t.textTheme.bodySmall),
            ]),

            // ---------------- NTP ----------------
            SectionCard(title: 'Internetdan vaqt', icon: Icons.access_time, children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text("Soatni avtomatik to'g'rilash (NTP)"),
                subtitle: Text(bv(s, 'ntp')
                    ? 'Oxirgi tekshiruv: ${fmtLeft(iv(s, 'ntpa'))} oldin'
                    : 'Wi-Fi ulangach birinchi tekshiruv bo‘ladi'),
                value: _ntp,
                onChanged: (v) {
                  _dirty = true;
                  setState(() => _ntp = v);
                },
              ),
              Row(children: [
                const Text('Vaqt mintaqasi:  '),
                Expanded(
                  child: DropdownButton<int>(
                    isExpanded: true,
                    value: _tz,
                    items: [
                      for (int z = -12; z <= 14; z++)
                        DropdownMenuItem(
                          value: z,
                          child: Text('UTC${z >= 0 ? '+' : ''}$z${z == 5 ? '  (Toshkent)' : ''}'),
                        ),
                    ],
                    onChanged: (v) {
                      _dirty = true;
                      setState(() => _tz = v ?? 5);
                    },
                  ),
                ),
              ]),
            ]),

            // ---------------- Telegram ----------------
            SectionCard(title: 'Telegram bot', icon: Icons.send, children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Bot orqali boshqarish'),
                subtitle: Text('Holat: ${_tgStatus(s)}'),
                value: _tgon,
                onChanged: (v) {
                  _dirty = true;
                  setState(() => _tgon = v);
                },
              ),
              TextField(
                controller: _token,
                decoration: InputDecoration(
                  labelText: 'Bot tokeni',
                  hintText: bv(c, 'tgset') ? 'Saqlangan: ${sv(c, 'tgtok')}' : '123456789:AAH...',
                  helperText: bv(c, 'tgset') ? "O'zgartirmaslik uchun bo'sh qoldiring" : null,
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (_) => _touch(),
              ),
              if (bv(c, 'tgset'))
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(onPressed: _clearToken, child: const Text("Tokenni o'chirish")),
                ),
              const SizedBox(height: 8),
              Text('Botni boshqara oladiganlar (${admins.length}/5):', style: t.textTheme.titleSmall),
              if (admins.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text("Hali hech kim yo'q. Botga /login PAROL deb yozing.", style: t.textTheme.bodySmall),
                ),
              for (final a in admins)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: const Icon(Icons.person),
                  title: Text(sv(a, 'n')),
                  subtitle: Text('ID: ${sv(a, 'id')}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delAdmin(iv(a, 'id'), sv(a, 'n')),
                  ),
                ),
              const Divider(),
              Text(
                "Qanday ulash:\n"
                "1. Telegramda @BotFather ga /newbot yozing va bot yarating.\n"
                "2. U bergan tokenni shu yerga kiriting, «Bot orqali boshqarish»ni yoqing va saqlang.\n"
                "3. Yangi botingizga /login PAROL yozing (parol — qurilma paroli).\n"
                "4. Pastdagi tugmalar bilan boshqaring: Zvonok, Holat, Jadval, Musiqa, Ta'til.",
                style: t.textTheme.bodySmall,
              ),
            ]),

            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save),
              label: const Text('Saqlash'),
            ),
            if (_dirty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Saqlanmagan o‘zgarishlar bor',
                    textAlign: TextAlign.center, style: TextStyle(color: t.colorScheme.error)),
              ),
            const SizedBox(height: 32),
          ],
        );
      },
    );
  }
}
