import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import 'ayah_sheet.dart';
import 'audio.dart';
import 'data.dart';
import 'khatma.dart';

const basmala = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';
const basmalaQpc = 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ';

String arDigits(int x) => x.toString().replaceAllMapped(RegExp('[0-9]'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)]);

/// القارئ: وضع الصفحات (٦٠٤ صفحة زي مصحف المدينة) أو وضع التمرير (سورة سورة)
class QuranReader extends StatefulWidget {
  final int? page;
  final int? surah, ayah;
  const QuranReader({super.key, this.page, this.surah, this.ayah});
  @override
  State<QuranReader> createState() => _QuranReaderState();
}

class _QuranReaderState extends State<QuranReader> {
  late PageController pc;
  late int page;
  late int surah;
  int? focusAyah;
  bool hide = false;
  final revealed = <String>{};
  final _recognizers = <String, TapGestureRecognizer>{};
  final _keys = <String, GlobalKey>{};
  final _scroll = ScrollController();

  bool get pageMode => settings['readerMode'] == 'page';

  @override
  void initState() {
    super.initState();
    if (widget.surah != null) {
      final a = Quran.ayah(widget.surah!, widget.ayah ?? 1);
      page = a.page;
      surah = a.s;
      focusAyah = widget.ayah;
    } else {
      page = widget.page ?? 1;
      surah = Quran.pages[page]!.first.s;
    }
    pc = PageController(initialPage: page - 1);
    QuranAudio.current.addListener(_followAudio);
    Bookmarks.changes.addListener(_rebuild);
    _onPage(page);
    if (!pageMode && focusAyah != null) WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToAyah(focusAyah!));
  }

  void _rebuild() => mounted ? setState(() {}) : null;

  void _followAudio() {
    final a = QuranAudio.current.value;
    if (a == null || !mounted) return setState(() {});
    if (pageMode && a.page != page && pc.hasClients) {
      pc.animateToPage(a.page - 1, duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
    } else if (!pageMode) {
      if (a.s != surah) setState(() => surah = a.s);
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToAyah(a.n));
    }
    setState(() {});
  }

  void _scrollToAyah(int n) {
    final ctx = _keys['$surah:$n']?.currentContext;
    if (ctx != null) Scrollable.ensureVisible(ctx, alignment: 0.3, duration: const Duration(milliseconds: 300));
  }

  void _onPage(int p) {
    page = p;
    final first = Quran.pages[p]!.first;
    Bookmarks.setLastRead(first.s, first.n, p);
    Khatma.onPageViewed(p);
  }

  @override
  void dispose() {
    QuranAudio.current.removeListener(_followAudio);
    Bookmarks.changes.removeListener(_rebuild);
    for (final r in _recognizers.values) {
      r.dispose();
    }
    pc.dispose();
    _scroll.dispose();
    super.dispose();
  }

  TapGestureRecognizer _tap(Ayah a) => _recognizers.putIfAbsent(a.key, () => TapGestureRecognizer())
    ..onTap = () {
      if (hide && !revealed.contains(a.key)) {
        setState(() => revealed.add(a.key));
      } else {
        showAyahSheet(context, a);
      }
    };

  bool get qpcFont => settings['quranFont'] == 'KFGQPC';

  TextStyle get _qStyle => TextStyle(
        fontFamily: settings['quranFont'] as String,
        fontSize: (settings['quranSize'] as num).toDouble(),
        height: qpcFont ? 2.0 : 2.15,
        color: context.cs.onSurface,
      );

  /// نص مجموعة آيات كـ RichText مع التمييز والإخفاء
  Widget _ayahsText(List<Ayah> ayahs) {
    final cs = context.cs, playing = QuranAudio.current.value;
    return Text.rich(
      TextSpan(children: [
        for (final a in ayahs) ...() {
          final bm = Bookmarks.of(a.s, a.n);
          final hidden = hide && !revealed.contains(a.key);
          Color? bg;
          if (playing?.key == a.key) {
            bg = cs.primary.withValues(alpha: 0.18);
          } else if (focusAyah == a.n && surah == a.s) {
            bg = context.gold.withValues(alpha: 0.2);
          } else if (bm != null) {
            bg = Color(bm.color).withValues(alpha: 0.16);
          }
          return [
            TextSpan(
              text: qpcFont ? a.qpc : a.text,
              recognizer: _tap(a),
              style: TextStyle(
                backgroundColor: bg,
                color: hidden ? Colors.transparent : null,
                decoration: hidden ? TextDecoration.underline : null,
                decorationColor: cs.outlineVariant,
                decorationThickness: 3,
              ),
            ),
            TextSpan(
              text: qpcFont ? ' ${arDigits(a.n)} ' : ' ﴿${arDigits(a.n)}﴾ ',
              recognizer: _tap(a),
              style: TextStyle(color: context.gold, backgroundColor: bg),
            ),
            if (a.sajda) TextSpan(text: '۩ ', style: TextStyle(color: context.gold)),
          ];
        }(),
      ]),
      style: _qStyle,
      textAlign: TextAlign.justify,
      textDirection: TextDirection.rtl,
    );
  }

  Widget _surahHeader(Surah s) => Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          border: Border.all(color: context.gold, width: 1.4),
          borderRadius: BorderRadius.circular(12),
          color: context.gold.withValues(alpha: 0.07),
        ),
        child: Center(
          child: Text('سُورَةُ ${s.name}',
              style: TextStyle(fontFamily: 'Amiri', fontSize: 22, fontWeight: FontWeight.w700, color: context.cs.primary)),
        ),
      );

  Widget _basmala() => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Center(
            child: Text(qpcFont ? basmalaQpc : basmala,
                style: _qStyle.copyWith(fontSize: (settings['quranSize'] as num) * 0.9))),
      );

  /// يقسم آيات الصفحة لمجموعات: عناوين السور + البسملة + النص
  List<Widget> _blocks(List<Ayah> ayahs) {
    final out = <Widget>[];
    var run = <Ayah>[];
    void flush() {
      if (run.isNotEmpty) out.add(_ayahsText(run));
      run = [];
    }

    for (final a in ayahs) {
      if (a.n == 1) {
        flush();
        out.add(_surahHeader(Quran.surahs[a.s - 1]));
        if (a.s != 1 && a.s != 9) out.add(_basmala());
      }
      run.add(a);
    }
    flush();
    return out;
  }

  Widget _page(int p) {
    final ayahs = Quran.pages[p]!;
    final first = ayahs.first;
    final cs = context.cs;
    final sideStyle = TextStyle(color: cs.onSurfaceVariant, fontSize: 12);
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 4, 10, 4),
      decoration: BoxDecoration(
        color: Color.alphaBlend(context.gold.withValues(alpha: 0.04), cs.surface),
        border: Border.all(color: context.gold.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
          child: Row(children: [
            Text('سُورَةُ ${Quran.surahs[first.s - 1].name}', style: sideStyle.copyWith(fontFamily: 'Amiri', fontSize: 14)),
            const Spacer(),
            Text('${settings.isAr ? 'الجزء' : 'Juz'} ${n(first.juz)}', style: sideStyle),
          ]),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _blocks(ayahs)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(n(p), style: sideStyle.copyWith(color: context.gold, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }

  Widget _scrollView() {
    final s = Quran.surahs[surah - 1];
    for (final a in s.ayahs) {
      _keys.putIfAbsent(a.key, () => GlobalKey());
    }
    return ListView(controller: _scroll, padding: const EdgeInsets.fromLTRB(16, 4, 16, 90), children: [
      _surahHeader(s),
      if (s.n != 1 && s.n != 9) _basmala(),
      // كل آية في عنصر عشان نقدر ننزل لها مباشرة
      Wrap(children: [
        for (final a in s.ayahs) SizedBox(key: _keys[a.key], width: double.infinity, child: _ayahsText([a])),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        if (s.n > 1)
          OutlinedButton.icon(
              onPressed: () => setState(() {
                    surah--;
                    _scroll.jumpTo(0);
                  }),
              icon: const Icon(Icons.chevron_right),
              label: Text(Quran.surahs[s.n - 2].name)),
        const Spacer(),
        if (s.n < 114)
          FilledButton.tonalIcon(
              onPressed: () => setState(() {
                    surah++;
                    _scroll.jumpTo(0);
                    Bookmarks.setLastRead(surah, 1, Quran.surahs[surah - 1].startPage);
                  }),
              icon: const Icon(Icons.chevron_left),
              label: Text(Quran.surahs[s.n].name)),
      ]),
    ]);
  }

  void _playCurrent() {
    if (pageMode) {
      final ayahs = Quran.pages[page]!;
      // من أول الصفحة لآخر السورة
      final s = Quran.surahs[ayahs.first.s - 1];
      QuranAudio.play(s.ayahs.sublist(ayahs.first.n - 1));
    } else {
      QuranAudio.play(Quran.surahs[surah - 1].ayahs);
    }
  }

  Future<void> _goTo() async {
    final ctrl = TextEditingController();
    final p = await showDialog<int>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(settings.isAr ? 'انتقل إلى صفحة' : 'Go to page'),
        content: TextField(controller: ctrl, keyboardType: TextInputType.number, autofocus: true, decoration: const InputDecoration(hintText: '1 - 604')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(c, int.tryParse(ctrl.text)), child: Text(t('done'))),
        ],
      ),
    );
    if (p == null || p < 1 || p > 604) return;
    if (pageMode) {
      pc.jumpToPage(p - 1);
    } else {
      setState(() => surah = Quran.pages[p]!.first.s);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = pageMode ? Quran.surahs[(Quran.pages[page]?.first.s ?? 1) - 1].name : Quran.surahs[surah - 1].name;
    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: t('hideWords'),
            icon: Icon(hide ? Icons.visibility_off : Icons.visibility_outlined),
            onPressed: () => setState(() {
              hide = !hide;
              revealed.clear();
            }),
          ),
          IconButton(tooltip: t('play'), icon: const Icon(Icons.play_circle_outline), onPressed: _playCurrent),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'mode') {
                settings.set('readerMode', pageMode ? 'scroll' : 'page');
                setState(() {
                  if (pageMode) {
                    pc = PageController(initialPage: Quran.surahs[surah - 1].startPage - 1);
                    page = Quran.surahs[surah - 1].startPage;
                  } else {
                    surah = Quran.pages[page]!.first.s;
                  }
                });
              } else if (v == 'goto') {
                _goTo();
              } else if (v == 'bigger' || v == 'smaller') {
                final s = (settings['quranSize'] as num).toDouble() + (v == 'bigger' ? 2 : -2);
                settings.set('quranSize', s.clamp(18, 48));
                setState(() {});
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'mode', child: Text('${t('readerMode')}: ${pageMode ? t('scroll') : t('pages')}')),
              PopupMenuItem(value: 'goto', child: Text(settings.isAr ? 'انتقل إلى صفحة…' : 'Go to page…')),
              PopupMenuItem(value: 'bigger', child: Text(settings.isAr ? 'تكبير الخط' : 'Bigger text')),
              PopupMenuItem(value: 'smaller', child: Text(settings.isAr ? 'تصغير الخط' : 'Smaller text')),
            ],
          ),
        ],
      ),
      body: Column(children: [
        if (hide)
          Container(
            width: double.infinity,
            color: context.gold.withValues(alpha: 0.15),
            padding: const EdgeInsets.all(8),
            child: Text(settings.isAr ? 'وضع التسميع: اضغط على مكان الآية لإظهارها' : 'Self-test mode: tap a verse to reveal it',
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
          ),
        Expanded(
          child: pageMode
              ? PageView.builder(
                  controller: pc,
                  itemCount: 604,
                  onPageChanged: (i) => setState(() {
                    _onPage(i + 1);
                    focusAyah = null;
                  }),
                  itemBuilder: (_, i) => _page(i + 1),
                )
              : _scrollView(),
        ),
        const MiniPlayer(),
      ]),
    );
  }
}

/// شريط التشغيل الصغير
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Ayah?>(
        valueListenable: QuranAudio.current,
        builder: (context, a, _) {
          if (a == null) return const SizedBox.shrink();
          final r = reciters.firstWhere((x) => x.id == QuranAudio.reciter, orElse: () => reciters.first);
          return Material(
            color: context.cs.primaryContainer,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(children: [
                  const Icon(Icons.graphic_eq),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Text('${Quran.surahs[a.s - 1].name} — ${t('ayah')} ${n(a.n)}', style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(settings.isAr ? r.ar : r.en, style: const TextStyle(fontSize: 12)),
                    ]),
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: QuranAudio.playing,
                    builder: (_, p, _) => IconButton(icon: Icon(p ? Icons.pause : Icons.play_arrow), onPressed: QuranAudio.toggle),
                  ),
                  IconButton(icon: const Icon(Icons.stop), onPressed: QuranAudio.stop),
                ]),
              ),
            ),
          );
        },
      );
}

/// يفتح القارئ
void openReader(BuildContext context, {int? page, int? surah, int? ayah}) => Navigator.of(context)
    .push(MaterialPageRoute(builder: (_) => QuranReader(page: page, surah: surah, ayah: ayah)));

/// للاستخدام من أماكن تانية
void showToast(BuildContext c, String m) => toast(c, m);
