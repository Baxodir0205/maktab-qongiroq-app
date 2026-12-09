// Qidirish uchun telefonda nima yoqilishi kerakligini belgilar bilan ko'rsatadigan karta

import 'package:flutter/material.dart';

import 'theme.dart';

class NeedOnCard extends StatelessWidget {
  final bool btOn;
  final bool locOn;
  final bool showLoc; // Android 11 va eskilarida joylashuv ham kerak
  final VoidCallback? onBt;
  final VoidCallback? onLoc;
  const NeedOnCard({
    super.key,
    required this.btOn,
    required this.locOn,
    required this.showLoc,
    this.onBt,
    this.onLoc,
  });

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    final needBt = !btOn;
    final needLoc = showLoc && !locOn;

    String title;
    if (needBt && needLoc) {
      title = 'Bluetooth va joylashuvni yoqing';
    } else if (needLoc) {
      title = 'Joylashuvni yoqing';
    } else {
      title = 'Bluetooth’ni yoqing';
    }
    final sub = showLoc
        ? 'Qurilmani topish uchun telefonda ikkalasi ham yoniq bo‘lishi kerak'
        : 'Qurilmani topish uchun telefonda Bluetooth yoniq bo‘lishi kerak';

    final tiles = <Widget>[
      Expanded(child: _NeedTile(icon: Icons.bluetooth, name: 'Bluetooth', on: btOn, onTap: onBt)),
      if (showLoc) ...[
        const SizedBox(width: 12),
        Expanded(child: _NeedTile(icon: Icons.location_on, name: 'Joylashuv', on: locOn, onTap: onLoc)),
      ],
    ];

    final chips = <Widget>[
      if (needBt) const _Chip(Icons.bluetooth, 'Bluetooth'),
      if (needLoc) const _Chip(Icons.location_on, 'Joylashuv'),
    ];
    final tipStyle = TextStyle(color: c.muted, fontSize: 14, height: 1.5);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(22)),
      child: Column(children: [
        Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(sub, textAlign: TextAlign.center, style: TextStyle(color: c.muted, fontSize: 14)),
        const SizedBox(height: 18),
        IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: tiles)),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(color: c.paper, borderRadius: BorderRadius.circular(14)),
          child: Text.rich(
            TextSpan(style: tipStyle, children: [
              const TextSpan(text: 'Tezroq: ekranni tepadan pastga suring va '),
              for (int i = 0; i < chips.length; i++) ...[
                if (i > 0) const TextSpan(text: ' va '),
                WidgetSpan(alignment: PlaceholderAlignment.middle, child: chips[i]),
              ],
              TextSpan(text: chips.length > 1 ? ' belgilarini bosing.' : ' belgisini bosing.'),
              if (needLoc)
                const TextSpan(text: '\nIlova joylashuvingizni ishlatmaydi, bu Android talabi.'),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _NeedTile extends StatelessWidget {
  final IconData icon;
  final String name;
  final bool on;
  final VoidCallback? onTap;
  const _NeedTile({required this.icon, required this.name, required this.on, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    final col = on ? c.ok : c.danger;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 16, 10, 12),
      decoration: BoxDecoration(
        color: on ? c.ok.withAlpha(26) : c.dangerBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(children: [
        SizedBox(
          width: 64,
          height: 60,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(
              left: 4,
              top: 0,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle),
                child: Icon(icon, color: col, size: 30),
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: col,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.surface, width: 2.5),
                ),
                child: Icon(on ? Icons.check : Icons.close, color: Colors.white, size: 14),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 8),
        Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        Text(on ? 'Yoniq' : 'O‘chiq',
            style: TextStyle(fontSize: 13, color: col, fontWeight: FontWeight.w500)),
        const Spacer(),
        const SizedBox(height: 10),
        SizedBox(
          height: 38,
          width: double.infinity,
          child: on
              ? Center(child: Icon(Icons.check_circle, color: c.ok, size: 22))
              : Material(
                  color: c.ink,
                  borderRadius: BorderRadius.circular(19),
                  child: InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(19),
                    child: Center(
                      child: Text('Yoqish',
                          style: TextStyle(color: c.paper, fontWeight: FontWeight.w600, fontSize: 15)),
                    ),
                  ),
                ),
        ),
      ]),
    );
  }
}

/// Matn ichidagi kichik belgi (tezkor panel tugmasiga o'xshash)
class _Chip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Chip(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 2, 8, 2),
      decoration: BoxDecoration(color: c.coldBg, borderRadius: BorderRadius.circular(10)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 15, color: c.cold),
        const SizedBox(width: 3),
        Text(text, style: TextStyle(fontSize: 13, color: c.cold, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}
