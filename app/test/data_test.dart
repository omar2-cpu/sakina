import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/azkar/azkar_screen.dart';
import 'package:sakina/quran/data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('بيانات القرآن بتتحمل كاملة', () async {
    await Quran.load();
    expect(Quran.surahs.length, 114);
    expect(Quran.surahs.fold<int>(0, (s, x) => s + x.ayahs.length), 6236);
    expect(Quran.pages.length, 604);
    expect(Quran.juzStarts.length, 30);
    expect(Quran.search('الرحمن').isNotEmpty, isTrue);
  });

  test('حصن المسلم بيتحمل', () async {
    await Hisn.load();
    expect(Hisn.cats.length, 132);
    expect(Hisn.byId(27).items.length, greaterThan(10));
  });

  test('التفسير الميسر المدمج', () async {
    await Quran.load();
    final t = await Tafsir.get('muyassar', Quran.ayah(1, 1));
    expect(t.isNotEmpty, isTrue);
  });
}
