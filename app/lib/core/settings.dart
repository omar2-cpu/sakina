import 'package:flutter/foundation.dart';

import 'store.dart';

const prayerKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

/// كل إعدادات التطبيق في مكان واحد، وأي تغيير بيتحفظ فورًا ويحدّث الواجهة.
class Settings extends ChangeNotifier {
  Map<String, dynamic> _d;
  Settings._(this._d);

  static final Map<String, dynamic> defaults = {
    'lang': 'ar',
    // المظهر
    'theme': 'green', // green, amoled, sepia, blue, sand, purple, dynamic
    'mode': 'system', // system, light, dark
    'ramadanTheme': true,
    'highContrast': false,
    'accent': null, // لون مخصص (int) أو null
    'uiFont': 'NotoKufi',
    'quranFont': 'KFGQPC',
    'quranSize': 28.0,
    'textScale': 1.0,
    // الموقع والحساب
    'lat': 30.0444, 'lng': 31.2357, 'place': 'القاهرة',
    'method': 'egypt', 'madhab': 'shafi',
    'adjust': {'fajr': 0, 'sunrise': 0, 'dhuhr': 0, 'asr': 0, 'maghrib': 0, 'isha': 0},
    'hijriOffset': 0,
    // الأذان
    'adhanOn': {'fajr': true, 'dhuhr': true, 'asr': true, 'maghrib': true, 'isha': true},
    'adhanSound': 'raw:adhan_fakhry',
    'fajrSound': 'raw:adhan_beautiful',
    'respectSilent': true,
    'preReminder': 10, // دقائق قبل الصلاة، 0 = إيقاف
    'iqama': {'fajr': 20, 'dhuhr': 15, 'asr': 15, 'maghrib': 10, 'isha': 15},
    'iqamaOn': false,
    'silentOn': false,
    'silentMinutes': 25,
    // التذكيرات (دقائق من منتصف الليل، أو -1 للإيقاف)
    'morningAzkar': 7 * 60, 'eveningAzkar': 17 * 60,
    'kahf': true, 'qiyam': false, 'whiteDays': true, 'events': true,
    'khatmaReminder': 20 * 60,
    // القرآن
    'reciter': 'Alafasy_128kbps',
    'repeat': 1,
    'readerMode': 'page', // page, scroll
    'tafsir': 'muyassar',
    'onboarded': false,
    'autoUpdate': true,
    'countdownNotif': true,
  };

  static Future<Settings> load() async {
    final saved = Store.get<Map<String, dynamic>>('settings', {});
    return Settings._({...defaults, ...saved});
  }

  T get<T>(String k) => (_d[k] ?? defaults[k]) as T;
  dynamic operator [](String k) => _d[k] ?? defaults[k];

  void set(String k, Object? v) {
    _d[k] = v;
    Store.set('settings', _d);
    notifyListeners();
  }

  void setAll(Map<String, Object?> m) {
    _d.addAll(m);
    Store.set('settings', _d);
    notifyListeners();
  }

  /// تعديل قيمة داخل Map (زي adhanOn['fajr'])
  void setIn(String k, String sub, Object? v) {
    final m = Map<String, dynamic>.from(this[k] as Map);
    m[sub] = v;
    set(k, m);
  }

  void reload() {
    _d = {...defaults, ...Store.get<Map<String, dynamic>>('settings', {})};
    notifyListeners();
  }

  bool get isAr => this['lang'] == 'ar';
  /// اسم المكان للعرض ('@me' = الموقع الحالي، بيتكتب باللغة المختارة)
  String get placeName {
    final p = (this['place'] as String?) ?? '';
    if (p == '@me' || p == 'موقعي الحالي' || p == 'My location') return isAr ? 'موقعي الحالي' : 'My location';
    return p;
  }
  double get lat => (this['lat'] as num).toDouble();
  double get lng => (this['lng'] as num).toDouble();
}

late Settings settings;
