import 'settings.dart';

/// ترجمة بسيطة عربي/إنجليزي. المحتوى الديني نفسه بيفضل بالعربي.
String t(String key) => (settings.isAr ? null : _en[key]) ?? _ar[key] ?? key;

/// أرقام عربية في الواجهة العربية
String n(Object v) {
  final s = v.toString();
  if (!settings.isAr) return s;
  const d = '٠١٢٣٤٥٦٧٨٩';
  return s.replaceAllMapped(RegExp(r'[0-9]'), (m) => d[int.parse(m[0]!)]);
}

const prayerNamesAr = {
  'fajr': 'الفجر', 'sunrise': 'الشروق', 'dhuhr': 'الظهر', 'asr': 'العصر',
  'maghrib': 'المغرب', 'isha': 'العشاء', 'jumuah': 'الجمعة',
};
const _prayerEn = {
  'fajr': 'Fajr', 'sunrise': 'Sunrise', 'dhuhr': 'Dhuhr', 'asr': 'Asr',
  'maghrib': 'Maghrib', 'isha': 'Isha', 'jumuah': "Jumu'ah",
};
String prayerName(String k) => settings.isAr ? prayerNamesAr[k]! : _prayerEn[k]!;

const _ar = {
  'app': 'سكينة',
  'tab.prayer': 'الصلاة', 'tab.quran': 'القرآن', 'tab.azkar': 'الأذكار', 'tab.more': 'المزيد', 'tab.settings': 'الإعدادات',
  'next': 'الصلاة القادمة', 'remaining': 'متبقي',
  'method': 'طريقة الحساب', 'madhab': 'حساب العصر', 'shafi': 'الجمهور (شافعي، مالكي، حنبلي)', 'hanafi': 'الحنفي',
  'location': 'الموقع', 'locate': 'تحديد موقعي', 'city': 'اختر مدينة', 'manual': 'إدخال يدوي',
  'adhan': 'الأذان', 'adhanSound': 'صوت الأذان', 'fajrSound': 'صوت أذان الفجر', 'preview': 'تجربة', 'stop': 'إيقاف',
  'customFile': 'ملف صوتي من جهازك…', 'noSound': 'إشعار بدون صوت',
  'respectSilent': 'احترام وضع الصامت', 'respectSilentSub': 'لو الموبايل صامت يظهر إشعار من غير صوت',
  'preReminder': 'تنبيه قبل الصلاة', 'minutes': 'دقيقة', 'off': 'إيقاف',
  'iqama': 'تنبيه الإقامة', 'silent': 'الصامت وقت الصلاة', 'silentSub': 'الموبايل يتحول للصامت تلقائيًا ويرجع بعدها',
  'adjust': 'تعديل المواقيت يدويًا', 'adjustSub': 'لمطابقة مسجد منطقتك بالدقيقة',
  'reminders': 'التذكيرات', 'morningAzkar': 'أذكار الصباح', 'eveningAzkar': 'أذكار المساء',
  'kahf': 'سورة الكهف يوم الجمعة', 'qiyam': 'قيام الليل (الثلث الأخير)', 'whiteDays': 'صيام الأيام البيض',
  'events': 'المناسبات الإسلامية', 'khatmaReminder': 'تذكير ورد الختمة',
  'appearance': 'المظهر', 'theme': 'الثيم', 'mode': 'الوضع', 'system': 'تلقائي', 'light': 'فاتح', 'dark': 'داكن',
  'ramadanTheme': 'ثيم رمضان تلقائيًا', 'highContrast': 'تباين عالي', 'accent': 'لون التمييز',
  'uiFont': 'خط الواجهة', 'quranFont': 'خط المصحف', 'quranSize': 'حجم خط المصحف', 'textScale': 'حجم خط الواجهة',
  'language': 'اللغة', 'backup': 'النسخة الاحتياطية', 'export': 'تصدير', 'import': 'استيراد',
  'reliability': 'ضمان وصول الأذان', 'exactAlarm': 'المنبهات الدقيقة', 'battery': 'تحسين البطارية',
  'dnd': 'صلاحية وضع عدم الإزعاج', 'granted': 'مفعّل ✓', 'needed': 'يحتاج إلى تفعيل',
  'about': 'عن التطبيق', 'aboutText': 'سكينة — بدون إعلانات، بدون تتبّع، بدون تسجيل. كل بياناتك على جهازك فقط.',
  'surahs': 'السور', 'juz': 'الأجزاء', 'bookmarks': 'العلامات', 'search': 'بحث', 'searchQuran': 'ابحث في القرآن…',
  'continue': 'أكمل القراءة', 'ayah': 'آية', 'page': 'صفحة', 'meccan': 'مكية', 'medinan': 'مدنية',
  'tafsir': 'التفسير', 'play': 'استماع', 'bookmark': 'علامة', 'copy': 'نسخ', 'share': 'مشاركة', 'memorize': 'تحفيظ',
  'reciter': 'القارئ', 'repeat': 'تكرار كل آية', 'download': 'تحميل للاستماع بدون نت', 'downloaded': 'محمّلة',
  'hideWords': 'إخفاء الآيات (للتسميع)', 'readerMode': 'طريقة العرض', 'pages': 'صفحات', 'scroll': 'تمرير',
  'khatma': 'الختمة', 'tasbih': 'السبحة', 'qibla': 'القبلة', 'calendar': 'التقويم الهجري', 'imsakiya': 'إمساكية رمضان',
  'prayerLog': 'سجل الصلوات', 'names': 'أسماء الله الحسنى', 'nawawi': 'الأربعون النووية', 'duas': 'أدعية من القرآن',
  'hisn': 'حصن المسلم', 'customAzkar': 'أذكاري', 'add': 'إضافة', 'reset': 'إعادة البدء', 'save': 'حفظ', 'cancel': 'إلغاء',
  'done': 'تم', 'today': 'اليوم', 'qada': 'صلوات القضاء',
};

const _en = {
  'app': 'Sakina',
  'tab.prayer': 'Prayer', 'tab.quran': 'Quran', 'tab.azkar': 'Adhkar', 'tab.more': 'More', 'tab.settings': 'Settings',
  'next': 'Next prayer', 'remaining': 'Remaining',
  'method': 'Calculation method', 'madhab': 'Asr method', 'shafi': 'Standard (Shafi, Maliki, Hanbali)', 'hanafi': 'Hanafi',
  'location': 'Location', 'locate': 'Use my location', 'city': 'Choose a city', 'manual': 'Enter manually',
  'adhan': 'Adhan', 'adhanSound': 'Adhan sound', 'fajrSound': 'Fajr adhan sound', 'preview': 'Preview', 'stop': 'Stop',
  'customFile': 'Audio file from device…', 'noSound': 'Silent notification',
  'respectSilent': 'Respect silent mode', 'respectSilentSub': 'If the phone is silent, show a notification only',
  'preReminder': 'Reminder before prayer', 'minutes': 'min', 'off': 'Off',
  'iqama': 'Iqama alert', 'silent': 'Silence phone during prayer', 'silentSub': 'Switches to silent automatically, then restores',
  'adjust': 'Manual time adjustments', 'adjustSub': 'Match your local mosque to the minute',
  'reminders': 'Reminders', 'morningAzkar': 'Morning adhkar', 'eveningAzkar': 'Evening adhkar',
  'kahf': 'Surat Al-Kahf on Friday', 'qiyam': 'Night prayer (last third)', 'whiteDays': 'White days fasting',
  'events': 'Islamic occasions', 'khatmaReminder': 'Khatma daily reminder',
  'appearance': 'Appearance', 'theme': 'Theme', 'mode': 'Mode', 'system': 'System', 'light': 'Light', 'dark': 'Dark',
  'ramadanTheme': 'Ramadan theme automatically', 'highContrast': 'High contrast', 'accent': 'Accent color',
  'uiFont': 'Interface font', 'quranFont': 'Mushaf font', 'quranSize': 'Mushaf font size', 'textScale': 'Interface text size',
  'language': 'Language', 'backup': 'Backup', 'export': 'Export', 'import': 'Import',
  'reliability': 'Adhan reliability', 'exactAlarm': 'Exact alarms', 'battery': 'Battery optimization',
  'dnd': 'Do Not Disturb access', 'granted': 'Enabled ✓', 'needed': 'Needs enabling',
  'about': 'About', 'aboutText': 'Sakina — no ads, no tracking, no sign-up. All your data stays on your device.',
  'surahs': 'Surahs', 'juz': 'Juz', 'bookmarks': 'Bookmarks', 'search': 'Search', 'searchQuran': 'Search the Quran…',
  'continue': 'Continue reading', 'ayah': 'Ayah', 'page': 'Page', 'meccan': 'Meccan', 'medinan': 'Medinan',
  'tafsir': 'Tafsir', 'play': 'Listen', 'bookmark': 'Bookmark', 'copy': 'Copy', 'share': 'Share', 'memorize': 'Memorize',
  'reciter': 'Reciter', 'repeat': 'Repeat each ayah', 'download': 'Download for offline listening', 'downloaded': 'Downloaded',
  'hideWords': 'Hide verses (self-test)', 'readerMode': 'Reading mode', 'pages': 'Pages', 'scroll': 'Scroll',
  'khatma': 'Khatma', 'tasbih': 'Tasbih', 'qibla': 'Qibla', 'calendar': 'Hijri calendar', 'imsakiya': 'Ramadan timetable',
  'prayerLog': 'Prayer log', 'names': 'Names of Allah', 'nawawi': 'Forty Hadith', 'duas': 'Quranic duas',
  'hisn': 'Hisn al-Muslim', 'customAzkar': 'My adhkar', 'add': 'Add', 'reset': 'Restart', 'save': 'Save', 'cancel': 'Cancel',
  'done': 'Done', 'today': 'Today', 'qada': 'Missed prayers',
};
