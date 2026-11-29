import 'dart:math' as math;

import '../core/settings.dart';

/// حساب مواقيت الصلاة على الجهاز (خوارزمية PrayTimes) — بدون إنترنت.
class Method {
  final String ar, en;
  final double fajr;
  final double? isha;
  final int? ishaMin;
  const Method(this.ar, this.en, this.fajr, {this.isha, this.ishaMin});
}

const methods = {
  'egypt': Method('الهيئة المصرية العامة للمساحة', 'Egyptian General Authority', 19.5, isha: 17.5),
  'makkah': Method('أم القرى (مكة المكرمة)', 'Umm al-Qura (Makkah)', 18.5, ishaMin: 90),
  'mwl': Method('رابطة العالم الإسلامي', 'Muslim World League', 18, isha: 17),
  'karachi': Method('جامعة العلوم الإسلامية بكراتشي', 'Karachi University', 18, isha: 18),
  'dubai': Method('دبي', 'Dubai', 18.2, isha: 18.2),
  'kuwait': Method('الكويت', 'Kuwait', 18, isha: 17.5),
  'qatar': Method('قطر', 'Qatar', 18, ishaMin: 90),
  'turkey': Method('تركيا (ديانت)', 'Turkey (Diyanet)', 18, isha: 17),
  'isna': Method('أمريكا الشمالية (ISNA)', 'North America (ISNA)', 15, isha: 15),
};

double _dtr(double d) => d * math.pi / 180;
double _rtd(double r) => r * 180 / math.pi;
double _sin(double d) => math.sin(_dtr(d));
double _cos(double d) => math.cos(_dtr(d));
double _tan(double d) => math.tan(_dtr(d));
double _fix(double a, double b) {
  a = a - b * (a / b).floorToDouble();
  return a < 0 ? a + b : a;
}

double _julian(int y, int m, int d) {
  if (m <= 2) {
    y -= 1;
    m += 12;
  }
  final a = (y / 100).floor(), b = 2 - a + (a / 4).floor();
  return (365.25 * (y + 4716)).floor() + (30.6001 * (m + 1)).floor() + d + b - 1524.5;
}

({double decl, double eqt}) _sun(double jd) {
  final dd = jd - 2451545.0;
  final g = _fix(357.529 + 0.98560028 * dd, 360);
  final q = _fix(280.459 + 0.98564736 * dd, 360);
  final l = _fix(q + 1.915 * _sin(g) + 0.020 * _sin(2 * g), 360);
  final e = 23.439 - 0.00000036 * dd;
  final ra = _fix(_rtd(math.atan2(_cos(e) * _sin(l), _cos(l))) / 15, 24);
  return (decl: _rtd(math.asin(_sin(e) * _sin(l))), eqt: q / 15 - ra);
}

class DayTimes {
  final DateTime date;
  final Map<String, DateTime> t; // fajr, sunrise, dhuhr, asr, maghrib, isha
  DayTimes(this.date, this.t);
  DateTime operator [](String k) => t[k]!;
}

DayTimes computeTimes(DateTime date, {double? lat, double? lng, String? method, String? madhab, Map? adjust}) {
  lat ??= settings.lat;
  lng ??= settings.lng;
  final m = methods[method ?? settings['method']] ?? methods['egypt']!;
  final hanafi = (madhab ?? settings['madhab']) == 'hanafi';
  adjust ??= settings['adjust'] as Map;

  final y = date.year, mo = date.month, d = date.day;
  final tz = DateTime(y, mo, d, 12).timeZoneOffset.inMinutes / 60.0;
  final jDate = _julian(y, mo, d) - lng / (15 * 24);

  double midDay(double t) => _fix(12 - _sun(jDate + t).eqt, 24);
  double angleTime(double angle, double t, bool ccw) {
    final decl = _sun(jDate + t).decl;
    final x = (-_sin(angle) - _sin(decl) * _sin(lat!)) / (_cos(decl) * _cos(lat));
    final tt = _rtd(math.acos(x.clamp(-1.0, 1.0))) / 15;
    return midDay(t) + (ccw ? -tt : tt);
  }

  double asrTime(int factor, double t) {
    final decl = _sun(jDate + t).decl;
    final angle = -_rtd(math.atan(1 / (factor + _tan((lat! - decl).abs()))));
    return angleTime(angle, t, false);
  }

  var t = {'fajr': 5.0, 'sunrise': 6.0, 'dhuhr': 12.0, 'asr': 13.0, 'maghrib': 18.0, 'isha': 18.0};
  for (var i = 0; i < 2; i++) {
    double p(String k) => t[k]! / 24;
    final nt = {
      'fajr': angleTime(m.fajr, p('fajr'), true),
      'sunrise': angleTime(0.833, p('sunrise'), true),
      'dhuhr': midDay(p('dhuhr')),
      'asr': asrTime(hanafi ? 2 : 1, p('asr')),
      'maghrib': angleTime(0.833, p('maghrib'), false),
    };
    nt['isha'] = m.ishaMin != null ? nt['maghrib']! + m.ishaMin! / 60 : angleTime(m.isha!, p('isha'), false);
    t = nt;
  }

  final base = DateTime(y, mo, d);
  return DayTimes(date, {
    for (final e in t.entries)
      e.key: base.add(Duration(
          minutes: ((e.value + tz - lng / 15) * 60).round() + ((adjust[e.key] ?? 0) as num).toInt())),
  });
}

/// الصلاة الجاية والحالية
class PrayerState {
  final DayTimes today, tomorrow;
  final String next;
  final DateTime nextAt;
  final String? current;
  PrayerState(this.today, this.tomorrow, this.next, this.nextAt, this.current);

  static PrayerState now([DateTime? at]) {
    final now = at ?? DateTime.now();
    final today = computeTimes(now);
    final tomorrow = computeTimes(now.add(const Duration(days: 1)));
    String? next;
    for (final k in prayerKeys) {
      if (today[k].isAfter(now)) {
        next = k;
        break;
      }
    }
    final nextAt = next != null ? today[next] : tomorrow['fajr'];
    String? current;
    for (final k in prayerKeys.reversed) {
      if (!today[k].isAfter(now)) {
        current = k;
        break;
      }
    }
    return PrayerState(today, tomorrow, next ?? 'fajr', nextAt, current);
  }
}

/// اتجاه القبلة بالدرجات من الشمال الحقيقي
double qiblaBearing(double lat, double lng) {
  const kLat = 21.4225, kLng = 39.8262;
  final dl = kLng - lng;
  return _fix(_rtd(math.atan2(_sin(dl), _cos(lat) * _tan(kLat) - _sin(lat) * _cos(dl))), 360);
}
