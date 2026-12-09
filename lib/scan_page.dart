// Qurilmani qidirish va ulanish ekrani

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import 'ble.dart';
import 'home_page.dart';
import 'widgets.dart';

class ScanPage extends StatefulWidget {
  final String? message;
  const ScanPage({super.key, this.message});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  List<ScanResult> _results = [];
  bool _scanning = false;
  bool _showAll = false;
  bool _busy = false;
  String _busyText = '';
  BluetoothAdapterState _adapter = BluetoothAdapterState.unknown;
  String? _lastId;
  String _lastName = '';

  StreamSubscription<List<ScanResult>>? _resSub;
  StreamSubscription<bool>? _scanSub;
  StreamSubscription<BluetoothAdapterState>? _adSub;

  @override
  void initState() {
    super.initState();
    _resSub = FlutterBluePlus.scanResults.listen((r) {
      if (mounted) setState(() => _results = r);
    });
    _scanSub = FlutterBluePlus.isScanning.listen((v) {
      if (mounted) setState(() => _scanning = v);
    });
    _adSub = FlutterBluePlus.adapterState.listen((s) {
      if (!mounted) return;
      final wasOn = _adapter == BluetoothAdapterState.on;
      setState(() => _adapter = s);
      if (s == BluetoothAdapterState.on && !wasOn) _scan();
    });
    BleService.lastDevice().then((v) {
      if (mounted && v != null) {
        setState(() {
          _lastId = v.$1;
          _lastName = v.$2;
        });
      }
    });
    final msg = widget.message;
    if (msg != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) snack(context, msg);
      });
    }
  }

  @override
  void dispose() {
    _resSub?.cancel();
    _scanSub?.cancel();
    _adSub?.cancel();
    FlutterBluePlus.stopScan().catchError((_) {});
    super.dispose();
  }

  Future<void> _scan() async {
    if (_adapter != BluetoothAdapterState.on) return;
    try {
      await FlutterBluePlus.startScan(
        withServices: _showAll ? <Guid>[] : [kSvcUuid],
        timeout: const Duration(seconds: 8),
      );
    } catch (e) {
      if (mounted) snack(context, "Qidirib bo'lmadi: $e");
    }
  }

  Future<void> _stopScan() async {
    try {
      await FlutterBluePlus.stopScan();
    } catch (_) {}
  }

  String _nameOf(ScanResult r) {
    if (r.advertisementData.advName.isNotEmpty) return r.advertisementData.advName;
    if (r.device.platformName.isNotEmpty) return r.device.platformName;
    return 'Nomsiz qurilma';
  }

  Future<void> _connect(BluetoothDevice d, String name) async {
    if (_busy) return;
    await _stopScan();
    if (!mounted) return;
    setState(() {
      _busy = true;
      _busyText = 'Ulanmoqda...';
    });

    await ble.connect(d, name);
    if (!mounted) return;
    if (ble.link != Link.needPin) {
      setState(() => _busy = false);
      snack(context, ble.lastError ?? "Ulanib bo'lmadi");
      return;
    }

    String? pin = await BleService.savedPin(d.remoteId.str);
    String? err;
    while (mounted && ble.link == Link.needPin) {
      if (pin == null) {
        pin = await askPin(context, name: name, error: err);
        if (pin == null || pin.isEmpty) {
          await ble.disconnect();
          break;
        }
      }
      if (!mounted) return;
      setState(() => _busyText = 'Parol tekshirilmoqda...');
      final ok = await ble.auth(pin);
      if (ok) break;
      err = ble.lastError ?? "Parol noto'g'ri";
      pin = null;
    }

    if (!mounted) return;
    setState(() => _busy = false);
    if (ble.ready) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomePage()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final on = _adapter == BluetoothAdapterState.on;
    final t = Theme.of(context);

    Widget body;
    if (_busy) {
      body = Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(_busyText),
        ]),
      );
    } else if (!on) {
      final unauthorized = _adapter == BluetoothAdapterState.unauthorized;
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.bluetooth_disabled, size: 64, color: t.colorScheme.outline),
            const SizedBox(height: 12),
            Text(
              unauthorized
                  ? "Bluetooth uchun ruxsat berilmagan.\nTelefon sozlamalarida ilovaga «Yaqin atrofdagi qurilmalar» ruxsatini bering."
                  : "Bluetooth o'chiq",
              textAlign: TextAlign.center,
              style: t.textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            if (!unauthorized)
              FilledButton.icon(
                onPressed: () async {
                  try {
                    await FlutterBluePlus.turnOn();
                  } catch (_) {}
                },
                icon: const Icon(Icons.bluetooth),
                label: const Text('Yoqish'),
              ),
          ]),
        ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: _scan,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Text('Qurilmani tanlang', style: t.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (_lastId != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.history),
                  title: Text(_lastName.isEmpty ? 'Oxirgi qurilma' : _lastName),
                  subtitle: Text('Oxirgi ulangan · $_lastId'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _connect(BluetoothDevice.fromId(_lastId!), _lastName),
                ),
              ),
            for (final r in _results)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.notifications_active),
                  title: Text(_nameOf(r)),
                  subtitle: Text('${r.device.remoteId.str} · ${r.rssi} dBm'),
                  trailing: Icon(
                    r.rssi > -70
                        ? Icons.signal_cellular_alt
                        : (r.rssi > -85 ? Icons.signal_cellular_alt_2_bar : Icons.signal_cellular_alt_1_bar),
                  ),
                  onTap: () => _connect(r.device, _nameOf(r)),
                ),
              ),
            if (_scanning)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (_results.isEmpty && !_scanning)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  "Qurilma topilmadi.\n"
                  "• Qurilmaga tok berilganini tekshiring\n"
                  "• Telefonni qurilmaga yaqinroq olib boring\n"
                  "• Qurilmaga boshqa telefon ulanib turgan bo'lsa, u uzilishi kerak\n"
                  "• Pastga tortib yoki «Qidirish» tugmasi bilan qayta qidiring",
                  style: t.textTheme.bodyMedium,
                ),
              ),
            const SizedBox(height: 8),
            SwitchListTile(
              title: const Text("Barcha BLE qurilmalarni ko'rsatish"),
              subtitle: const Text('Qurilma ro‘yxatda chiqmasa yoqib ko‘ring'),
              value: _showAll,
              onChanged: (v) {
                setState(() => _showAll = v);
                _scan();
              },
            ),
            const SizedBox(height: 80),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Maktab qo‘ng‘irog‘i')),
      body: body,
      floatingActionButton: (on && !_busy)
          ? FloatingActionButton.extended(
              onPressed: _scanning ? _stopScan : _scan,
              icon: Icon(_scanning ? Icons.stop : Icons.search),
              label: Text(_scanning ? "To'xtatish" : 'Qidirish'),
            )
          : null,
    );
  }
}
