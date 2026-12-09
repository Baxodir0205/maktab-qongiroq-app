// Asosiy oyna: pastki menyu (Uy · Jadval · Sozlamalar)

import 'dart:async';

import 'package:flutter/material.dart';

import 'ble.dart';
import 'home_tab.dart';
import 'scan_page.dart';
import 'schedule_tab.dart';
import 'settings_tab.dart';
import 'theme.dart';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [HomeTab(), ScheduleTab(), SettingsTab()],
      ),
      bottomNavigationBar: BottomTabs(index: _tab, onTap: (i) => setState(() => _tab = i)),
    );
  }
}

class BottomTabs extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const BottomTabs({super.key, required this.index, required this.onTap});

  static const _items = [
    (Icons.home_outlined, 'Uy'),
    (Icons.schedule, 'Jadval'),
    (Icons.tune, 'Sozlamalar'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    return Container(
      decoration: BoxDecoration(color: c.surface, border: Border(top: BorderSide(color: c.line))),
      padding: EdgeInsets.fromLTRB(8, 6, 8, 8 + MediaQuery.paddingOf(context).bottom),
      child: Row(children: [
        for (int i = 0; i < _items.length; i++)
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => onTap(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(_items[i].$1, size: 25, color: i == index ? c.hot : c.muted),
                  const SizedBox(height: 3),
                  Text(
                    _items[i].$2,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: i == index ? c.ink : c.muted,
                    ),
                  ),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}
