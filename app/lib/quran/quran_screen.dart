import 'package:material_ui/material_ui.dart';

import '../core/l10n.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import 'audio.dart';
import 'data.dart';
import 'khatma.dart';
import 'reader.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});
  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  String q = '';
  int tab = 0;
  final _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    Bookmarks.changes.addListener(_r);
  }

  void _r() => mounted ? setState(() {}) : null;

  @override
  void dispose() {
    Bookmarks.changes.removeListener(_r);
    _ctrl.dispose();
    super.dispose();
  }

  String _norm(String s) => Quran.normalize(s).replaceAll('سوره ', '').trim();

  @override
  Widget build(BuildContext context) {
    if (!Quran.loaded) return const Center(child: CircularProgressIndicator());
    final last = Bookmarks.lastRead;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: TextField(
          controller: _ctrl,
          onChanged: (v) => setState(() => q = v),
          onSubmitted: (_) => _fullSearch(),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: settings.isAr ? 'ابحث عن سورة أو كلمة في القرآن…' : 'Search a surah or a word…',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: q.isEmpty
                ? null
                : TextButton(onPressed: _fullSearch, child: Text(settings.isAr ? 'بحث في الآيات' : 'Search verses')),
            filled: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          ),
        ),
      ),
      if (q.isEmpty) ...[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            if (last != null)
              Expanded(
                child: _card(
                  Icons.bookmark,
                  t('continue'),
                  '${Quran.surahs[(last['s'] as int) - 1].name} — ${t('page')} ${n(last['p'])}',
                  () => openReader(context, page: last['p'] as int),
                ),
              ),
            if (last != null) const SizedBox(width: 10),
            Expanded(
              child: _card(
                Icons.event_available,
                t('khatma'),
                Khatma.data == null
                    ? (settings.isAr ? 'ابدأ ختمة جديدة' : 'Start a khatma')
                    : '${n((Khatma.readCount / 604 * 100).round())}٪',
                () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const KhatmaScreen())).then((_) => setState(() {})),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          segments: [
            ButtonSegment(value: 0, label: Text(t('surahs'))),
            ButtonSegment(value: 1, label: Text(t('juz'))),
            ButtonSegment(value: 2, label: Text(t('bookmarks'))),
          ],
          selected: {tab},
          onSelectionChanged: (s) => setState(() => tab = s.first),
          showSelectedIcon: false,
        ),
        const SizedBox(height: 4),
      ],
      Expanded(child: q.isNotEmpty ? _surahList(filter: q) : [_surahList(), _juzList(), _bookmarks()][tab]),
      const MiniPlayer(),
    ]);
  }

  Widget _card(IconData i, String title, String sub, VoidCallback onTap) => Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Icon(i, color: context.gold),
              const SizedBox(width: 8),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: context.cs.onSurfaceVariant)),
                ]),
              ),
            ]),
          ),
        ),
      );

  Widget _surahList({String filter = ''}) {
    final nf = _norm(filter);
    final list = Quran.surahs.where((s) => nf.isEmpty || _norm(s.name).contains(nf) || s.n.toString() == filter.trim() ||
        s.en.toLowerCase().contains(filter.toLowerCase())).toList();
    if (list.isEmpty) {
      return Center(
          child: FilledButton.tonal(
              onPressed: _fullSearch, child: Text(settings.isAr ? 'ابحث عن "$filter" في الآيات' : 'Search "$filter" in verses')));
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: list.length,
      itemBuilder: (_, i) {
        final s = list[i];
        return ListTile(
          leading: StarNumber(n(s.n)),
          title: Text(s.name, style: const TextStyle(fontFamily: 'Amiri', fontSize: 21, fontWeight: FontWeight.w700)),
          subtitle: Text(
              '${s.type == 'M' ? t('meccan') : t('medinan')} · ${n(s.ayahs.length)} ${t('ayah')} · ${t('page')} ${n(s.startPage)}',
              style: TextStyle(fontSize: 12, color: context.cs.onSurfaceVariant)),
          trailing: IconButton(icon: const Icon(Icons.more_vert), onPressed: () => _surahMenu(s)),
          onTap: () => openReader(context, surah: s.n),
        );
      },
    );
  }

  void _surahMenu(Surah s) => sheet(
        context,
        Column(mainAxisSize: MainAxisSize.min, children: [
          Text(s.name, style: const TextStyle(fontFamily: 'Amiri', fontSize: 22, fontWeight: FontWeight.w700)),
          ListTile(
              leading: const Icon(Icons.play_arrow),
              title: Text(t('play')),
              onTap: () {
                Navigator.pop(context);
                QuranAudio.play(s.ayahs);
              }),
          _DownloadTile(s),
          const SizedBox(height: 12),
        ]),
      );

  Widget _juzList() => ListView.builder(
        itemCount: 30,
        itemBuilder: (_, i) {
          final a = Quran.juzStarts[i];
          return ListTile(
            leading: StarNumber(n(i + 1)),
            title: Text(settings.isAr ? 'الجزء ${n(i + 1)}' : 'Juz ${i + 1}', style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('${Quran.surahs[a.s - 1].name} — ${t('ayah')} ${n(a.n)} · ${t('page')} ${n(a.page)}',
                style: TextStyle(fontSize: 12, color: context.cs.onSurfaceVariant)),
            onTap: () => openReader(context, page: a.page),
          );
        },
      );

  Widget _bookmarks() {
    final list = Bookmarks.all();
    if (list.isEmpty) {
      return Center(
          child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(settings.isAr ? 'لا توجد علامات بعد.\nاضغط على أي آية في المصحف واختر "علامة".' : 'No bookmarks yet.\nTap any verse and choose "Bookmark".',
            textAlign: TextAlign.center, style: TextStyle(color: context.cs.onSurfaceVariant)),
      ));
    }
    return ListView(children: [
      for (final b in list)
        ListTile(
          leading: Icon(Icons.bookmark, color: Color(b.color)),
          title: Text('${Quran.surahs[b.s - 1].name} — ${t('ayah')} ${n(b.n)}'),
          subtitle: Text(b.note.isNotEmpty ? b.note : Quran.ayah(b.s, b.n).text, maxLines: 1, overflow: TextOverflow.ellipsis),
          onTap: () => openReader(context, surah: b.s, ayah: b.n),
          trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => Bookmarks.remove(b.s, b.n)),
        ),
    ]);
  }

  void _fullSearch() {
    if (q.trim().length < 2) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => SearchResults(q.trim())));
  }
}

class _DownloadTile extends StatefulWidget {
  final Surah s;
  const _DownloadTile(this.s);
  @override
  State<_DownloadTile> createState() => _DownloadTileState();
}

class _DownloadTileState extends State<_DownloadTile> {
  double? progress;
  bool? done;

  @override
  void initState() {
    super.initState();
    QuranAudio.isDownloaded(widget.s).then((v) => mounted ? setState(() => done = v) : null);
  }

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(done == true ? Icons.download_done : Icons.download_outlined),
        title: Text(done == true ? t('downloaded') : t('download')),
        subtitle: progress != null ? LinearProgressIndicator(value: progress) : null,
        onTap: done == true || progress != null
            ? null
            : () async {
                setState(() => progress = 0);
                try {
                  await QuranAudio.downloadSurah(widget.s, (p) => mounted ? setState(() => progress = p) : null);
                  if (mounted) setState(() => done = true);
                } catch (_) {
                  if (context.mounted) toast(context, settings.isAr ? 'تعذّر التحميل، تأكد من الإنترنت' : 'Download failed');
                }
                if (mounted) setState(() => progress = null);
              },
      );
}

class SearchResults extends StatelessWidget {
  final String q;
  const SearchResults(this.q, {super.key});
  @override
  Widget build(BuildContext context) {
    final res = Quran.search(q);
    return Scaffold(
      appBar: AppBar(title: Text('"$q" — ${n(res.length)}${res.length >= 200 ? '+' : ''}')),
      body: ListView.separated(
        itemCount: res.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (_, i) {
          final a = res[i];
          return ListTile(
            title: Text(a.text, textDirection: TextDirection.rtl, style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 19, height: 1.9)),
            subtitle: Text('${Quran.surahs[a.s - 1].name} — ${t('ayah')} ${n(a.n)}', style: TextStyle(color: context.cs.primary)),
            onTap: () => openReader(context, surah: a.s, ayah: a.n),
          );
        },
      ),
    );
  }
}
