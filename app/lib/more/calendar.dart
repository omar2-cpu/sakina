import 'package:material_ui/material_ui.dart';

import '../core/hijri.dart';
import '../core/l10n.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../prayer/calc.dart';
import '../prayer/scheduler.dart';

/// التقويم الهجري: شهر هجري كامل مع التاريخ الميلادي والمناسبات
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  int offset = 0; // عدد الشهور من الشهر الحالي

  /// أيام الشهر الهجري: نمشي يوم يوم من أول الشهر
  List<(DateTime, HDate)> _month() {
    final now = DateTime.now();
    var d = DateTime(now.year, now.month, now.day);
    var h = hijriOf(d);
    d = d.subtract(Duration(days: h.d - 1)); // أول الشهر الحالي
    // نتحرك بالشهور
    for (var i = 0; i < offset.abs(); i++) {
      if (offset > 0) {
        d = d.add(const Duration(days: 30));
        d = d.subtract(Duration(days: hijriOf(d).d - 1));
      } else {
        d = d.subtract(const Duration(days: 1));
        d = d.subtract(Duration(days: hijriOf(d).d - 1));
      }
    }
    h = hijriOf(d);
    final out = <(DateTime, HDate)>[];
    while (true) {
      final x = hijriOf(d);
      if (x.m != h.m) break;
      out.add((d, x));
      d = d.add(const Duration(days: 1));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final days = _month();
    final first = days.first.$2;
    final today = DateTime.now();
    final cs = context.cs;
    final lead = days.first.$1.weekday % 7; // الأحد = 0
    final weekNames = settings.isAr ? ['أحد', 'اثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت'] : ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final events = [
      for (final (g, h) in days)
        for (final e in islamicEvents)
          if (e.m == h.m && e.d == h.d) (g, h, e)
    ];
    return Scaffold(
      appBar: AppBar(title: Text(t('calendar'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          IconButton(onPressed: () => setState(() => offset--), icon: const Icon(Icons.chevron_right)),
          Expanded(
            child: Column(children: [
              Text('${first.monthName} ${n(first.y)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              Text(
                  '${n(days.first.$1.day)}/${n(days.first.$1.month)} — ${n(days.last.$1.day)}/${n(days.last.$1.month)}/${n(days.last.$1.year)}',
                  style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
            ]),
          ),
          IconButton(onPressed: () => setState(() => offset++), icon: const Icon(Icons.chevron_left)),
        ]),
        const SizedBox(height: 8),
        Row(children: [for (final w in weekNames) Expanded(child: Center(child: Text(w, style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant))))]),
        const SizedBox(height: 4),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 0.85,
          children: [
            for (var i = 0; i < lead; i++) const SizedBox(),
            for (final (g, h) in days)
              () {
                final isToday = g.year == today.year && g.month == today.month && g.day == today.day;
                final ev = islamicEvents.any((e) => e.m == h.m && e.d == h.d);
                final white = h.d >= 13 && h.d <= 15;
                return Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: isToday ? cs.primary : (ev ? context.gold.withValues(alpha: 0.2) : (white ? cs.primary.withValues(alpha: 0.07) : null)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(n(h.d), style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: isToday ? cs.onPrimary : null)),
                    Text(n(g.day), style: TextStyle(fontSize: 10, color: isToday ? cs.onPrimary : cs.onSurfaceVariant)),
                  ]),
                );
              }(),
          ],
        ),
        const SizedBox(height: 12),
        for (final (g, h, e) in events)
          ListTile(
            leading: Icon(Icons.star_rounded, color: context.gold),
            title: Text(settings.isAr ? e.ar : e.en),
            subtitle: Text('${h.format()} — ${n('${g.day}/${g.month}/${g.year}')}'),
          ),
        ListTile(
          leading: Icon(Icons.circle, size: 14, color: cs.primary.withValues(alpha: 0.3)),
          title: Text(settings.isAr ? 'الأيام البيض: ١٣ و١٤ و١٥ من كل شهر' : 'White days: 13th, 14th, 15th'),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            settings.isAr
                ? 'التقويم حسب أم القرى. لو بلدك بتختلف بيوم، عدّله من الإعدادات ← تعديل التاريخ الهجري.'
                : 'Umm al-Qura calendar. Adjust by ±days in Settings if your country differs.',
            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
          ),
        ),
      ]),
    );
  }
}

/// إمساكية رمضان: مواقيت كل أيام رمضان (الحالي أو القادم)
class ImsakiyaScreen extends StatelessWidget {
  const ImsakiyaScreen({super.key});

  List<(DateTime, HDate)> _ramadan() {
    final now = DateTime.now();
    var d = DateTime(now.year, now.month, now.day);
    final out = <(DateTime, HDate)>[];
    for (var i = 0; i < 400; i++) {
      final h = hijriOf(d);
      if (h.m == 9) {
        out.add((d, h));
      } else if (out.isNotEmpty) {
        break;
      }
      d = d.add(const Duration(days: 1));
    }
    // لو إحنا في نص رمضان، نرجع لأوله
    if (out.isNotEmpty && out.first.$2.d > 1) {
      var b = out.first.$1;
      while (hijriOf(b.subtract(const Duration(days: 1))).m == 9) {
        b = b.subtract(const Duration(days: 1));
        out.insert(0, (b, hijriOf(b)));
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final days = _ramadan();
    final cs = context.cs;
    final today = DateTime.now();
    final hs = const TextStyle(fontWeight: FontWeight.w700, fontSize: 12);
    return Scaffold(
      appBar: AppBar(title: Text('${t('imsakiya')} ${days.isEmpty ? '' : n(days.first.$2.y)}')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        Text('${settings.placeName} — ${settings.isAr ? 'الإمساك قبل الفجر بـ ١٠ دقائق' : 'Imsak = 10 min before Fajr'}',
            textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
        const SizedBox(height: 8),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Table(
            columnWidths: const {0: FlexColumnWidth(0.8), 1: FlexColumnWidth(1.2)},
            children: [
              TableRow(decoration: BoxDecoration(color: cs.primary.withValues(alpha: 0.12)), children: [
                for (final h in [
                  settings.isAr ? 'رمضان' : 'Day',
                  settings.isAr ? 'التاريخ' : 'Date',
                  settings.isAr ? 'الإمساك' : 'Imsak',
                  prayerName('fajr'),
                  prayerName('maghrib'),
                  prayerName('isha'),
                ])
                  Padding(padding: const EdgeInsets.all(8), child: Text(h, style: hs, textAlign: TextAlign.center)),
              ]),
              for (final (g, h) in days)
                () {
                  final tt = computeTimes(g);
                  final isToday = g.year == today.year && g.month == today.month && g.day == today.day;
                  final st = TextStyle(fontSize: 12.5, fontWeight: isToday ? FontWeight.w700 : null, color: isToday ? cs.primary : null);
                  String f(DateTime x) => Scheduler.fmt(x).replaceAll(RegExp(r' [صمAPM]+$'), '');
                  return TableRow(
                    decoration: BoxDecoration(color: isToday ? cs.primary.withValues(alpha: 0.08) : null),
                    children: [
                      for (final v in [
                        n(h.d),
                        n('${g.day}/${g.month}'),
                        f(tt['fajr'].subtract(const Duration(minutes: 10))),
                        f(tt['fajr']),
                        f(tt['maghrib']),
                        f(tt['isha']),
                      ])
                        Padding(padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2), child: Text(v, style: st, textAlign: TextAlign.center)),
                    ],
                  );
                }(),
            ],
          ),
        ),
      ]),
    );
  }
}
