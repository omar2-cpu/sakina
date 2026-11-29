import 'dart:convert';

import 'package:flutter/services.dart';

/// الجسر مع كود أندرويد (الأذان، الصامت، الـ Widget)
class Native {
  static const _c = MethodChannel('sakina/native');

  static Future<void> scheduleAlarms(List<Map<String, Object?>> alarms) =>
      _safe(() => _c.invokeMethod('scheduleAlarms', jsonEncode(alarms)));
  static Future<void> setWidgetData(Map<String, Object?> data) =>
      _safe(() => _c.invokeMethod('setWidgetData', jsonEncode(data)));
  static Future<bool> canExact() async => await _safe(() => _c.invokeMethod<bool>('canExact')) ?? true;
  static Future<void> openExactSettings() => _safe(() => _c.invokeMethod('openExactSettings'));
  static Future<bool> hasDnd() async => await _safe(() => _c.invokeMethod<bool>('hasDnd')) ?? false;
  static Future<void> openDndSettings() => _safe(() => _c.invokeMethod('openDndSettings'));
  static Future<bool> batteryOptimized() async => await _safe(() => _c.invokeMethod<bool>('batteryOptimized')) ?? false;
  static Future<void> openBatterySettings() => _safe(() => _c.invokeMethod('openBatterySettings'));
  static Future<void> previewAdhan(String sound) => _safe(() => _c.invokeMethod('previewAdhan', sound));
  static Future<void> stopAdhan() => _safe(() => _c.invokeMethod('stopAdhan'));

  static Future<String> abi() async => await _safe(() => _c.invokeMethod<String>('abi')) ?? 'arm64-v8a';
  static Future<bool> canInstall() async => await _safe(() => _c.invokeMethod<bool>('canInstall')) ?? false;
  static Future<void> openInstallPermission() => _safe(() => _c.invokeMethod('openInstallPermission'));
  static Future<bool> installApk(String path) async => await _safe(() => _c.invokeMethod<bool>('installApk', path)) ?? false;

  /// الموقع من خدمة أندرويد نفسها (بدون مكتبات جوجل)
  static Future<({double lat, double lng})?> getLocation() async {
    final m = await _safe(() => _c.invokeMapMethod<String, double>('getLocation'));
    return m == null ? null : (lat: m['lat']!, lng: m['lng']!);
  }

  static Future<T?> _safe<T>(Future<T?> Function() f) async {
    try {
      return await f();
    } on MissingPluginException {
      return null; // مثلًا على iOS لحد ما نضيف الكود بتاعه
    } on PlatformException {
      return null;
    }
  }
}
