// Ilova uslubi (Home v2.3 ilovasi bilan bir xil ranglar va shriftlar)

import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

const String kDisplay = 'Unbounded'; // sarlavhalar, raqamlar
const String kText = 'Onest'; // oddiy matn

class C {
  final Color paper; // fon
  final Color surface; // kartalar
  final Color ink; // matn
  final Color muted;
  final Color line;
  final Color cold; // moviy-yashil (belgilar)
  final Color hot; // to'q sariq (asosiy tugma)
  final Color danger;
  final Color dangerBg;
  final Color track;
  final Color coldBg;
  final Color ok;
  final Color warn;

  const C._({
    required this.paper,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.line,
    required this.cold,
    required this.hot,
    required this.danger,
    required this.dangerBg,
    required this.track,
    required this.coldBg,
    required this.ok,
    required this.warn,
  });

  static const light = C._(
    paper: Color(0xFFEEF2F3),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF17252B),
    muted: Color(0xFF66767D),
    line: Color(0xFFD5DEE1),
    cold: Color(0xFF2A9DB0),
    hot: Color(0xFFE8590C),
    danger: Color(0xFFC62828),
    dangerBg: Color(0xFFFBE9E7),
    track: Color(0xFFE1E8EA),
    coldBg: Color(0xFFDDF0F3),
    ok: Color(0xFF2FA36B),
    warn: Color(0xFFD99A00),
  );

  static const dark = C._(
    paper: Color(0xFF0E1A1F),
    surface: Color(0xFF15252C),
    ink: Color(0xFFE6EEF0),
    muted: Color(0xFF8FA3AA),
    line: Color(0xFF24373F),
    cold: Color(0xFF2A9DB0),
    hot: Color(0xFFE8590C),
    danger: Color(0xFFFF6B5E),
    dangerBg: Color(0xFF3A1E1C),
    track: Color(0xFF0A1418),
    coldBg: Color(0xFF163A42),
    ok: Color(0xFF2FA36B),
    warn: Color(0xFFD99A00),
  );

  static C of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

TextStyle disp(double size, {FontWeight weight = FontWeight.w500, Color? color}) => TextStyle(
      fontFamily: kDisplay,
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: -0.3,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

ThemeData buildTheme(Brightness b) {
  final c = b == Brightness.dark ? C.dark : C.light;
  final scheme = ColorScheme.fromSeed(seedColor: c.cold, brightness: b).copyWith(
    primary: c.cold,
    onPrimary: Colors.white,
    secondary: c.hot,
    surface: c.surface,
    onSurface: c.ink,
    error: c.danger,
    outline: c.line,
    outlineVariant: c.line,
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    fontFamily: kText,
    scaffoldBackgroundColor: c.paper,
    canvasColor: c.surface,
    dividerColor: c.line,
  );
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: c.line),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: c.ink, displayColor: c.ink, fontFamily: kText),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.paper,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      hintStyle: TextStyle(color: c.muted),
      labelStyle: TextStyle(color: c.muted),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(borderSide: BorderSide(color: c.cold, width: 1.5)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : c.muted),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.cold : c.track),
      trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.cold : c.line),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: c.cold,
      inactiveTrackColor: c.track,
      thumbColor: c.cold,
      overlayColor: c.cold.withAlpha(30),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.cold),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.ink,
      contentTextStyle: TextStyle(color: c.paper, fontFamily: kText, fontSize: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: c.line,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.ink,
        textStyle: const TextStyle(fontFamily: kText, fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
  );
}
