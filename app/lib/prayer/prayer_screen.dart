import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/hijri.dart';
import '../core/l10n.dart';
import '../core/permissions.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../more/prayer_log.dart';
import '../more/qibla.dart';
import 'calc.dart';
import 'scheduler.dart';
import 'sun_arc.dart';
import 'dart:math' as math;

class PrayerScreen extends StatefulWidget {
  final VoidCallback onOpenSettings;
  const PrayerScreen({super.key, required this.onOpenSettings});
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
      const SizedBox(height: 12),
      // ===== المواقيت =====
      Card(
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (final k in ['fajr', 'sunrise', ...prayerKeys.skip(1)]) _row(k, now),
        ]),
      ),
      const SizedBox(height: 8),
      Center(
        child: Text('${t('method')}: ${settings.isAr ? methods[settings['method']]!.ar : methods[settings['method']]!.en}',
            style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
      ),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: _quick(Icons.explore_outlined, t('qibla'), () => _push(const QiblaScreen()))),
        const SizedBox(width: 10),
        Expanded(child: _quick(Icons.fact_check_outlined, t('prayerLog'), () => _push(const PrayerLogScreen()))),
      ]),
    ]);
  }

  void _push(Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

  Widget _quick(IconData i, String label, VoidCallback onTap) => Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(children: [Icon(i, color: context.cs.primary), const SizedBox(height: 4), Text(label)]),
          ),
        ),
      );

  Widget _row(String k, DateTime now) {
    final time = st.today[k];
    final isNow = k == st.current;
    final past = time.isBefore(now) && !isNow;
    final cs = context.cs;
    final isPrayer = k != 'sunrise';
    final on = isPrayer && (settings['adhanOn'] as Map)[k] == true;
    final done = isPrayer && PrayerLog.isDone(now, k);
    return Container(
      color: isNow ? cs.primary.withValues(alpha: 0.1) : null,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 6, 4),
      child: Row(children: [
        if (isNow) Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: Icon(Icons.circle, size: 9, color: cs.primary)),
        Expanded(
          child: Text(_name(k, time),
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: isPrayer ? 16 : 14,
                  color: isNow ? cs.primary : (past || !isPrayer ? cs.onSurfaceVariant : null))),
        ),
        Text(Scheduler.fmt(time),
            style: TextStyle(fontSize: 16, color: isNow ? cs.primary : (past ? cs.onSurfaceVariant : null), fontFeatures: const [FontFeature.tabularFigures()])),
        if (isPrayer) ...[
          IconButton(
            tooltip: t('prayerLog'),
            icon: Icon(done ? Icons.check_circle : Icons.radio_button_unchecked, color: done ? cs.primary : cs.outline, size: 22),
            onPressed: () => setState(() => PrayerLog.toggle(now, k)),
          ),
          IconButton(
            tooltip: t('adhan'),
            icon: Icon(on ? Icons.notifications_active_outlined : Icons.notifications_off_outlined,
                color: on ? cs.primary : cs.outline, size: 22),
            onPressed: () {
              settings.setIn('adhanOn', k, !on);
              Scheduler.rescheduleAll();
            },
          ),
        ] else
          const SizedBox(width: 96),
      ]),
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
