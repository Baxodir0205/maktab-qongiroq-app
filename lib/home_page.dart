// Asosiy ekran: pastki menyu bilan 4 ta bo'lim

import 'dart:async';

import 'package:flutter/material.dart';

import 'ble.dart';
import 'internet_tab.dart';
import 'scan_page.dart';
import 'schedule_tab.dart';
import 'settings_tab.dart';
import 'status_tab.dart';
import 'widgets.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    ble.addListener(_onBle);
  }

  @override
  void dispose() {
    ble.removeListener(_onBle);
    super.dispose();
  }

  void _onBle() {
    if (_leaving || !mounted) return;
    if (ble.link == Link.idle || ble.link == Link.needPin) {
      _leaving = true;
      final msg = ble.link == Link.needPin ? 'Qaytadan kirish kerak' : (ble.lastError ?? 'Aloqa uzildi');
      if (ble.link == Link.needPin) ble.disconnect();
      scheduleMicrotask(() {
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => ScanPage(message: msg)),
          (r) => false,
        );
      });
    }
  }

  Future<void> _menu(String v) async {
    if (v == 'refresh') {
      await ble.refreshAll();
      if (mounted) snack(context, 'Yangilandi');
    } else if (v == 'reboot') {
      final ok = await confirm(context, 'Qayta ishga tushirish',
          "Qurilma qayta yuklanadi va aloqa uziladi. 10–15 soniyadan keyin qayta ulaning.");
      if (ok) await ble.send({'c': 'reboot'});
    } else if (v == 'disconnect') {
      await ble.disconnect();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ble,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ble.deviceName.isEmpty ? 'Maktab qo‘ng‘irog‘i' : ble.deviceName),
            if (ble.fw.isNotEmpty)
              Text('Dastur: ${ble.fw}', style: Theme.of(context).textTheme.bodySmall),
          ]),
          actions: [
            PopupMenuButton<String>(
              onSelected: _menu,
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'refresh', child: Text('Yangilash')),
                PopupMenuItem(value: 'reboot', child: Text('Qurilmani qayta yoqish')),
                PopupMenuItem(value: 'disconnect', child: Text('Uzish')),
              ],
            ),
          ],
        ),
        body: IndexedStack(
          index: _tab,
          children: const [StatusTab(), ScheduleTab(), SettingsTab(), InternetTab()],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Holat'),
            NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Jadval'),
            NavigationDestination(icon: Icon(Icons.tune_outlined), selectedIcon: Icon(Icons.tune), label: 'Sozlamalar'),
            NavigationDestination(icon: Icon(Icons.wifi_outlined), selectedIcon: Icon(Icons.wifi), label: 'Internet'),
          ],
        ),
      ),
    );
  }
}
