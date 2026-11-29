import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../core/l10n.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../quran/data.dart';
import '../quran/reader.dart';

// ===================== أسماء الله الحسنى (رواية الترمذي) =====================
const _names =
    'اللَّهُ، الرَّحْمَنُ، الرَّحِيمُ، الْمَلِكُ، الْقُدُّوسُ، السَّلَامُ، الْمُؤْمِنُ، الْمُهَيْمِنُ، الْعَزِيزُ، الْجَبَّارُ، الْمُتَكَبِّرُ، الْخَالِقُ، الْبَارِئُ، الْمُصَوِّرُ، الْغَفَّارُ، الْقَهَّارُ، الْوَهَّابُ، الرَّزَّاقُ، الْفَتَّاحُ، الْعَلِيمُ، الْقَابِضُ، الْبَاسِطُ، الْخَافِضُ، الرَّافِعُ، الْمُعِزُّ، الْمُذِلُّ، السَّمِيعُ، الْبَصِيرُ، الْحَكَمُ، الْعَدْلُ، اللَّطِيفُ، الْخَبِيرُ، الْحَلِيمُ، الْعَظِيمُ، الْغَفُورُ، الشَّكُورُ، الْعَلِيُّ، الْكَبِيرُ، الْحَفِيظُ، الْمُقِيتُ، الْحَسِيبُ، الْجَلِيلُ، الْكَرِيمُ، الرَّقِيبُ، الْمُجِيبُ، الْوَاسِعُ، الْحَكِيمُ، الْوَدُودُ، الْمَجِيدُ، الْبَاعِثُ، الشَّهِيدُ، الْحَقُّ، الْوَكِيلُ، الْقَوِيُّ، الْمَتِينُ، الْوَلِيُّ، الْحَمِيدُ، الْمُحْصِي، الْمُبْدِئُ، الْمُعِيدُ، الْمُحْيِي، الْمُمِيتُ، الْحَيُّ، الْقَيُّومُ، الْوَاجِدُ، الْمَاجِدُ، الْوَاحِدُ، الصَّمَدُ، الْقَادِرُ، الْمُقْتَدِرُ، الْمُقَدِّمُ، الْمُؤَخِّرُ، الْأَوَّلُ، الْآخِرُ، الظَّاهِرُ، الْبَاطِنُ، الْوَالِي، الْمُتَعَالِي، الْبَرُّ، التَّوَّابُ، الْمُنْتَقِمُ، الْعَفُوُّ، الرَّءُوفُ، مَالِكُ الْمُلْكِ، ذُو الْجَلَالِ وَالْإِكْرَامِ، الْمُقْسِطُ، الْجَامِعُ، الْغَنِيُّ، الْمُغْنِي، الْمَانِعُ، الضَّارُّ، النَّافِعُ، النُّورُ، الْهَادِي، الْبَدِيعُ، الْبَاقِي، الْوَارِثُ، الرَّشِيدُ، الصَّبُورُ';

class NamesScreen extends StatelessWidget {
  const NamesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final names = _names.split('، ');
    return Scaffold(
      appBar: AppBar(title: Text(t('names'))),
      body: GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 170, mainAxisExtent: 96, crossAxisSpacing: 8, mainAxisSpacing: 8),
        itemCount: names.length,
        itemBuilder: (_, i) => Card(
          child: Stack(children: [
            PositionedDirectional(top: 6, start: 8, child: Text(n(i + 1), style: TextStyle(color: context.gold, fontSize: 12))),
            Center(
                child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(names[i], textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Amiri', fontSize: 22, fontWeight: FontWeight.w700, color: context.cs.primary)),
            )),
          ]),
        ),
      ),
    );
  }
}

// ===================== الأربعون النووية =====================
class NawawiScreen extends StatelessWidget {
  const NawawiScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(t('nawawi'))),
        body: FutureBuilder<List>(
          future: rootBundle.loadString('assets/data/nawawi.json').then((s) => jsonDecode(s) as List),
          builder: (_, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final list = snap.data!;
            return ListView.builder(
              itemCount: list.length,
              itemBuilder: (_, i) {
                final text = list[i] as String;
                return ListTile(
                  leading: StarNumber(n(i + 1)),
                  title: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'Amiri', fontSize: 17)),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _TextPage('${settings.isAr ? 'الحديث' : 'Hadith'} ${n(i + 1)}', text))),
                );
              },
            );
          },
        ),
      );
}

class _TextPage extends StatelessWidget {
  final String title, text;
  const _TextPage(this.title, this.text);
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title), actions: [
          IconButton(icon: const Icon(Icons.copy), onPressed: () {
            Clipboard.setData(ClipboardData(text: text));
            toast(context, settings.isAr ? 'تم النسخ' : 'Copied');
          }),
          IconButton(icon: const Icon(Icons.share_outlined), onPressed: () => SharePlus.instance.share(ShareParams(text: text))),
        ]),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: SelectableText(text, textDirection: TextDirection.rtl, style: const TextStyle(fontFamily: 'Amiri', fontSize: 21, height: 2)),
        ),
      );
}

// ===================== أدعية من القرآن =====================
const _duaRefs = [
  (1, 6, 7), (2, 127, 128), (2, 201, 201), (2, 250, 250), (2, 286, 286), (3, 8, 9), (3, 16, 16), (3, 38, 38),
  (3, 53, 53), (3, 147, 147), (3, 191, 194), (7, 23, 23), (7, 126, 126), (10, 85, 86), (14, 40, 41), (17, 24, 24),
  (17, 80, 80), (18, 10, 10), (20, 25, 28), (20, 114, 114), (21, 83, 83), (21, 87, 87), (21, 89, 89), (23, 97, 98),
  (23, 109, 109), (23, 118, 118), (25, 65, 66), (25, 74, 74), (26, 83, 85), (27, 19, 19), (28, 16, 16), (28, 24, 24),
  (40, 7, 9), (46, 15, 15), (59, 10, 10), (60, 4, 5), (66, 8, 8), (71, 28, 28),
];

class DuasScreen extends StatelessWidget {
  const DuasScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(t('duas'))),
        body: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: _duaRefs.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final (s, from, to) = _duaRefs[i];
            final ayahs = [for (var k = from; k <= to; k++) Quran.ayah(s, k)];
            final ref = '${Quran.surahs[s - 1].name} ${n(from)}${to > from ? '-${n(to)}' : ''}';
            return Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => openReader(context, surah: s, ayah: from),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(ayahs.map((a) => a.text).join(' ۝ '),
                        textDirection: TextDirection.rtl, style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 20, height: 2.05)),
                    const SizedBox(height: 6),
                    Text(ref, style: TextStyle(color: context.gold, fontSize: 13)),
                  ]),
                ),
              ),
            );
          },
        ),
      );
}
