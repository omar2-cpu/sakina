import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../core/store.dart';

class Ayah {
  final int s, n, page, juz, hq;
  final String text, qpc;
  final bool sajda;
  const Ayah(this.s, this.n, this.text, this.qpc, this.page, this.juz, this.hq, this.sajda);
  String get key => '$s:$n';
}

class Surah {
  final int n;
  final String name, en, type;
  final List<Ayah> ayahs;
  const Surah(this.n, this.name, this.en, this.type, this.ayahs);
  int get startPage => ayahs.first.page;
}

/// بيانات المصحف كاملة جوه التطبيق (أوفلاين من أول تشغيل)
class Quran {
  static late List<Surah> surahs;
  static late Map<int, List<Ayah>> pages; // 1..604
  static late List<Ayah> juzStarts; // 30
  static late List<Ayah> hizbQuarterStarts; // 240
  static List<String>? _normalized;
  static bool loaded = false;

  static Future<void> load() async {
    if (loaded) return;
    final raw = await rootBundle.loadString('assets/data/quran.json');
    surahs = await compute(_parse, raw);
    pages = {};
    juzStarts = [];
    hizbQuarterStarts = [];
    var lastJuz = 0, lastHq = 0;
    for (final s in surahs) {
      for (final a in s.ayahs) {
        (pages[a.page] ??= []).add(a);
        if (a.juz != lastJuz) juzStarts.add(a);
        if (a.hq != lastHq) hizbQuarterStarts.add(a);
        lastJuz = a.juz;
        lastHq = a.hq;
      }
    }
    loaded = true;
  }

  static List<Surah> _parse(String raw) => [
        for (final s in jsonDecode(raw) as List)
          Surah(s['n'], s['name'], s['en'], s['type'], [
            for (var i = 0; i < (s['a'] as List).length; i++)
              () {
                final a = s['a'][i] as List;
                return Ayah(s['n'], i + 1, a[0], a[1], a[2], a[3], a[4], a[5] == 1);
              }()
          ])
      ];

  static Ayah ayah(int s, int n) => surahs[s - 1].ayahs[n - 1];

  /// إزالة التشكيل وتوحيد الحروف للبحث
  static String normalize(String s) => s
      .replaceAll(RegExp('[ؐ-ًؚ-ٰٟۖ-ۭـ]'), '')
      .replaceAll(RegExp('[ٱأإآ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي');

  static List<Ayah> search(String q, {int limit = 200}) {
    final nq = normalize(q.trim());
    if (nq.length < 2) return [];
    _normalized ??= [for (final s in surahs) for (final a in s.ayahs) normalize(a.text)];
    final out = <Ayah>[];
    var i = 0;
    for (final s in surahs) {
      for (final a in s.ayahs) {
        if (_normalized![i++].contains(nq)) {
          out.add(a);
          if (out.length >= limit) return out;
        }
      }
    }
    return out;
  }
}

// ===================== التفسير =====================
class TafsirSource {
  final String id, ar, en;
  final int? apiId; // null = مدمج في التطبيق
  const TafsirSource(this.id, this.ar, this.en, [this.apiId]);
}

const tafsirs = [
  TafsirSource('muyassar', 'التفسير الميسّر', 'Al-Muyassar'),
  TafsirSource('jalalayn', 'تفسير الجلالين', 'Al-Jalalayn'),
  TafsirSource('saadi', 'تفسير السعدي (إنترنت)', "As-Sa'di (online)", 91),
  TafsirSource('ibnkathir', 'تفسير ابن كثير (إنترنت)', 'Ibn Kathir (online)', 14),
  TafsirSource('baghawi', 'تفسير البغوي (إنترنت)', 'Al-Baghawi (online)', 94),
  TafsirSource('qurtubi', 'تفسير القرطبي (إنترنت)', 'Al-Qurtubi (online)', 90),
  TafsirSource('tabari', 'تفسير الطبري (إنترنت)', 'At-Tabari (online)', 15),
];

class Tafsir {
  static final Map<String, List> _local = {};

  static Future<String> get(String id, Ayah a) async {
    final src = tafsirs.firstWhere((x) => x.id == id, orElse: () => tafsirs.first);
    if (src.apiId == null) {
      _local[id] ??= jsonDecode(await rootBundle.loadString('assets/data/tafsir_$id.json')) as List;
      return (_local[id]![a.s - 1] as List)[a.n - 1] as String;
    }
    final cacheKey = 'tafsir_${src.id}_${a.key}';
    final cached = Store.get<String?>(cacheKey, null);
    if (cached != null) return cached;
    final r = await http.get(Uri.parse('https://api.quran.com/api/v4/tafsirs/${src.apiId}/by_ayah/${a.key}'));
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
    final html = (jsonDecode(r.body)['tafsir']['text'] as String);
    final text = html
        .replaceAll(RegExp(r'<br\s*/?>|</p>|</h\d>'), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
    await Store.set(cacheKey, text);
    return text;
  }
}

// ===================== العلامات وآخر قراءة =====================
class Bookmark {
  final int s, n, color;
  final String note;
  final int time;
  Bookmark(this.s, this.n, this.color, this.note, this.time);
  Map<String, Object> toJson() => {'s': s, 'n': n, 'c': color, 'note': note, 't': time};
  static Bookmark fromJson(Map m) => Bookmark(m['s'], m['n'], m['c'], m['note'] ?? '', m['t'] ?? 0);
}

const bookmarkColors = [0xFFB8893B, 0xFF2E7D5B, 0xFF2C5D8A, 0xFFB03A48, 0xFF6A4C93];

class Bookmarks {
  static final ValueNotifier<int> changes = ValueNotifier(0);
  static List<Bookmark> all() => [for (final m in Store.get<List>('bookmarks', [])) Bookmark.fromJson(m as Map)];
  static Bookmark? of(int s, int n) {
    for (final b in all()) {
      if (b.s == s && b.n == n) return b;
    }
    return null;
  }

  static Future<void> save(Bookmark b) async {
    final list = all()..removeWhere((x) => x.s == b.s && x.n == b.n);
    list.insert(0, b);
    await Store.set('bookmarks', [for (final x in list) x.toJson()]);
    changes.value++;
  }

  static Future<void> remove(int s, int n) async {
    await Store.set('bookmarks', [for (final x in all()..removeWhere((x) => x.s == s && x.n == n)) x.toJson()]);
    changes.value++;
  }

  static Map<String, dynamic>? get lastRead => Store.get<Map<String, dynamic>?>('lastRead', null);
  static Future<void> setLastRead(int s, int n, int page) async {
    await Store.set('lastRead', {'s': s, 'n': n, 'p': page});
    changes.value++;
  }
}
