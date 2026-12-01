import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/hijri.dart';
import '../core/l10n.dart';
import '../core/native.dart';
import '../core/settings.dart';
import '../core/store.dart';
import '../more/prayer_log.dart';
import 'calc.dart';

/// بيجدول كل حاجة لـ 7 أيام قدام: الأذان والصامت (native) + التذكيرات (إشعارات محلية) + الـ Widget.
/// بيتنادى عند فتح التطبيق وبعد أي تغيير في الإعدادات.
class Scheduler {
  static final _fln = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static const days = 7;

  static Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {}
    await _fln.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_mosque'),
        iOS: DarwinInitializationSettings(),
      ),
    );
    _ready = true;
  }

  static Future<void> requestPermissions() async {
    final a = _fln.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await a?.requestNotificationsPermission();
  }

  static String fmt(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final ap = d.hour < 12 ? (settings.isAr ? 'ص' : 'AM') : (settings.isAr ? 'م' : 'PM');
    return '${n('$h:${d.minute.toString().padLeft(2, '0')}')} $ap';
  }

  static String _name(String k, DateTime d) => k == 'dhuhr' && d.weekday == DateTime.friday ? prayerName('jumuah') : prayerName(k);

  static Future<void> rescheduleAll() async {
    await init();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dayTimes = [for (var i = 0; i < days + 1; i++) computeTimes(today.add(Duration(days: i)))];

    // ===== 1) الأذان والصامت (كود أندرويد) =====
    final alarms = <Map<String, Object?>>[];
    final adhanOn = settings['adhanOn'] as Map;
    final silentOn = settings['silentOn'] == true;
    final silentMin = (settings['silentMinutes'] as num).toInt();
    for (var di = 0; di < days; di++) {
      for (var k = 0; k < prayerKeys.length; k++) {
        final key = prayerKeys[k];
        final at = dayTimes[di][key];
        final base = 1000 + di * 20 + k * 3;
        if (adhanOn[key] == true) {
          alarms.add({
            'id': base, 'at': at.millisecondsSinceEpoch, 'kind': 'adhan',
            'title': settings.isAr ? 'حان الآن موعد صلاة ${_name(key, at)}' : "It's time for ${_name(key, at)}",
            'body': '${settings.placeName} — ${fmt(at)}',
            'sound': key == 'fajr' ? settings['fajrSound'] : settings['adhanSound'],
            'respectSilent': settings['respectSilent'] == true,
          });
        }
        if (silentOn) {
          final on = at.add(const Duration(minutes: 3));
          alarms.add({'id': base + 1, 'at': on.millisecondsSinceEpoch, 'kind': 'silent_on'});
          alarms.add({'id': base + 2, 'at': on.add(Duration(minutes: silentMin)).millisecondsSinceEpoch, 'kind': 'silent_off'});
        }
        // تحديث الـ Widget والإشعار الثابت مع دخول كل وقت (حتى لو الأذان مقفول)
        alarms.add({'id': 5000 + di * 10 + k, 'at': at.add(const Duration(seconds: 2)).millisecondsSinceEpoch, 'kind': 'refresh'});
      }
    }
    await Native.scheduleAlarms(alarms);

    // ===== 2) الـ Widget =====
    await Native.setCountdownNotif(settings['countdownNotif'] == true);
    final todayKey = DateFormat('yyyy-MM-dd').format(today);
    await Native.setWidgetData({
      'place': settings.placeName,
      'lang': settings['lang'],
      'hijri': hijriOf(today).format(),
      'today': todayKey,
      'done': [for (final k in prayerKeys) if (PrayerLog.isDone(today, k)) k],
      'items': [
        for (final dt in dayTimes)
          for (final key in prayerKeys)
            {
              'k': key,
              'n': _name(key, dt[key]),
              'l': fmt(dt[key]),
              't': dt[key].millisecondsSinceEpoch,
              'd': DateFormat('yyyy-MM-dd').format(dt.date),
            }
      ],
    });

    // ===== 3) التذكيرات =====
    await _fln.cancelAllPendingNotifications(); // المجدولة بس — مش الإشعار الثابت ولا إشعار الأذان
    var id = 1;
    Future<void> add(DateTime at, String title, String body, {String channel = 'reminders'}) async {
      if (at.isBefore(now)) return;
      await _fln.zonedSchedule(
        id: id++,
        scheduledDate: tz.TZDateTime.from(at, tz.local),
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(channel, channel == 'prayer' ? t('preReminder') : t('reminders'),
              importance: Importance.high, priority: Priority.high,
              sound: const RawResourceAndroidNotificationSound('chime'), icon: '@drawable/ic_stat_mosque'),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }

    final pre = (settings['preReminder'] as num).toInt();
    final iqamaOn = settings['iqamaOn'] == true;
    final iqama = settings['iqama'] as Map;
    final ar = settings.isAr;
    DateTime at(DateTime day, int minutes) => DateTime(day.year, day.month, day.day).add(Duration(minutes: minutes));

    for (var di = 0; di < days; di++) {
      final dt = dayTimes[di];
      for (final key in prayerKeys) {
        final name = _name(key, dt[key]);
        if (pre > 0) {
          await add(dt[key].subtract(Duration(minutes: pre)), ar ? 'باقي ${n(pre)} دقيقة على صلاة $name' : '$pre min until $name',
              ar ? 'استعدّ للصلاة' : 'Get ready for prayer', channel: 'prayer');
        }
        if (iqamaOn) {
          final m = ((iqama[key] ?? 15) as num).toInt();
          await add(dt[key].add(Duration(minutes: m)), ar ? 'إقامة صلاة $name' : 'Iqama for $name',
              ar ? 'حان وقت الإقامة' : 'Time for iqama', channel: 'prayer');
        }
      }
      final day = dt.date;
      final mAz = (settings['morningAzkar'] as num).toInt();
      final eAz = (settings['eveningAzkar'] as num).toInt();
      if (mAz >= 0) await add(at(day, mAz), t('morningAzkar'), ar ? 'أصبحنا وأصبح الملك لله' : 'Start your day with remembrance ☀️');
      if (eAz >= 0) await add(at(day, eAz), t('eveningAzkar'), ar ? 'أمسينا وأمسى الملك لله' : 'End your day with remembrance 🌙');

      if (settings['kahf'] == true && day.weekday == DateTime.friday) {
        await add(at(day, 9 * 60), t('kahf'),
            ar ? 'من قرأ سورة الكهف يوم الجمعة أضاء له من النور ما بين الجمعتين' : 'Read Surat Al-Kahf today');
        await add(dt['dhuhr'].subtract(const Duration(minutes: 45)), ar ? 'صلاة الجمعة' : "Jumu'ah prayer",
            ar ? 'أكثروا من الصلاة على النبي ﷺ يوم الجمعة' : 'Send abundant salawat upon the Prophet ﷺ today');
      }
      if (settings['qiyam'] == true) {
        // بداية الثلث الأخير = المغرب + ثلثي المسافة لحد فجر اليوم التالي
        final night = dayTimes[di + 1]['fajr'].difference(dt['maghrib']);
        await add(dt['maghrib'].add(night * 2 ~/ 3), t('qiyam'),
            ar ? 'ينزل ربنا تبارك وتعالى كل ليلة إلى السماء الدنيا حين يبقى ثلث الليل الآخر' : 'The last third of the night has begun');
      }
      final h = hijriOf(day.add(const Duration(days: 1))); // تذكير بالليلة اللي قبلها
      if (settings['whiteDays'] == true && h.d == 13) {
        await add(at(day, 20 * 60), t('whiteDays'), ar ? 'غدًا أول الأيام البيض (١٣، ١٤، ١٥)' : 'White days start tomorrow (13–15)');
      }
      if (settings['events'] == true) {
        for (final e in islamicEvents) {
          if (e.m == h.m && e.d == h.d) await add(at(day, 20 * 60), ar ? 'غدًا: ${e.ar}' : 'Tomorrow: ${e.en}', h.format());
        }
      }
      final kh = Store.get<Map<String, dynamic>?>('khatma', null);
      final khT = (settings['khatmaReminder'] as num).toInt();
      if (kh != null && khT >= 0) {
        await add(at(day, khT), t('khatma'), ar ? 'لا تنسَ وردك اليومي من القرآن' : "Don't forget today's Quran portion 📖");
      }
    }
  }
}
