import 'dart:math' as math;

import 'package:flutter_compass/flutter_compass.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../prayer/calc.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});
  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  bool _wasAligned = false;

  @override
  Widget build(BuildContext context) {
    final qibla = qiblaBearing(settings.lat, settings.lng);
    final cs = context.cs;
    return Scaffold(
      appBar: AppBar(title: Text(t('qibla'))),
      body: StreamBuilder<CompassEvent>(
        stream: FlutterCompass.events,
        builder: (context, snap) {
          final heading = snap.data?.heading;
          final hasCompass = FlutterCompass.events != null && heading != null;
          final off = heading == null ? 999.0 : (((qibla - heading + 540) % 360) - 180).abs();
          final aligned = off < 4;
          if (aligned && !_wasAligned) HapticFeedback.mediumImpact();
          _wasAligned = aligned;
          return Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              SizedBox(
                width: 290,
                height: 290,
                child: AnimatedRotation(
                  turns: -(heading ?? 0) / 360,
                  duration: const Duration(milliseconds: 200),
                  child: CustomPaint(painter: _Dial(cs, context.gold, qibla, aligned)),
                ),
              ),
              const SizedBox(height: 24),
              Text('${n(qibla.round())}°', style: TextStyle(fontSize: 38, fontWeight: FontWeight.w700, color: cs.primary)),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  !hasCompass
                      ? (settings.isAr ? 'البوصلة غير متاحة — اتجه بزاوية القبلة من الشمال باتجاه عقارب الساعة' : 'Compass unavailable — face this angle clockwise from North')
                      : aligned
                          ? (settings.isAr ? '✓ أنت متجه نحو القبلة' : '✓ You are facing the Qibla')
                          : (settings.isAr ? 'لفّ الموبايل حتى يشير السهم الذهبي لأعلى' : 'Turn until the golden arrow points up'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: aligned ? cs.primary : cs.onSurfaceVariant, fontWeight: aligned ? FontWeight.w700 : null),
                ),
              ),
              const SizedBox(height: 8),
              Text(settings.isAr ? 'أبعد الموبايل عن المعادن والمغناطيس لدقة أفضل' : 'Keep away from metal and magnets for accuracy',
                  style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
            ]),
          );
        },
      ),
    );
  }
}

class _Dial extends CustomPainter {
  final ColorScheme cs;
  final Color gold;
  final double qibla;
  final bool aligned;
  _Dial(this.cs, this.gold, this.qibla, this.aligned);

  @override
  void paint(Canvas c, Size s) {
    final center = s.center(Offset.zero), r = s.width / 2;
    c.drawCircle(center, r, Paint()..color = cs.surfaceContainerHighest);
    c.drawCircle(center, r, Paint()
      ..color = aligned ? cs.primary : cs.outlineVariant
      ..style = PaintingStyle.stroke
      ..strokeWidth = aligned ? 4 : 2);
    for (var i = 0; i < 72; i++) {
      final a = i * 5 * math.pi / 180, len = i % 18 == 0 ? 14.0 : (i % 2 == 0 ? 8.0 : 4.0);
      final p1 = center + Offset(math.sin(a), -math.cos(a)) * (r - 4);
      final p2 = center + Offset(math.sin(a), -math.cos(a)) * (r - 4 - len);
      c.drawLine(p1, p2, Paint()..color = cs.outline..strokeWidth = 1.2);
    }
    final labels = settings.isAr ? ['ش', 'ق', 'ج', 'غ'] : ['N', 'E', 'S', 'W'];
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2;
      final tp = TextPainter(
          text: TextSpan(text: labels[i], style: TextStyle(color: i == 0 ? const Color(0xFFC0392B) : cs.onSurfaceVariant, fontSize: 16, fontWeight: FontWeight.w700)),
          textDirection: TextDirection.ltr)
        ..layout();
      final p = center + Offset(math.sin(a), -math.cos(a)) * (r - 32);
      tp.paint(c, p - Offset(tp.width / 2, tp.height / 2));
    }
    // سهم القبلة
    final qa = qibla * math.pi / 180;
    final tip = center + Offset(math.sin(qa), -math.cos(qa)) * (r - 46);
    c.drawLine(center, tip, Paint()..color = gold..strokeWidth = 5..strokeCap = StrokeCap.round);
    final kaaba = Rect.fromCenter(center: tip, width: 22, height: 22);
    c.drawRRect(RRect.fromRectAndRadius(kaaba, const Radius.circular(3)), Paint()..color = const Color(0xFF1B1B1B));
    c.drawRect(Rect.fromLTWH(kaaba.left, kaaba.top + 5, kaaba.width, 3.5), Paint()..color = gold);
    c.drawCircle(center, 7, Paint()..color = cs.primary);
  }

  @override
  bool shouldRepaint(covariant _Dial old) => old.aligned != aligned || old.qibla != qibla || old.cs != cs;
}
