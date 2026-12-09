// Ilova bo'ylab ishlatiladigan vidjetlar (Home v2.3 uslubida)

import 'package:flutter/material.dart';

import 'ble.dart';
import 'theme.dart';

// ---------------------------------------------------------------
//  Xabar va oynalar
// ---------------------------------------------------------------
void snack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

Future<bool> confirm(BuildContext context, String title, String body,
    {String ok = 'Ha', bool danger = false}) async {
  final c = C.of(context);
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(title, style: disp(19)),
      content: Text(body, style: TextStyle(color: c.muted, fontSize: 15)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Bekor')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(ok, style: TextStyle(color: danger ? c.danger : c.hot)),
        ),
      ],
    ),
  );
  return r == true;
}

Future<String?> askPin(BuildContext context, {String name = '', String? error}) {
  final ctl = TextEditingController();
  final c = C.of(context);
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text('Qurilma paroli', style: disp(19)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (name.isNotEmpty) Text(name, style: TextStyle(color: c.muted)),
          const SizedBox(height: 12),
          TextField(
            controller: ctl,
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.visiblePassword,
            decoration: InputDecoration(hintText: 'Parol', errorText: error),
            onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
          ),
          const SizedBox(height: 8),
          Text('Standart parol: 123456788', style: TextStyle(color: c.muted, fontSize: 13)),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Bekor')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, ctl.text.trim()),
          child: Text('Kirish', style: TextStyle(color: c.hot)),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------
//  Sarlavha va holat nuqtasi
// ---------------------------------------------------------------
class StatusDot extends StatelessWidget {
  final String text;
  final Color color;
  final bool blink;
  const StatusDot(this.text, this.color, {super.key, this.blink = false});

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 8),
      Text(text, style: TextStyle(color: c.muted, fontSize: 14)),
    ]);
  }
}

/// Ulangan qurilma holati (yashil / qizil nuqta)
class LinkDot extends StatelessWidget {
  const LinkDot({super.key});

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    return ListenableBuilder(
      listenable: ble,
      builder: (context, _) =>
          ble.ready ? StatusDot('Bluetooth', c.ok) : StatusDot('Ulanmagan', c.danger),
    );
  }
}

class PageHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;
  const PageHeader(this.title, {super.key, this.onBack, this.trailing});

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Row(children: [
        if (onBack != null) ...[
          InkWell(
            onTap: onBack,
            customBorder: const CircleBorder(),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(Icons.chevron_left, size: 30, color: c.ink),
            ),
          ),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(title, maxLines: 1, style: disp(24, color: c.ink)),
          ),
        ),
        const SizedBox(width: 10),
        trailing ?? const LinkDot(),
      ]),
    );
  }
}

// ---------------------------------------------------------------
//  Kartalar va ro'yxatlar
// ---------------------------------------------------------------
class Group extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsets padding;
  final bool divided;
  const Group({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    this.divided = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    final items = <Widget>[];
    for (int i = 0; i < children.length; i++) {
      if (divided && i > 0) items.add(Divider(height: 1, thickness: 1, color: c.line));
      items.add(children[i]);
    }
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: items),
    );
  }
}

class GroupTitle extends StatelessWidget {
  final String text;
  const GroupTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
        child: Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: C.of(context).muted)),
      );
}

class IconTile extends StatelessWidget {
  final IconData icon;
  final double size;
  final bool round;
  const IconTile(this.icon, {super.key, this.size = 38, this.round = false});

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.coldBg,
        borderRadius: round ? null : BorderRadius.circular(12),
        shape: round ? BoxShape.circle : BoxShape.rectangle,
      ),
      child: Icon(icon, color: c.cold, size: size * 0.55),
    );
  }
}

/// Belgi + sarlavha + izoh + strelka (Sozlamalar ro'yxati qatori)
class ListRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? dot;
  final VoidCallback? onTap;
  final Widget? trailing;
  const ListRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.dot,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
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
              Text(title, style: TextStyle(fontSize: 17, color: c.ink)),
              if (subtitle != null && subtitle!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(children: [
                    if (dot != null) ...[
                      Container(width: 7, height: 7, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
                      const SizedBox(width: 7),
                    ],
                    Expanded(
                      child: Text(subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 14, color: c.muted)),
                    ),
                  ]),
                ),
            ]),
          ),
          trailing ?? (onTap != null ? Icon(Icons.chevron_right, color: c.muted) : const SizedBox()),
        ]),
      ),
    );
  }
}

/// Chapda nom va izoh, o'ngda qiymat yoki boshqaruv
class ItemRow extends StatelessWidget {
  final String label;
  final String? hint;
  final Widget? trailing;
  final String? value;
  final Color? valueColor;
  const ItemRow(this.label, {super.key, this.hint, this.trailing, this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
            if (hint != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(hint!, style: TextStyle(fontSize: 13, color: c.muted)),
              ),
          ]),
        ),
        const SizedBox(width: 10),
        if (trailing != null) trailing!,
        if (value != null)
          Flexible(
            child: Text(value!,
                textAlign: TextAlign.right, style: TextStyle(color: valueColor ?? c.muted, fontSize: 15)),
          ),
      ]),
    );
  }
}

/// Belgili bo'sh holat kartasi
class EmptyCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final Widget? action;
  final bool loading;
  const EmptyCard({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    this.action,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(22)),
      child: Column(children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(color: c.coldBg, shape: BoxShape.circle),
          child: loading
              ? Padding(padding: const EdgeInsets.all(16), child: CircularProgressIndicator(strokeWidth: 2.4, color: c.cold))
              : Icon(icon, color: c.cold, size: 28),
        ),
        const SizedBox(height: 12),
        Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(text, textAlign: TextAlign.center, style: TextStyle(color: c.muted, fontSize: 14)),
        if (action != null) ...[const SizedBox(height: 16), action!],
      ]),
    );
  }
}

class AlarmBox extends StatelessWidget {
  final String text;
  const AlarmBox(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(color: c.dangerBg, borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        Icon(Icons.warning_amber_rounded, color: c.danger, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: c.danger, fontWeight: FontWeight.w500, fontSize: 14)),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------
//  Tugmalar
// ---------------------------------------------------------------
/// To'q rangli asosiy tugma (balandligi 50)
class DarkButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool busy;
  const DarkButton(this.label, {super.key, this.icon, this.onTap, this.busy = false});

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    final enabled = onTap != null && !busy;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Material(
        color: c.ink,
        borderRadius: BorderRadius.circular(25),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(25),
          child: SizedBox(
            height: 50,
            child: Center(
              child: busy
                  ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: c.paper))
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      if (icon != null) ...[Icon(icon, color: c.paper, size: 20), const SizedBox(width: 8)],
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(label, style: TextStyle(color: c.paper, fontWeight: FontWeight.w600, fontSize: 16)),
                        ),
                      ),
                    ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Chegarali oq tugma
class OutlineBtn extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final double height;
  final Color? color;
  const OutlineBtn(this.label, {super.key, this.icon, this.onTap, this.height = 50, this.color});

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    final fg = color ?? c.ink;
    return Opacity(
      opacity: onTap != null ? 1 : 0.45,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(height / 2),
          side: BorderSide(color: c.line),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(height / 2)),
          child: SizedBox(
            height: height,
            child: Center(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 19, color: fg), const SizedBox(width: 7)],
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: fg)),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Uzuq chiziqli "qo'shish" tugmasi
class DashedAddButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const DashedAddButton(this.label, {super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    return Opacity(
      opacity: onTap != null ? 1 : 0.4,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(26),
        child: CustomPaint(
          painter: _DashedPainter(c.muted),
          child: SizedBox(
            height: 52,
            child: Center(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16))),
          ),
        ),
      ),
    );
  }
}

class _DashedPainter extends CustomPainter {
  final Color color;
  _DashedPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0.75, 0.75, size.width - 1.5, size.height - 1.5);
    final path = Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(size.height / 2)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final m in path.computeMetrics()) {
      double d = 0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 6), paint);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedPainter old) => old.color != color;
}

/// Ikki (yoki undan ko'p) variantli tanlagich
class Seg<T> extends StatelessWidget {
  final List<(T, String, IconData?)> options;
  final T value;
  final ValueChanged<T> onChanged;
  const Seg({super.key, required this.options, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.track, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        for (final o in options)
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(o.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                height: 40,
                decoration: BoxDecoration(
                  color: o.$1 == value ? c.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: o.$1 == value
                      ? [BoxShadow(color: Colors.black.withAlpha(30), blurRadius: 3, offset: const Offset(0, 1))]
                      : null,
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (o.$3 != null) ...[
                    Icon(o.$3, size: 18, color: o.$1 == value ? c.cold : c.muted),
                    const SizedBox(width: 7),
                  ],
                  Flexible(
                    child: Text(
                      o.$2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: o.$1 == value ? c.ink : c.muted,
                      ),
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

/// −  qiymat  +  (kichik qadam bilan sonni o'zgartirish)
class MiniStepper extends StatelessWidget {
  final int value;
  final int min;
  final int max;
  final int step;
  final String unit;
  final bool enabled;
  final ValueChanged<int> onChanged;
  const MiniStepper({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    this.step = 1,
    this.unit = '',
    this.enabled = true,
    required this.onChanged,
  });

  Widget _btn(BuildContext context, String t, int nv) {
    final c = C.of(context);
    final ok = enabled && nv >= min && nv <= max && nv != value;
    return InkWell(
      onTap: ok ? () => onChanged(nv) : null,
      customBorder: const CircleBorder(),
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c.line)),
        child: Text(t, style: TextStyle(fontSize: 20, height: 1, color: ok ? c.ink : c.line)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    int down = value - step, up = value + step;
    if (down < min && value > min) down = min;
    if (up > max && value < max) up = max;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _btn(context, '−', down),
        SizedBox(
          width: 74,
          child: Column(children: [
            Text('$value', textAlign: TextAlign.center, style: disp(16, color: c.ink)),
            if (unit.isNotEmpty) Text(unit, style: TextStyle(fontSize: 11, color: c.muted)),
          ]),
        ),
        _btn(context, '+', up),
      ]),
    );
  }
}

/// Ichki sahifa (orqaga tugmasi + pastda saqlash tugmasi)
class SubPage extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Widget? bottom;
  const SubPage({super.key, required this.title, required this.children, this.bottom});

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          children: [
            PageHeader(title, onBack: () => Navigator.of(context).maybePop()),
            ...children,
          ],
        ),
      ),
      bottomNavigationBar: bottom == null
          ? null
          : Container(
              decoration: BoxDecoration(color: c.paper, border: Border(top: BorderSide(color: c.line))),
              padding: EdgeInsets.fromLTRB(20, 10, 20, 10 + MediaQuery.paddingOf(context).bottom),
              child: bottom,
            ),
    );
  }
}

/// Jadval va qo'lda chalish uchun trek tanlagich
class TrackPicker extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  const TrackPicker({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final c = C.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: c.paper,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.line),
      ),
      child: DropdownButton<int>(
        isExpanded: true,
        value: value,
        underline: const SizedBox(),
        dropdownColor: c.surface,
        borderRadius: BorderRadius.circular(14),
        icon: Icon(Icons.expand_more, color: c.muted),
        items: [
          for (int n = 0; n <= 30; n++)
            DropdownMenuItem(
              value: n,
              child: Text(ble.trackLabel(n), overflow: TextOverflow.ellipsis, style: TextStyle(color: c.ink)),
            ),
        ],
        onChanged: (v) => onChanged(v ?? 0),
      ),
    );
  }
}
