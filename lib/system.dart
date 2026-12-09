// Telefon tizimi bilan bog'lanish: Android versiyasi, joylashuv holati, sozlamalarni ochish
// (MainActivity.kt dagi "maktab/system" kanali orqali)

import 'package:flutter/services.dart';

class Sys {
  static const _ch = MethodChannel('maktab/system');

  /// Android API darajasi (noma'lum bo'lsa 0)
  static Future<int> sdk() async {
    try {
      return await _ch.invokeMethod<int>('sdk') ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// Joylashuv (GPS) yoniqmi. Android 12+ da doim true (qidiruv uchun shart emas).
  /// Tizim kanali ishlamasa null (noma'lum)
  static Future<bool?> locationOn() async {
    try {
      return await _ch.invokeMethod<bool>('locationOn');
    } catch (_) {
      return null;
    }
  }

  static Future<void> openLocation() async {
    try {
      await _ch.invokeMethod('openLocation');
    } catch (_) {}
  }

  static Future<void> openApp() async {
    try {
      await _ch.invokeMethod('openApp');
    } catch (_) {}
  }
}
