import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// تخزين محلي بسيط فوق SharedPreferences — كل بيانات المستخدم على جهازه فقط.
class Store {
  static late SharedPreferences _p;
  static Future<void> init() async => _p = await SharedPreferences.getInstance();

  static T get<T>(String key, T fallback) {
    final raw = _p.getString(key);
    if (raw == null) return fallback;
    try {
      return jsonDecode(raw) as T;
    } catch (_) {
      return fallback;
    }
  }

  static Future<void> set(String key, Object? value) => _p.setString(key, jsonEncode(value));
  static Future<void> remove(String key) => _p.remove(key);

  /// المفاتيح اللي بتدخل في النسخة الاحتياطية
  static const backupKeys = [
    'settings', 'bookmarks', 'lastRead', 'khatma', 'prayerLog', 'qada',
    'customAzkar', 'tasbih', 'azkarProgress',
  ];

  static Map<String, Object?> exportAll() =>
      {for (final k in backupKeys) if (_p.getString(k) != null) k: jsonDecode(_p.getString(k)!)};

  static Future<void> importAll(Map<String, dynamic> data) async {
    for (final k in backupKeys) {
      if (data.containsKey(k)) await set(k, data[k]);
    }
  }
}
