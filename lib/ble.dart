// Qurilma bilan BLE orqali aloqa.
// Protokol: har bir xabar bitta JSON qator, oxirida '\n'.
//   ilova -> qurilma : RX xarakteristikaga yoziladi (MTU bo'laklarida)
//   qurilma -> ilova : TX xarakteristikadan notify bilan keladi

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

final Guid kSvcUuid = Guid('6e400001-b5a3-f393-e0a9-e50e24dcca9e');
final Guid kRxUuid = Guid('6e400002-b5a3-f393-e0a9-e50e24dcca9e');
final Guid kTxUuid = Guid('6e400003-b5a3-f393-e0a9-e50e24dcca9e');

enum Link { idle, connecting, needPin, ready }

/// Butun ilova uchun bitta ulanish
final BleService ble = BleService();

class BleService extends ChangeNotifier {
  BluetoothDevice? device;
  BluetoothCharacteristic? _rx;
  BluetoothCharacteristic? _tx;
  StreamSubscription<List<int>>? _valSub;
  StreamSubscription<BluetoothConnectionState>? _connSub;
  final List<int> _buf = [];
  final Map<String, Completer<Map<String, dynamic>>> _pending = {};
  Future<void> _chain = Future.value();
  bool _userDisconnect = false;

  Link link = Link.idle;
  String? lastError;
  String deviceName = '';
  String fw = '';

  Map<String, dynamic> status = {};
  Map<String, dynamic> cfg = {};
  List<Bell> bells = [];
  int maxBells = 40;
  List<String> tracks = List<String>.filled(30, '');

  bool get ready => link == Link.ready;

  // ------------------------------------------------------------
  //  Ulanish
  // ------------------------------------------------------------
  Future<void> connect(BluetoothDevice d, String name, {bool silent = false}) async {
    if (!silent) await disconnect();
    _userDisconnect = false;
    device = d;
    deviceName = name;
    link = Link.connecting;
    lastError = null;
    status = {};
    notifyListeners();
    try {
      await d.connect(timeout: const Duration(seconds: 15));
      final services = await d.discoverServices();
      BluetoothService? svc;
      for (final s in services) {
        if (s.serviceUuid == kSvcUuid) svc = s;
      }
      if (svc == null) {
        throw Exception("bu qurilma maktab qo'ng'irog'i emas");
      }
      for (final c in svc.characteristics) {
        if (c.characteristicUuid == kRxUuid) _rx = c;
        if (c.characteristicUuid == kTxUuid) _tx = c;
      }
      if (_rx == null || _tx == null) throw Exception('xizmat topilmadi');

      final sub = _tx!.onValueReceived.listen(_onData);
      _valSub = sub;
      d.cancelWhenDisconnected(sub);
      await _tx!.setNotifyValue(true);

      _connSub = d.connectionState.listen((s) {
        if (s == BluetoothConnectionState.disconnected) _onLost();
      });
      link = Link.needPin;
      notifyListeners();
    } catch (e) {
      lastError = "Ulanib bo'lmadi: ${_short(e)}";
      if (!silent) link = Link.idle;
      try {
        await d.disconnect();
      } catch (_) {}
      _cleanup();
      notifyListeners();
    }
  }

  Future<void> disconnect() async {
    _userDisconnect = true;
    final d = device;
    if (d != null) {
      try {
        await d.disconnect();
      } catch (_) {}
    }
    if (link != Link.idle) {
      link = Link.idle;
      _failPending('Uzildi');
      _cleanup();
      notifyListeners();
    }
  }

  bool _reconnecting = false;

  /// Kutilmagan uzilishda ekranni tark etmasdan o'zi qayta ulanadi (saqlangan parol bilan)
  Future<void> _reconnect(BluetoothDevice d, String name) async {
    _reconnecting = true;
    final pin = await savedPin(d.remoteId.str);
    for (int i = 0; i < 5 && !_userDisconnect && pin != null; i++) {
      await Future.delayed(Duration(milliseconds: 800 + 700 * i));
      if (_userDisconnect) break;
      await connect(d, name, silent: true);
      if (link == Link.needPin && await auth(pin)) {
        _reconnecting = false;
        return;
      }
    }
    _reconnecting = false;
    if (_userDisconnect) return;
    try {
      await d.disconnect();
    } catch (_) {}
    link = Link.idle;
    lastError = 'Qurilma bilan aloqa uzildi';
    _failPending('Aloqa uzildi');
    _cleanup();
    notifyListeners();
  }

  void _onLost() {
    if (link == Link.idle || _reconnecting) return;
    final d = device;
    if (!_userDisconnect && link == Link.ready && d != null) {
      link = Link.connecting;
      _failPending('Aloqa uzildi');
      _cleanup();
      notifyListeners();
      _reconnect(d, deviceName);
      return;
    }
    link = Link.idle;
    if (!_userDisconnect) lastError = 'Qurilma bilan aloqa uzildi';
    _failPending('Aloqa uzildi');
    _cleanup();
    notifyListeners();
  }

  void _cleanup() {
    _connSub?.cancel();
    _connSub = null;
    _valSub?.cancel();
    _valSub = null;
    _rx = null;
    _tx = null;
    _buf.clear();
    _chain = Future.value();
  }

  void _failPending(String msg) {
    final list = _pending.entries.toList();
    _pending.clear();
    for (final e in list) {
      if (!e.value.isCompleted) e.value.complete({'r': 'err', 'c': e.key, 'm': msg});
    }
  }

  static String _short(Object e) {
    final s = e.toString().replaceFirst('Exception: ', '');
    return s.length > 120 ? '${s.substring(0, 120)}...' : s;
  }

  // ------------------------------------------------------------
  //  Parol (PIN)
  // ------------------------------------------------------------
  Future<bool> auth(String pin) async {
    final r = await request({'c': 'auth', 'pin': pin});
    if (r['r'] == 'ok') {
      fw = sv(r, 'fw');
      if (sv(r, 'name').isNotEmpty) deviceName = sv(r, 'name');
      link = Link.ready;
      final d = device;
      if (d != null) await savePin(d.remoteId.str, pin, deviceName);
      notifyListeners();
      await refreshAll();
      return true;
    }
    lastError = sv(r, 'm').isEmpty ? "Parol noto'g'ri" : sv(r, 'm');
    notifyListeners();
    return false;
  }

  static Future<String?> savedPin(String id) async {
    final p = await SharedPreferences.getInstance();
    return p.getString('pin_$id');
  }

  static Future<void> savePin(String id, String pin, String name) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('pin_$id', pin);
    await p.setString('last_id', id);
    await p.setString('last_name', name);
  }

  static Future<(String, String)?> lastDevice() async {
    final p = await SharedPreferences.getInstance();
    final id = p.getString('last_id');
    if (id == null) return null;
    return (id, p.getString('last_name') ?? '');
  }

  // ------------------------------------------------------------
  //  Buyruq yuborish
  // ------------------------------------------------------------
  Future<void> refreshAll() async {
    await request({'c': 'cfg'});
    await request({'c': 'sched'});
    await request({'c': 'tracks'});
    await request({'c': 'status'});
  }

  /// Buyruq yuborib, javobini kutadi
  Future<Map<String, dynamic>> request(Map<String, dynamic> cmd,
      {Duration timeout = const Duration(seconds: 8)}) async {
    final c = cmd['c'] as String;
    if (_rx == null) return {'r': 'err', 'c': c, 'm': 'Qurilma ulanmagan'};
    final old = _pending.remove(c);
    if (old != null && !old.isCompleted) {
      old.complete({'r': 'err', 'c': c, 'm': 'Bekor qilindi'});
    }
    final comp = Completer<Map<String, dynamic>>();
    _pending[c] = comp;
    await send(cmd);
    try {
      return await comp.future.timeout(timeout);
    } on TimeoutException {
      if (identical(_pending[c], comp)) _pending.remove(c);
      return {'r': 'err', 'c': c, 'm': 'Qurilma javob bermadi'};
    }
  }

  /// null = bajarildi, aks holda xato matni
  Future<String?> run(Map<String, dynamic> cmd) async {
    final r = await request(cmd);
    if (r['r'] == 'ok') return null;
    final m = sv(r, 'm');
    return m.isEmpty ? 'Xato' : m;
  }

  /// Javob kutmasdan yuborish (yozishlar navbat bilan ketadi)
  Future<void> send(Map<String, dynamic> cmd) {
    final List<int> bytes = utf8.encode('${jsonEncode(cmd)}\n');
    final next = _chain.then((_) => _write(bytes));
    _chain = next;
    return next;
  }

  Future<void> _write(List<int> bytes) async {
    final rx = _rx;
    final d = device;
    if (rx == null || d == null) return;
    int chunk = d.mtuNow - 3;
    if (chunk < 20) chunk = 20;
    if (chunk > 500) chunk = 500;
    try {
      for (int i = 0; i < bytes.length; i += chunk) {
        final end = (i + chunk < bytes.length) ? i + chunk : bytes.length;
        await rx.write(bytes.sublist(i, end), withoutResponse: false);
      }
    } catch (e) {
      debugPrint('BLE yozish xatosi: $e');
    }
  }

  // ------------------------------------------------------------
  //  Kelgan ma'lumot
  // ------------------------------------------------------------
  void _onData(List<int> v) {
    _buf.addAll(v);
    while (true) {
      final idx = _buf.indexOf(10);
      if (idx < 0) break;
      final line = utf8.decode(_buf.sublist(0, idx), allowMalformed: true);
      _buf.removeRange(0, idx + 1);
      if (line.trim().isEmpty) continue;
      try {
        final m = jsonDecode(line);
        if (m is Map<String, dynamic>) _handle(m);
      } catch (e) {
        debugPrint('Noto\'g\'ri JSON: $line');
      }
    }
    if (_buf.length > 20000) _buf.clear();
  }

  void _handle(Map<String, dynamic> m) {
    final r = sv(m, 'r');
    switch (r) {
      case 'status':
        status = m;
        break;
      case 'sched':
        final list = (m['b'] as List?) ?? [];
        bells = list.whereType<Map<String, dynamic>>().map(Bell.fromJson).toList();
        maxBells = iv(m, 'max', 40);
        break;
      case 'cfg':
        cfg = m;
        if (sv(m, 'name').isNotEmpty) deviceName = sv(m, 'name');
        break;
      case 'tracks':
        final n = (m['n'] as List?) ?? [];
        tracks = List<String>.generate(30, (i) => i < n.length ? '${n[i]}' : '');
        break;
      case 'err':
        if (sv(m, 'm') == 'auth' && link == Link.ready) link = Link.needPin;
        break;
    }
    final key = (r == 'ok' || r == 'err') ? sv(m, 'c') : r;
    final comp = _pending.remove(key);
    if (comp != null && !comp.isCompleted) comp.complete(m);
    notifyListeners();
  }

  // ------------------------------------------------------------
  //  Yordamchi
  // ------------------------------------------------------------
  String trackLabel(int n) {
    if (n <= 0) return 'Tasodifiy (aralash)';
    if (n > 30) return '$n-trek';
    final name = tracks[n - 1];
    return name.isEmpty ? '$n-trek' : '$n - $name';
  }
}
