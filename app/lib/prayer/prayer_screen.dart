import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/hijri.dart';
import '../core/l10n.dart';
import '../core/permissions.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../more/prayer_log.dart';
import '../more/qibla.dart';
import '../more/calendar.dart';
import '../more/content.dart';
import '../azkar/azkar_screen.dart';
import '../quran/khatma.dart';
import 'calc.dart';
import 'scheduler.dart';
import 'sun_arc.dart';
import 'dart:math' as math;

class PrayerScreen extends StatefulWidget {
  final VoidCallback onOpenSettings;
  final void Function(int tab) onOpenTab;
  const PrayerScreen({super.key, required this.onOpenSettings, required this.onOpenTab});
  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  late PrayerState st;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    st = PrayerState.now();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (DateTime.now().isAfter(st.nextAt)) st = PrayerState.now();
      setState(() {});
    });
    settings.addListener(_refresh);
  }

  void _refresh() => setState(() => st = PrayerState.now());

  @override
  void dispose() {
    timer?.cancel();
    settings.removeListener(_refresh);
    super.dispose();
  }

  String _name(String k, DateTime d) => k == 'dhuhr' && d.weekday == DateTime.friday ? prayerName('jumuah') : prayerName(k);

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final left = st.nextAt.difference(now);
    final hh = left.inHours, mm = left.inMinutes % 60, ss = left.inSeconds % 60;
    String two(int x) => n(x.toString().padLeft(2, '0'));
    final h = hijriOf(now);
    final events = islamicEvents.where((e) => e.m == h.m && e.d == h.d).toList();
    final white = h.d >= 13 && h.d <= 15;
    final cs = context.cs;
    final greg = settings.isAr
        ? '${_weekdayAr[now.weekday - 1]}، ${n(now.day)} ${_monthsAr[now.month - 1]} ${n(now.year)}'
        : '${now.day}/${now.month}/${now.year}';

    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      // ===== البطاقة الرئيسية: قوس الشمس + الصلاة الجاية =====
      ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [context.brand.heroTop, context.brand.heroBottom],
            ),
          ),
          child: CustomPaint(
            painter: _StarPattern(Colors.white.withValues(alpha: 0.07)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Sp.l, Sp.m, Sp.l, Sp.l),
              child: Column(children: [
                Row(children: [
                  InkWell(
                    onTap: widget.onOpenSettings,
                    borderRadius: BorderRadius.circular(99),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(99)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.place_outlined, size: 15, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(settings.placeName, style: const TextStyle(color: Colors.white, fontSize: 12.5)),
                      ]),
                    ),
                  ),
                  const Spacer(),
                  Text(h.format(), style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12.5)),
                ]),
                const SizedBox(height: Sp.s),
                SunArc(
                  day: st.today,
                  now: now,
                  current: st.current,
                  line: Colors.white,
                  dot: Colors.white,
                  sun: context.gold == const Color(0xFFE2A82E) ? const Color(0xFFF5C037) : context.gold,
                  label: Colors.white,
                ),
                const SizedBox(height: Sp.xs),
                Text(t('next'), style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
                Text(_name(st.next, st.nextAt),
                    style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700, height: 1.25)),
                const SizedBox(height: 2),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text('${two(hh)}:${two(mm)}:${two(ss)}',
                      style: const TextStyle(fontFamily: 'Readex', color: Color(0xFFFFE08A), fontSize: 36, fontWeight: FontWeight.w600,
                          fontFeatures: [FontFeature.tabularFigures()])),
                ),
                const SizedBox(height: Sp.xs),
                Text(greg, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12.5)),
              ]),
            ),
          ),
        ),
      ),
      ValueListenableBuilder<int>(
        valueListenable: permMissing,
        builder: (context, miss, _) => miss == 0
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Card(
                  color: cs.errorContainer,
                  child: ListTile(
                    leading: Icon(Icons.notifications_off_outlined, color: cs.onErrorContainer),
                    title: Text(settings.isAr ? 'قد لا يصلك الأذان' : 'The adhan may not reach you',
                        style: TextStyle(color: cs.onErrorContainer, fontWeight: FontWeight.w700)),
                    subtitle: Text(settings.isAr ? '${n(miss)} من الأذونات المطلوبة غير مفعّلة — اضغط للتفعيل' : '$miss required permission(s) missing — tap to fix',
                        style: TextStyle(color: cs.onErrorContainer)),
                    trailing: Icon(Icons.chevron_left, color: cs.onErrorContainer),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PermissionsScreen())).then((_) => refreshPermMissing()),
                  ),
                ),
              ),
      ),
      if (events.isNotEmpty || white) ...[
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Icon(Icons.auto_awesome, color: context.gold),
              const SizedBox(width: 10),
              Expanded(
                  child: Text([
                for (final e in events) settings.isAr ? e.ar : e.en,
                if (white) settings.isAr ? 'من الأيام البيض — يُستحب صيامها' : 'One of the White Days — recommended fast',
              ].join('\n'))),
            ]),
          ),
        ),
      ],
      const SizedBox(height: Sp.m),
      // ===== المواقيت مع التنقّل بين الأيام =====
      _dayHeader(now),
      const SizedBox(height: Sp.s),
      Card(
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (final k in ['fajr', 'sunrise', ...prayerKeys.skip(1)]) _row(k, now),
        ]),
      ),
      const SizedBox(height: Sp.s),
      Center(
        child: Text('${t('method')}: ${settings.isAr ? methods[settings['method']]!.ar : methods[settings['method']]!.en}',
            style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
      ),
      const SizedBox(height: Sp.l),
      // ===== اختصارات =====
      _shortcuts(),
    ]);
  }

  /// اليوم المعروض في القائمة (اليوم = 0، غدًا = 1، أمس = -1)
  int dayOffset = 0;

  DateTime get _shownDate {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day).add(Duration(days: dayOffset));
  }

  DayTimes get _shownTimes => dayOffset == 0 ? st.today : computeTimes(_shownDate);

  Widget _dayHeader(DateTime now) {
    final cs = context.cs;
    final d = _shownDate;
    final h = hijriOf(d);
    final label = dayOffset == 0
        ? t('today')
        : dayOffset == 1
            ? (settings.isAr ? 'غدًا' : 'Tomorrow')
            : dayOffset == -1
                ? (settings.isAr ? 'أمس' : 'Yesterday')
                : (settings.isAr ? '${_weekdayAr[d.weekday - 1]} ${n(d.day)}/${n(d.month)}' : '${d.day}/${d.month}');
    return Row(children: [
      IconButton.filledTonal(
        visualDensity: VisualDensity.compact,
        onPressed: () => setState(() => dayOffset--),
        icon: Icon(settings.isAr ? Icons.chevron_right : Icons.chevron_left),
      ),
      Expanded(
        child: Column(children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          Text(h.format(), style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
        ]),
      ),
      if (dayOffset != 0) TextButton(onPressed: () => setState(() => dayOffset = 0), child: Text(t('today'))),
      IconButton.filledTonal(
        visualDensity: VisualDensity.compact,
        onPressed: () => setState(() => dayOffset++),
        icon: Icon(settings.isAr ? Icons.chevron_left : Icons.chevron_right),
      ),
    ]);
  }

  Future<void> _push(Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

  /// أيقونة مرسومة (من assets/icons) ولو مش موجودة نستخدم أيقونة احتياطية
  Widget _art(String asset, IconData fallback, Color color, double size) => Image.asset(
        'assets/icons/$asset.png',
        width: size,
        height: size,
        errorBuilder: (_, _, _) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(size * 0.3)),
          child: Icon(fallback, color: color, size: size * 0.58),
        ),
      );

  static const _icons = <String, (IconData, Color)>{
    'fajr': (Icons.wb_twilight, Color(0xFF26A69A)),
    'sunrise': (Icons.wb_sunny_outlined, Color(0xFFFFA726)),
    'dhuhr': (Icons.light_mode, Color(0xFFF9A825)),
    'asr': (Icons.wb_sunny, Color(0xFFFB8C00)),
    'maghrib': (Icons.wb_twilight, Color(0xFFE65100)),
    'isha': (Icons.nights_stay, Color(0xFF5C6BC0)),
  };

  Widget _row(String k, DateTime now) {
    final day = _shownTimes;
    final time = day[k];
    final today = dayOffset == 0;
    final isNow = today && k == st.current;
    final past = time.isBefore(now) && !isNow;
    final cs = context.cs;
    final isPrayer = k != 'sunrise';
    final on = isPrayer && (settings['adhanOn'] as Map)[k] == true;
    final canLog = isPrayer && dayOffset <= 0;
    final done = canLog && PrayerLog.isDone(_shownDate, k);
    final (icon, color) = _icons[k]!;
    return Container(
      decoration: BoxDecoration(
        color: isNow ? cs.primary.withValues(alpha: 0.1) : null,
        border: isNow ? BorderDirectional(start: BorderSide(color: cs.primary, width: 3)) : null,
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 6, 6),
      child: Row(children: [
        _art('prayer_$k', icon, color, 38),
        const SizedBox(width: Sp.m),
        Text(_name(k, time),
            style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: isPrayer ? 16 : 14.5,
                color: isNow ? cs.primary : (past && today || !isPrayer ? cs.onSurfaceVariant : null))),
        if (isPrayer)
          InkResponse(
            radius: 20,
            onTap: () {
              settings.setIn('adhanOn', k, !on);
              Scheduler.rescheduleAll();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Icon(on ? Icons.volume_up_rounded : Icons.volume_off_rounded, size: 18, color: on ? cs.primary : cs.outline),
            ),
          ),
        const Spacer(),
        Text(Scheduler.fmt(time),
            style: TextStyle(
                fontSize: 16,
                fontWeight: isNow ? FontWeight.w700 : null,
                color: isNow ? cs.primary : (past && today ? cs.onSurfaceVariant : null),
                fontFeatures: const [FontFeature.tabularFigures()])),
        if (canLog)
          IconButton(
            tooltip: t('prayerLog'),
            icon: Icon(done ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                color: done ? cs.primary : cs.outline, size: 24),
            onPressed: () => setState(() => PrayerLog.toggle(_shownDate, k)),
          )
        else
          const SizedBox(width: 48),
      ]),
    );
  }

  Widget _shortcuts() {
    final ar = settings.isAr;
    final items = <(String, IconData, String, Color, VoidCallback)>[
      ('sc_azkar', Icons.spa_rounded, t('tab.azkar'), const Color(0xFF2E9E62), () => widget.onOpenTab(2)),
      ('sc_tasbih', Icons.touch_app_rounded, t('tasbih'), const Color(0xFF00897B),
          () => _push(Scaffold(appBar: AppBar(title: Text(t('tasbih'))), body: const Tasbih()))),
      ('sc_qibla', Icons.explore_rounded, t('qibla'), const Color(0xFF3949AB), () => _push(const QiblaScreen())),
      ('sc_calendar', Icons.calendar_month_rounded, ar ? 'التقويم' : 'Calendar', const Color(0xFFEF6C00), () => _push(const CalendarScreen())),
      ('sc_duas', Icons.volunteer_activism_rounded, ar ? 'الأدعية' : 'Duas', const Color(0xFF8E24AA), () => _push(const DuasScreen())),
      ('sc_names', Icons.auto_awesome_rounded, ar ? 'الأسماء الحسنى' : '99 Names', const Color(0xFFC0A030), () => _push(const NamesScreen())),
      ('sc_khatma', Icons.menu_book_rounded, t('khatma'), const Color(0xFF00838F), () => _push(const KhatmaScreen())),
      ('sc_log', Icons.fact_check_rounded, ar ? 'سجل الصلاة' : 'Prayer log', const Color(0xFF546E7A),
          () => _push(const PrayerLogScreen()).then((_) => setState(() {}))),
    ];
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: Sp.m,
      crossAxisSpacing: Sp.s,
      childAspectRatio: 0.8,
      children: [
        for (final (asset, icon, label, color, onTap) in items)
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _art(asset, icon, color, 58),
              const SizedBox(height: 6),
              Text(label, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 12.5, height: 1.25)),
            ]),
          ),
      ],
    );
  }
}

const _weekdayAr = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
const _monthsAr = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];

/// نقشة نجوم ثمانية خفيفة (نفس نقشة الأيقونة)
class _StarPattern extends CustomPainter {
  final Color color;
  _StarPattern(this.color);
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final step = s.width / 3;
    for (var i = -1; i < 5; i++) {
      for (var j = -1; j < (s.height / (step * 0.9)).ceil() + 1; j++) {
        final cx = i * step + (j.isOdd ? step / 2 : 0), cy = j * step * 0.9, r = step * 0.42;
        final path = Path();
        for (var k = 0; k < 16; k++) {
          final a = math.pi / 8 * k + math.pi / 8;
          final rr = k.isEven ? r : r * 0.72;
          final o = Offset(cx + rr * math.cos(a), cy + rr * math.sin(a));
          k == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
        }
        c.drawPath(path..close(), p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StarPattern o) => o.color != color;
}
