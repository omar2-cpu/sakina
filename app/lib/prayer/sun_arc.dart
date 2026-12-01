import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/l10n.dart';
import '../core/settings.dart';
import 'calc.dart';

/// قوس الشمس: اليوم من الفجر للعشاء على قوس، والصلوات نقط عليه، والشمس بتتحرك مع الوقت.
/// في العربي الوقت بيمشي من اليمين للشمال (زي اتجاه القراءة).
class SunArc extends StatelessWidget {
  final DayTimes day;
  final DateTime now;
  final String? current;
  final Color line, dot, sun, label;
  const SunArc({super.key, required this.day, required this.now, required this.current,
      required this.line, required this.dot, required this.sun, required this.label});

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 2.3,
        child: CustomPaint(
          painter: _ArcPainter(day, now, current, line, dot, sun, label, settings.isAr,
              DefaultTextStyle.of(context).style.fontFamily),
        ),
      );
}

class _ArcPainter extends CustomPainter {
  final DayTimes day;
  final DateTime now;
  final String? current;
  final Color line, dot, sun, label;
  final bool rtl;
  final String? font;
  _ArcPainter(this.day, this.now, this.current, this.line, this.dot, this.sun, this.label, this.rtl, this.font);

  static const keys = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];

  @override
  void paint(Canvas c, Size s) {
    final start = day['fajr'], end = day['isha'];
    final span = end.difference(start).inSeconds.toDouble();
    final cx = s.width / 2, base = s.height * 0.80;
    final rx = s.width * 0.42, ry = s.height * 0.68;

    // من وقت → نقطة على القوس (نسبة 0..1 على نص قطع ناقص)
    Offset at(double f) {
      final a = math.pi * (1 - f.clamp(0.0, 1.0)); // 180° → 0°
      final x = math.cos(a) * rx;
      return Offset(cx + (rtl ? -x : x), base - math.sin(a) * ry);
    }

    double frac(DateTime t) => t.difference(start).inSeconds / span;

    // خط الأفق
    final horizon = Paint()
      ..color = line.withValues(alpha: 0.35)
      ..strokeWidth = 1.2;
    c.drawLine(Offset(cx - rx - 14, base), Offset(cx + rx + 14, base), horizon);

    // القوس كامل (منقّط خفيف) + الجزء اللي فات (أوضح)
    Path arc(double from, double to) {
      final p = Path();
      const steps = 80;
      for (var i = 0; i <= steps; i++) {
        final o = at(from + (to - from) * i / steps);
        i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
      }
      return p;
    }

    c.drawPath(arc(0, 1), Paint()
      ..color = line.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    final nowF = frac(now);
    final inDay = nowF >= 0 && nowF <= 1;
    if (nowF > 0) {
      c.drawPath(arc(0, nowF.clamp(0, 1)), Paint()
        ..color = line.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round);
    }

    // نقط الصلوات + أسماؤها
    for (final k in keys) {
      final o = at(frac(day[k]));
      final isCur = k == current;
      final passed = !day[k].isAfter(now);
      c.drawCircle(o, isCur ? 5.5 : 4, Paint()..color = passed ? dot : dot.withValues(alpha: 0.45));
      if (k == 'sunrise') continue; // الشروق نقطة بس من غير اسم عشان ما يزحمش
      final tp = TextPainter(
        text: TextSpan(
          text: k == 'dhuhr' && now.weekday == DateTime.friday ? prayerName('jumuah') : prayerName(k),
          style: TextStyle(
              fontFamily: font,
              fontSize: 11.5,
              color: label.withValues(alpha: isCur ? 1 : 0.75),
              fontWeight: isCur ? FontWeight.w700 : FontWeight.w500),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      // الاسم جوه القوس (فيه مساحة)، واللي على الأفق تحت الخط
      final dir = Offset(cx, base) - o;
      final len = dir.distance == 0 ? 1.0 : dir.distance;
      var pos = o + dir / len * (tp.width / 2 + 12).clamp(18.0, 40.0);
      if (o.dy > base - 6) pos = Offset(o.dx, base + 13);
      tp.paint(c, pos - Offset(tp.width / 2, tp.height / 2));
    }

    // الشمس (أو القمر بالليل)
    if (inDay) {
      final o = at(nowF);
      c.drawCircle(o, 16, Paint()..color = sun.withValues(alpha: 0.18));
      c.drawCircle(o, 10.5, Paint()..color = sun.withValues(alpha: 0.35));
      c.drawCircle(o, 7.5, Paint()..color = sun);
    } else {
      // بالليل: هلال صغير تحت الأفق في الطرف اللي جاي منه الفجر/رايح له العشاء
      final o = nowF < 0 ? at(0) : at(1);
      final m = Offset(o.dx, base + 2);
      final moon = Path()
        ..addOval(Rect.fromCircle(center: m, radius: 8))
        ..fillType = PathFillType.evenOdd;
      final cut = Path()..addOval(Rect.fromCircle(center: m + Offset(rtl ? -4 : 4, -3), radius: 7));
      c.drawPath(Path.combine(PathOperation.difference, moon, cut), Paint()..color = sun);
    }
  }

  @override
  bool shouldRepaint(covariant _ArcPainter o) =>
      o.now.minute != now.minute || o.current != current || o.line != line || o.rtl != rtl;
}
