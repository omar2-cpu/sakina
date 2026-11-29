import 'package:hijri/hijri_calendar.dart';

import 'l10n.dart';
import 'settings.dart';

const hijriMonthsAr = [
  'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة',
  'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
];
const hijriMonthsEn = [
  'Muharram', 'Safar', 'Rabi I', 'Rabi II', 'Jumada I', 'Jumada II',
  'Rajab', "Sha'ban", 'Ramadan', 'Shawwal', "Dhu al-Qi'dah", 'Dhu al-Hijjah',
];

class HDate {
  final int y, m, d;
  const HDate(this.y, this.m, this.d);
  String get monthName => settings.isAr ? hijriMonthsAr[m - 1] : hijriMonthsEn[m - 1];
  String format() => settings.isAr ? '${n(d)} $monthName ${n(y)} هـ' : '$d $monthName $y AH';
}

/// التاريخ الهجري (تقويم أم القرى) مع تعديل المستخدم بالأيام لمطابقة رؤية بلده
HDate hijriOf(DateTime date) {
  final off = (settings['hijriOffset'] as num).toInt();
  final h = HijriCalendar.fromDate(DateTime(date.year, date.month, date.day).add(Duration(days: off)));
  return HDate(h.hYear, h.hMonth, h.hDay);
}

class IslamicEvent {
  final int m, d;
  final String ar, en;
  final bool fast;
  const IslamicEvent(this.m, this.d, this.ar, this.en, {this.fast = false});
}

const islamicEvents = [
  IslamicEvent(1, 1, 'رأس السنة الهجرية', 'Islamic New Year'),
  IslamicEvent(1, 9, 'تاسوعاء — يُستحب صيامه', "Tasu'a — recommended fast", fast: true),
  IslamicEvent(1, 10, 'عاشوراء — يُستحب صيامه', "Ashura — recommended fast", fast: true),
  IslamicEvent(9, 1, 'أول أيام رمضان', 'First day of Ramadan'),
  IslamicEvent(9, 21, 'بداية العشر الأواخر من رمضان', 'Last ten nights of Ramadan begin'),
  IslamicEvent(10, 1, 'عيد الفطر', 'Eid al-Fitr'),
  IslamicEvent(12, 1, 'بداية العشر من ذي الحجة', 'First ten days of Dhul-Hijjah begin'),
  IslamicEvent(12, 9, 'يوم عرفة — يُستحب صيامه لغير الحاج', 'Day of Arafah — recommended fast', fast: true),
  IslamicEvent(12, 10, 'عيد الأضحى', 'Eid al-Adha'),
  IslamicEvent(12, 11, 'أيام التشريق', 'Days of Tashreeq'),
];
