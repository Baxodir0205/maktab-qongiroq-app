// "Ulanish" ekrani: faqat maktab qo'ng'irog'i qurilmalarini qidiradi va ulanadi

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import 'ble.dart';
import 'home_page.dart';
import 'theme.dart';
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
      // Faqat bizning xizmat UUID si bor qurilmalar (boshqa Bluetooth qurilmalar ko'rinmaydi)
      final own = r.where((x) => x.advertisementData.serviceUuids.contains(kSvcUuid)).toList()
        ..sort((a, b) => b.rssi.compareTo(a.rssi));
      if (mounted) setState(() => _results = own);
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
        withServices: [kSvcUuid],
        timeout: const Duration(seconds: 10),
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
    return 'Maktab qo‘ng‘irog‘i';
  }

  String _signal(int rssi) {
    if (rssi > -65) return 'signal yaxshi';
    if (rssi > -80) return "signal o'rtacha";
    return 'signal zaif';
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

  Widget _devRow(IconData icon, String name, String sub, VoidCallback onTap) {
    final c = C.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [
          IconTile(icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
              Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.muted, fontSize: 13)),
            ]),
          ),
          Icon(Icons.chevron_right, color: c.muted),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    final on = _adapter == BluetoothAdapterState.on;
    final unauthorized = _adapter == BluetoothAdapterState.unauthorized;

    Widget status;
    if (!on) {
      status = StatusDot("Bluetooth yo'q", c.danger);
    } else if (_scanning) {
      status = StatusDot('Qidirilmoqda', c.warn);
    } else {
      status = StatusDot('Ulanmagan', c.muted);
    }

    final children = <Widget>[
      PageHeader('Ulanish', trailing: status),
      Text(
        "Maktab qo‘ng‘irog‘i qurilmasini tanlang. Ro‘yxatda faqat sizning qurilmalaringiz ko‘rinadi.",
        style: TextStyle(color: c.muted, fontSize: 15),
      ),
      const SizedBox(height: 16),
    ];

    if (_busy) {
      children.add(EmptyCard(icon: Icons.bluetooth, title: _busyText, text: 'Biroz kuting', loading: true));
    } else if (!on) {
      children.add(EmptyCard(
        icon: Icons.bluetooth_disabled,
        title: unauthorized ? 'Ruxsat berilmagan' : "Bluetooth o‘chiq",
        text: unauthorized
            ? "Telefon sozlamalarida ilovaga «Yaqin atrofdagi qurilmalar» ruxsatini bering."
            : 'Qurilmaga ulanish uchun telefonda Bluetooth’ni yoqing.',
        action: unauthorized
            ? null
            : DarkButton('Yoqish', icon: Icons.bluetooth, onTap: () async {
                try {
                  await FlutterBluePlus.turnOn();
                } catch (_) {}
              }),
      ));
    } else {
      final lastInList = _lastId != null && _results.any((r) => r.device.remoteId.str == _lastId);
      final rows = <Widget>[
        if (_lastId != null && !lastInList)
          _devRow(Icons.history, _lastName.isEmpty ? 'Oxirgi qurilma' : _lastName, 'Oxirgi ulangan qurilma',
              () => _connect(BluetoothDevice.fromId(_lastId!), _lastName)),
        for (final r in _results)
          _devRow(
            Icons.notifications_active_outlined,
            _nameOf(r),
            '${r.device.remoteId.str == _lastId ? 'Oxirgi ulangan · ' : ''}${_signal(r.rssi)}',
            () => _connect(r.device, _nameOf(r)),
          ),
      ];
      if (rows.isNotEmpty) {
        children.add(Group(children: rows));
        children.add(const SizedBox(height: 14));
      }
      if (_results.isEmpty) {
        children.add(EmptyCard(
          icon: Icons.bluetooth_searching,
          loading: _scanning,
          title: _scanning ? 'Qidirilmoqda...' : 'Qurilma topilmadi',
          text: _scanning
              ? 'Qurilma yaqinida turing'
              : "Qurilmaga tok berilganini tekshiring va telefonni yaqinroq olib boring. "
                  "Boshqa telefon ulanib turgan bo‘lsa, u uzilishi kerak.",
          action: _scanning ? null : DarkButton('Qayta qidirish', icon: Icons.refresh, onTap: _scan),
        ));
      } else if (!_scanning) {
        children.add(OutlineBtn('Qayta qidirish', icon: Icons.refresh, onTap: _scan));
      }
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _scan,
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 28), children: children),
        ),
      ),
    );
  }
}
