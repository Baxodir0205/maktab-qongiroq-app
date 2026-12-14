// Wi-Fi (va internetdan vaqt) hamda Telegram bot sahifalari

import 'dart:async';
import 'package:flutter/material.dart';

import 'ble.dart';
import 'models.dart';
import 'settings_tab.dart';
import 'theme.dart';
import 'widgets.dart';

Widget _statusLine(BuildContext context, String label, (String, Color) st) {
  final c = C.of(context);
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(children: [
      Text(label, style: TextStyle(color: c.muted, fontSize: 14)),
      const SizedBox(width: 12),
      Expanded(
        child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: st.$2, shape: BoxShape.circle)),
          const SizedBox(width: 7),
          Flexible(child: Text(st.$1, textAlign: TextAlign.right, style: const TextStyle(fontSize: 14))),
        ]),
      ),
    ]),
  );
}

// ================================================================
//  Wi-Fi
// ================================================================
class WifiPage extends StatefulWidget {
  const WifiPage({super.key});

  @override
  State<WifiPage> createState() => _WifiPageState();
}

class _WifiPageState extends State<WifiPage> {
  late bool _won = bv(ble.cfg, 'won');
  late bool _ntp = ble.cfg.containsKey('ntp') ? bv(ble.cfg, 'ntp') : true;
  late int _tz = _initTz();
  late final TextEditingController _ssid = TextEditingController(text: sv(ble.cfg, 'wssid'));
  final _wpass = TextEditingController();
  bool _showPass = false;
  bool _saving = false;

  int _initTz() {
    final z = iv(ble.cfg, 'tz', 5);
    return z < -12 ? -12 : (z > 14 ? 14 : z);
  }

  @override
  void dispose() {
    _ssid.dispose();
    _wpass.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_won && _ssid.text.trim().isEmpty) {
      snack(context, 'Wi-Fi tarmog‘i nomini kiriting');
      return;
    }
    final old = ble.cfg;
    final v = <String, dynamic>{'ntp': _ntp, 'tz': _tz};
    // Wi-Fi faqat o'zgargan bo'lsa yuboriladi (aks holda qurilma qayta ulanadi)
    if (_won != bv(old, 'won')) v['won'] = _won;
    if (_ssid.text.trim() != sv(old, 'wssid')) v['wssid'] = _ssid.text.trim();
    if (_wpass.text.isNotEmpty) v['wpass'] = _wpass.text;
    setState(() => _saving = true);
    final ok = await saveCfg(context, v);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) _wpass.clear();
  }

  (String, Color) _status(Map s, C c) {
    switch (iv(s, 'wifi')) {
      case 1:
        return ('Ulanmoqda...', c.warn);
      case 2:
        return ('Ulangan · ${sv(s, 'ip')}', c.ok);
      case 3:
        return ('Tarmoq topilmadi', c.danger);
      case 4:
        return ('Ulanib bo‘lmadi (parol xato?)', c.danger);
      default:
        return ("O‘chirilgan", c.muted);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ble,
      builder: (context, _) {
        final c = C.of(context);
        final s = ble.status;
        final cfg = ble.cfg;
        return SubPage(
          title: 'Wi-Fi',
          bottom: DarkButton('Saqlash', busy: _saving, onTap: _save),
          children: [
            Text(
              'Maktab Wi-Fi’si Telegram bot va soatni internetdan to‘g‘rilash uchun kerak. Faqat 2.4 GHz tarmoqlar ishlaydi.',
              style: TextStyle(color: c.muted, fontSize: 14),
            ),
            const GroupTitle('Tarmoq'),
            Group(children: [
              ItemRow('Wi-Fi ga ulanish', trailing: Switch(value: _won, onChanged: (v) => setState(() => _won = v))),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  TextField(
                    controller: _ssid,
                    maxLength: 32,
                    decoration: const InputDecoration(hintText: 'Tarmoq nomi (SSID)', counterText: ''),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _wpass,
                    obscureText: !_showPass,
                    maxLength: 64,
                    decoration: InputDecoration(
                      hintText: bv(cfg, 'wpset') ? 'Parol saqlangan' : 'Wi-Fi paroli',
                      counterText: '',
                      suffixIcon: IconButton(
                        icon: Icon(_showPass ? Icons.visibility_off : Icons.visibility, color: c.muted),
                        onPressed: () => setState(() => _showPass = !_showPass),
                      ),
                    ),
                  ),
                  if (bv(cfg, 'wpset'))
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => saveCfg(context, {'wpass': ''}),
                        child: Text('Parolsiz (ochiq) tarmoq',
                            style: TextStyle(color: c.muted, fontSize: 14, decoration: TextDecoration.underline)),
                      ),
                    ),
                ]),
              ),
              _statusLine(context, 'Holat', _status(s, c)),
              if (iv(s, 'wifi') == 2) ItemRow('Signal', value: '${iv(s, 'rssi')} dBm'),
            ]),
            const GroupTitle('Internetdan vaqt'),
            Group(children: [
              ItemRow("Soatni avtomatik to‘g‘rilash",
                  hint: bv(s, 'ntp') ? 'oxirgi tekshiruv: ${fmtLeft(iv(s, 'ntpa'))} oldin' : 'Wi-Fi ulangach tekshiriladi',
                  trailing: Switch(value: _ntp, onChanged: (v) => setState(() => _ntp = v))),
              ItemRow('Vaqt mintaqasi',
                  hint: _tz == 5 ? 'Toshkent' : null,
                  trailing: MiniStepper(value: _tz, min: -12, max: 14, unit: 'UTC', onChanged: (v) => setState(() => _tz = v))),
            ]),
          ],
        );
      },
    );
  }
}

// ================================================================
//  Telegram bot
// ================================================================
class TelegramPage extends StatefulWidget {
  const TelegramPage({super.key});

  @override
  State<TelegramPage> createState() => _TelegramPageState();
}

class _TelegramPageState extends State<TelegramPage> {
  late bool _tgon = bv(ble.cfg, 'tgon');
  final _token = TextEditingController();
  bool _saving = false;
  Timer? _joinTimer;

  @override
  void dispose() {
    _joinTimer?.cancel();
    _token.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_tgon && !bv(ble.cfg, 'tgset') && _token.text.trim().isEmpty) {
      snack(context, 'Telegram bot tokenini kiriting');
      return;
    }
    if (_tgon && !bv(ble.cfg, 'won')) {
      final ok = await confirm(context, 'Wi-Fi o‘chiq',
          "Bot ishlashi uchun qurilma Wi-Fi orqali internetga ulanishi kerak. «Wi-Fi» bo‘limida tarmoqni sozlang.",
          ok: 'Baribir saqlash');
      if (!ok) return;
    }
    final v = <String, dynamic>{'tgon': _tgon};
    if (_token.text.trim().isNotEmpty) v['tgtok'] = _token.text.trim();
    if (!mounted) return;
    setState(() => _saving = true);
    final ok = await saveCfg(context, v);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) _token.clear();
  }

  Future<void> _clearToken() async {
    final ok = await confirm(context, 'Tokenni o‘chirish', 'Bot o‘chiriladi va token qurilmadan o‘chiriladi.',
        ok: "O‘chirish", danger: true);
    if (!ok || !mounted) return;
    await saveCfg(context, {'tgtok': '', 'tgon': false});
    if (mounted) setState(() => _tgon = false);
  }

  /// «Foydalanuvchi qo'shish»: 5 daqiqa ichida botga /start yozgan kishi qo'shiladi
  Future<void> _join(bool on) async {
    final e = await ble.run({'c': 'tgjoin', 'on': on});
    if (e != null) {
      if (mounted) snack(context, e);
      return;
    }
    await ble.request({'c': 'status'});
    _joinTimer?.cancel();
    if (!on) return;
    final before = ((ble.cfg['adm'] as List?) ?? []).length;
    _joinTimer = Timer.periodic(const Duration(seconds: 2), (t) async {
      if (!mounted) return t.cancel();
      await ble.request({'c': 'status'});
      await ble.request({'c': 'cfg'});
      final now = ((ble.cfg['adm'] as List?) ?? []).length;
      if (now > before && mounted) snack(context, 'Yangi foydalanuvchi qo‘shildi');
      if (now > before || iv(ble.status, 'tgj') <= 0) t.cancel();
    });
  }

  Future<void> _delAdmin(int id, String name) async {
    final ok = await confirm(context, 'Ruxsatni olish', '«$name» endi botni boshqara olmaydi.',
        ok: 'Olib tashlash', danger: true);
    if (!ok) return;
    final e = await ble.run({'c': 'tgdel', 'id': id});
    await ble.request({'c': 'cfg'});
    if (mounted) snack(context, e ?? 'Olib tashlandi');
  }

  (String, Color) _status(Map s, C c) {
    switch (iv(s, 'tg')) {
      case 1:
        return (iv(s, 'wifi') == 2 ? 'Telegram’ga ulanmoqda...' : 'Wi-Fi kutilmoqda', c.warn);
      case 2:
        return (bv(s, 'tgx') ? 'Ishlayapti (sertifikat tekshiruvisiz)' : 'Ishlayapti', c.ok);
      case 3:
        return ("Token noto‘g‘ri", c.danger);
      case 4:
        return ('Konflikt: token boshqa joyda ishlatilyapti', c.danger);
      default:
        return ("O‘chirilgan", c.muted);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ble,
      builder: (context, _) {
        final c = C.of(context);
        final s = ble.status;
        final cfg = ble.cfg;
        final admins = ((cfg['adm'] as List?) ?? []).whereType<Map>().toList();

        return SubPage(
          title: 'Telegram bot',
          bottom: DarkButton('Saqlash', busy: _saving, onTap: _save),
          children: [
            Text(
              'Bot orqali qo‘ng‘iroqni masofadan boshqarasiz: zvonok, musiqa, ta’til, holat.',
              style: TextStyle(color: c.muted, fontSize: 14),
            ),
            const GroupTitle('Bot'),
            Group(children: [
              ItemRow('Bot orqali boshqarish',
                  trailing: Switch(value: _tgon, onChanged: (v) => setState(() => _tgon = v))),
              if (sv(s, 'tgu').isNotEmpty) ItemRow('Bot nomi', value: '@${sv(s, 'tgu')}', valueColor: c.cold),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  TextField(
                    controller: _token,
                    decoration: InputDecoration(
                      hintText: bv(cfg, 'tgset') ? 'Saqlangan: ${sv(cfg, 'tgtok')}' : 'Bot tokeni (123456789:AAH...)',
                    ),
                  ),
                  if (bv(cfg, 'tgset'))
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: _clearToken,
                        child: Text("Tokenni o‘chirish",
                            style: TextStyle(color: c.danger, fontSize: 14, decoration: TextDecoration.underline)),
                      ),
                    ),
                ]),
              ),
              _statusLine(context, 'Holat', _status(s, c)),
            ]),

            GroupTitle('Boshqara oladiganlar (${admins.length}/5)'),
            Group(children: [
              if (admins.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text("Hali hech kim yo‘q.", style: TextStyle(color: c.muted, fontSize: 14)),
                ),
              for (final a in admins)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(children: [
                    const IconTile(Icons.person_outline, size: 34),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(sv(a, 'n'), style: const TextStyle(fontWeight: FontWeight.w500)),
                        Text('ID ${sv(a, 'id')}', style: TextStyle(color: c.muted, fontSize: 13)),
                      ]),
                    ),
                    IconButton(
                      icon: Icon(Icons.delete_outline, color: c.danger),
                      onPressed: () => _delAdmin(iv(a, 'id'), sv(a, 'n')),
                    ),
                  ]),
                ),
            ]),

            const SizedBox(height: 12),
            if (iv(s, 'tgj') > 0) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: c.coldBg, borderRadius: BorderRadius.circular(16)),
                child: Text(
                  'Telegramda botingizni oching va /start yozing.\nQoldi: ${iv(s, 'tgj') ~/ 60}:${two(iv(s, 'tgj') % 60)}',
                  style: TextStyle(color: c.ink, fontSize: 15, height: 1.4),
                ),
              ),
              const SizedBox(height: 10),
              OutlineBtn('Bekor qilish', icon: Icons.close, onTap: () => _join(false)),
            ] else
              OutlineBtn('Foydalanuvchi qo‘shish', icon: Icons.person_add_alt_1_outlined,
                  onTap: admins.length >= 5 ? null : () => _join(true)),

            const GroupTitle('Qanday ulash'),
            Group(padding: const EdgeInsets.all(16), divided: false, children: [
              Text(
                "1. Telegramda @BotFather ga /newbot yozing va bot yarating.\n"
                "2. U bergan tokenni yuqoriga kiriting, «Bot orqali boshqarish»ni yoqing va saqlang.\n"
                "3. Botingizga /start yozing. Birinchi yozgan odam avtomatik qo‘shiladi, parol kerak emas. Keyingi odamlar uchun «Foydalanuvchi qo‘shish» ni bosing.\n"
                "4. Pastdagi tugmalar: Zvonok, Holat, Jadval, Musiqa, To‘xtatish, Ta’til.",
                style: TextStyle(color: c.muted, fontSize: 14, height: 1.5),
              ),
            ]),
          ],
        );
      },
    );
  }
}
