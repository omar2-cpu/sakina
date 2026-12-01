import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:path_provider/path_provider.dart';

import '../core/settings.dart';
import 'data.dart';

class Reciter {
  final String id, ar, en;
  const Reciter(this.id, this.ar, this.en);
}

const reciters = [
  Reciter('Alafasy_128kbps', 'مشاري العفاسي', 'Mishary Alafasy'),
  Reciter('Abdul_Basit_Murattal_192kbps', 'عبد الباسط عبد الصمد (مرتل)', 'Abdul Basit (Murattal)'),
  Reciter('Abdul_Basit_Mujawwad_128kbps', 'عبد الباسط عبد الصمد (مجود)', 'Abdul Basit (Mujawwad)'),
  Reciter('Husary_128kbps', 'محمود خليل الحصري', 'Mahmoud Al-Husary'),
  Reciter('Husary_Muallim_128kbps', 'الحصري (المعلّم — للتحفيظ)', 'Al-Husary (Teacher mode)'),
  Reciter('Minshawy_Murattal_128kbps', 'محمد صديق المنشاوي (مرتل)', 'Al-Minshawi (Murattal)'),
  Reciter('Minshawy_Mujawwad_192kbps', 'محمد صديق المنشاوي (مجود)', 'Al-Minshawi (Mujawwad)'),
  Reciter('MaherAlMuaiqly128kbps', 'ماهر المعيقلي', 'Maher Al-Muaiqly'),
  Reciter('Abdurrahmaan_As-Sudais_192kbps', 'عبد الرحمن السديس', 'Abdurrahman As-Sudais'),
  Reciter('Saood_ash-Shuraym_128kbps', 'سعود الشريم', 'Saud Ash-Shuraym'),
  Reciter('Yasser_Ad-Dussary_128kbps', 'ياسر الدوسري', 'Yasser Ad-Dossary'),
  Reciter('Ahmed_ibn_Ali_al-Ajamy_128kbps_ketaballah.net', 'أحمد العجمي', 'Ahmed Al-Ajamy'),
  Reciter('Abu_Bakr_Ash-Shaatree_128kbps', 'أبو بكر الشاطري', 'Abu Bakr Ash-Shatri'),
  Reciter('Nasser_Alqatami_128kbps', 'ناصر القطامي', 'Nasser Al-Qatami'),
  Reciter('Muhammad_Jibreel_128kbps', 'محمد جبريل', 'Muhammad Jibreel'),
  Reciter('Hudhaify_128kbps', 'علي الحذيفي', 'Ali Al-Hudhaifi'),
  Reciter('Muhammad_Ayyoub_128kbps', 'محمد أيوب', 'Muhammad Ayyub'),
  Reciter('Ghamadi_40kbps', 'سعد الغامدي', 'Saad Al-Ghamdi'),
];

/// تشغيل التلاوة آية آية: تمييز الآية الجارية، تكرار للتحفيظ، وتحميل للاستماع بدون نت.
class QuranAudio {
  static final player = AudioPlayer();
  static final current = ValueNotifier<Ayah?>(null);
  static final playing = ValueNotifier<bool>(false);
  static List<Ayah> _queue = [];
  static bool _continuous = false; // يكمّل للسورة اللي بعدها لما السورة تخلص
  static StreamSubscription? _sub;
  static Directory? _dir;

  static String get reciter => settings['reciter'] as String;
  static String _file(Ayah a) => '${a.s.toString().padLeft(3, '0')}${a.n.toString().padLeft(3, '0')}.mp3';
  static String url(Ayah a, [String? r]) => 'https://everyayah.com/data/${r ?? reciter}/${_file(a)}';

  static Future<Directory> _base() async =>
      _dir ??= Directory('${(await getApplicationSupportDirectory()).path}/audio');

  static Future<File> localFile(Ayah a, [String? r]) async => File('${(await _base()).path}/${r ?? reciter}/${_file(a)}');

  static Future<void> _init() async {
    if (_sub != null) return;
    _sub = player.currentIndexStream.listen((i) {
      if (i != null && i < _queue.length) current.value = _queue[i];
    });
    player.playerStateStream.listen((s) {
      playing.value = s.playing && s.processingState != ProcessingState.completed;
      if (s.processingState == ProcessingState.completed) {
        final last = _queue.isEmpty ? null : _queue.last;
        // التلاوة العادية بتكمّل للسورة اللي بعدها لوحدها
        if (_continuous && last != null && last.s < 114 && last.n == Quran.surahs[last.s - 1].ayahs.length) {
          play(Quran.surahs[last.s].ayahs);
        } else {
          current.value = null;
        }
      }
    });
  }

  /// يشغّل من آية لآية، كل آية تتكرر [repeat] مرة، ولو [loop] يعيد المقطع كله
  static Future<void> play(List<Ayah> ayahs, {int? repeat, bool loop = false}) async {
    await _init();
    _continuous = repeat == null && !loop;
    repeat ??= (settings['repeat'] as num).toInt();
    final r = reciters.firstWhere((x) => x.id == reciter, orElse: () => reciters.first);
    _queue = [for (final a in ayahs) for (var i = 0; i < repeat; i++) a];
    final sources = <AudioSource>[];
    for (final a in _queue) {
      final f = await localFile(a);
      // بيانات بتظهر في شاشة القفل والإشعار والسماعة البلوتوث
      final tag = MediaItem(
        id: '${a.key}#${sources.length}',
        title: 'سورة ${Quran.surahs[a.s - 1].name} — آية ${a.n}',
        artist: settings.isAr ? r.ar : r.en,
        album: 'سكينة',
      );
      sources.add(await f.exists() ? AudioSource.file(f.path, tag: tag) : AudioSource.uri(Uri.parse(url(a)), tag: tag));
    }
    await player.setLoopMode(loop ? LoopMode.all : LoopMode.off);
    await player.setAudioSources(sources, initialIndex: 0);
    current.value = _queue.first;
    unawaited(player.play());
  }

  static Future<void> toggle() async => player.playing ? player.pause() : player.play();
  static Future<void> stop() async {
    await player.stop();
    current.value = null;
  }

  static Future<bool> isDownloaded(Surah s, [String? r]) async =>
      (await localFile(s.ayahs.last, r)).exists();

  /// تحميل سورة كاملة للقارئ الحالي
  static Future<void> downloadSurah(Surah s, void Function(double) progress) async {
    final client = http.Client();
    try {
      for (var i = 0; i < s.ayahs.length; i++) {
        final a = s.ayahs[i];
        final f = await localFile(a);
        if (!await f.exists()) {
          final r = await client.get(Uri.parse(url(a)));
          if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
          await f.parent.create(recursive: true);
          await f.writeAsBytes(r.bodyBytes);
        }
        progress((i + 1) / s.ayahs.length);
      }
    } finally {
      client.close();
    }
  }
}
