import 'package:flutter_timezone/flutter_timezone.dart';

import '../settings/cities.dart';
import 'settings.dart';

/// أول تشغيل: نختار طريقة الحساب وأقرب مدينة من المنطقة الزمنية للموبايل
/// (من غير إنترنت ومن غير صلاحية الموقع). المستخدم يقدر يغيّرهم بعدين.
const _tz = <String, (String city, String method)>{
  'Africa/Cairo': ('Cairo', 'egypt'),
  'Asia/Riyadh': ('Riyadh', 'makkah'),
  'Asia/Dubai': ('Dubai', 'dubai'),
  'Asia/Kuwait': ('Kuwait City', 'kuwait'),
  'Asia/Qatar': ('Doha', 'qatar'),
  'Asia/Bahrain': ('Manama', 'mwl'),
  'Asia/Muscat': ('Muscat', 'mwl'),
  'Asia/Amman': ('Amman', 'mwl'),
  'Asia/Jerusalem': ('Jerusalem', 'mwl'),
  'Asia/Gaza': ('Gaza', 'egypt'),
  'Asia/Hebron': ('Jerusalem', 'mwl'),
  'Asia/Beirut': ('Beirut', 'mwl'),
  'Asia/Damascus': ('Damascus', 'egypt'),
  'Asia/Baghdad': ('Baghdad', 'mwl'),
  'Europe/Istanbul': ('Istanbul', 'turkey'),
  'Asia/Karachi': ('Karachi', 'karachi'),
  'Asia/Jakarta': ('Jakarta', 'mwl'),
  'Asia/Kuala_Lumpur': ('Kuala Lumpur', 'mwl'),
  'Africa/Khartoum': ('Khartoum', 'egypt'),
  'Africa/Tripoli': ('Tripoli', 'mwl'),
  'Africa/Tunis': ('Tunis', 'mwl'),
  'Africa/Algiers': ('Algiers', 'mwl'),
  'Africa/Casablanca': ('Casablanca', 'mwl'),
  'Europe/London': ('London', 'mwl'),
  'Europe/Paris': ('Paris', 'mwl'),
  'Europe/Berlin': ('Berlin', 'mwl'),
  'America/New_York': ('New York', 'isna'),
  'America/Toronto': ('Toronto', 'isna'),
};

Future<void> autoSetupFromTimezone() async {
  if (settings['autoSetupDone'] == true) return;
  try {
    final id = (await FlutterTimezone.getLocalTimezone()).identifier;
    final hit = _tz[id];
    String method = hit?.$2 ?? (id.startsWith('America/') ? 'isna' : (id.startsWith('Europe/') ? 'mwl' : settings['method'] as String));
    final updates = <String, Object?>{'method': method};
    if (hit != null) {
      for (final c in cities) {
        if (c.$2 == hit.$1) {
          updates.addAll({'place': settings.isAr ? c.$1 : c.$2, 'lat': c.$3, 'lng': c.$4});
          break;
        }
      }
    }
    // لغة التطبيق تبدأ بلغة الموبايل
    updates['lang'] = WidgetsLocale.isArabic ? 'ar' : 'en';
    settings.setAll(updates);
  } catch (_) {}
  settings.set('autoSetupDone', true);
}

/// لغة الموبايل
class WidgetsLocale {
  static bool isArabic = true;
}
