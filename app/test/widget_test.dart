import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/core/settings.dart';
import 'package:sakina/core/store.dart';
import 'package:sakina/prayer/calc.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.init();
    settings = await Settings.load();
  });

  test('مواقيت القاهرة معقولة (الهيئة المصرية)', () {
    final t = computeTimes(DateTime(2026, 11, 29), lat: 30.0444, lng: 31.2357, method: 'egypt', adjust: const {});
    // القيم بتعتمد على المنطقة الزمنية للجهاز، فنتأكد من الترتيب والمسافات بس
    expect(t['fajr'].isBefore(t['sunrise']), isTrue);
    expect(t['sunrise'].isBefore(t['dhuhr']), isTrue);
    expect(t['dhuhr'].isBefore(t['asr']), isTrue);
    expect(t['asr'].isBefore(t['maghrib']), isTrue);
    expect(t['maghrib'].isBefore(t['isha']), isTrue);
    final night = t['isha'].difference(t['maghrib']).inMinutes;
    expect(night, inInclusiveRange(70, 95));
  });

  test('اتجاه القبلة من القاهرة ≈ ١٣٦°', () {
    expect(qiblaBearing(30.0444, 31.2357), closeTo(136.1, 0.5));
  });
}
