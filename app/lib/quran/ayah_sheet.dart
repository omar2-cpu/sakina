import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../core/l10n.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import 'audio.dart';
import 'data.dart';

/// قائمة أوامر الآية: استماع، تفسير، علامة، تحفيظ، نسخ، مشاركة
void showAyahSheet(BuildContext context, Ayah a) {
  final s = Quran.surahs[a.s - 1];
  final ref = '${settings.isAr ? 'سورة' : 'Surah'} ${s.name} — ${t('ayah')} ${n(a.n)}';
  sheet(
    context,
    Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(ref, textAlign: TextAlign.center, style: TextStyle(color: context.cs.primary, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(a.text,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 20, height: 1.9)),
        const SizedBox(height: 12),
        Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
          _btn(context, Icons.play_arrow, t('play'), () {
            Navigator.pop(context);
            QuranAudio.play(s.ayahs.sublist(a.n - 1));
          }),
          _btn(context, Icons.menu_book_outlined, t('tafsir'), () {
            Navigator.pop(context);
            sheet(context, TafsirView(a));
          }),
          _btn(context, Icons.bookmark_outline, t('bookmark'), () {
            Navigator.pop(context);
            _bookmarkDialog(context, a);
          }),
          _btn(context, Icons.repeat, t('memorize'), () {
            Navigator.pop(context);
            sheet(context, MemorizeSheet(a));
          }),
          _btn(context, Icons.copy, t('copy'), () {
            Clipboard.setData(ClipboardData(text: '${a.text}\n[$ref]'));
            Navigator.pop(context);
            toast(context, settings.isAr ? 'تم النسخ' : 'Copied');
          }),
          _btn(context, Icons.share_outlined, t('share'), () {
            Navigator.pop(context);
            SharePlus.instance.share(ShareParams(text: '${a.text}\n[$ref]'));
          }),
        ]),
      ]),
    ),
  );
}

Widget _btn(BuildContext c, IconData i, String label, VoidCallback onTap) => SizedBox(
      width: 100,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        child: Column(children: [Icon(i), const SizedBox(height: 4), Text(label, style: const TextStyle(fontSize: 12))]),
      ),
    );

Future<void> _bookmarkDialog(BuildContext context, Ayah a) async {
  final existing = Bookmarks.of(a.s, a.n);
  var color = existing?.color ?? bookmarkColors.first;
  final note = TextEditingController(text: existing?.note ?? '');
  await showDialog(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => AlertDialog(
        title: Text(t('bookmark')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Wrap(spacing: 10, children: [
            for (final col in bookmarkColors)
              GestureDetector(
                onTap: () => set(() => color = col),
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: Color(col),
                  child: color == col ? const Icon(Icons.check, color: Colors.white, size: 18) : null,
                ),
              ),
          ]),
          const SizedBox(height: 12),
          TextField(controller: note, decoration: InputDecoration(hintText: settings.isAr ? 'ملاحظة (اختياري)' : 'Note (optional)')),
        ]),
        actions: [
          if (existing != null)
            TextButton(
                onPressed: () {
                  Bookmarks.remove(a.s, a.n);
                  Navigator.pop(c);
                },
                child: Text(settings.isAr ? 'حذف' : 'Delete')),
          TextButton(onPressed: () => Navigator.pop(c), child: Text(t('cancel'))),
          FilledButton(
              onPressed: () {
                Bookmarks.save(Bookmark(a.s, a.n, color, note.text, DateTime.now().millisecondsSinceEpoch));
                Navigator.pop(c);
              },
              child: Text(t('save'))),
        ],
      ),
    ),
  );
}

class TafsirView extends StatefulWidget {
  final Ayah a;
  const TafsirView(this.a, {super.key});
  @override
  State<TafsirView> createState() => _TafsirViewState();
}

class _TafsirViewState extends State<TafsirView> {
  late String src = settings['tafsir'] as String;
  late Future<String> future = Tafsir.get(src, widget.a);

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (_, sc) => ListView(controller: sc, padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
          SizedBox(
            height: 40,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final x in tafsirs)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: ChoiceChip(
                    label: Text(settings.isAr ? x.ar : x.en),
                    selected: src == x.id,
                    onSelected: (_) => setState(() {
                      src = x.id;
                      settings.set('tafsir', x.id);
                      future = Tafsir.get(src, widget.a);
                    }),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 12),
          Text(widget.a.text, textDirection: TextDirection.rtl, style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 22, height: 2)),
          const Divider(height: 24),
          FutureBuilder<String>(
            future: future,
            builder: (_, snap) {
              if (snap.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
              if (snap.hasError) {
                return Text(settings.isAr ? 'تعذّر التحميل — هذا التفسير يحتاج إنترنت أول مرة.' : 'Could not load — this tafsir needs internet the first time.');
              }
              return SelectableText(snap.data!, textDirection: TextDirection.rtl, style: const TextStyle(fontFamily: 'Amiri', fontSize: 18, height: 1.9));
            },
          ),
        ]),
      );
}

/// إعداد التحفيظ: من آية لآية، عدد التكرار، وتكرار المقطع
class MemorizeSheet extends StatefulWidget {
  final Ayah a;
  const MemorizeSheet(this.a, {super.key});
  @override
  State<MemorizeSheet> createState() => _MemorizeSheetState();
}

class _MemorizeSheetState extends State<MemorizeSheet> {
  late int from = widget.a.n, to = widget.a.n;
  int repeat = 3;
  bool loop = true;

  @override
  Widget build(BuildContext context) {
    final s = Quran.surahs[widget.a.s - 1];
    final count = s.ayahs.length;
    Widget stepper(String label, int v, int min, int max, ValueChanged<int> on) => ListTile(
          title: Text(label),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(onPressed: v > min ? () => on(v - 1) : null, icon: const Icon(Icons.remove_circle_outline)),
            SizedBox(width: 36, child: Center(child: Text(n(v), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)))),
            IconButton(onPressed: v < max ? () => on(v + 1) : null, icon: const Icon(Icons.add_circle_outline)),
          ]),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('${t('memorize')} — ${s.name}', style: TextStyle(fontWeight: FontWeight.w700, color: context.cs.primary)),
        stepper(settings.isAr ? 'من آية' : 'From ayah', from, 1, count, (v) => setState(() {
              from = v;
              if (to < from) to = from;
            })),
        stepper(settings.isAr ? 'إلى آية' : 'To ayah', to, from, count, (v) => setState(() => to = v)),
        stepper(t('repeat'), repeat, 1, 20, (v) => setState(() => repeat = v)),
        SwitchListTile(
            title: Text(settings.isAr ? 'إعادة المقطع كله باستمرار' : 'Loop the whole range'), value: loop, onChanged: (v) => setState(() => loop = v)),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: () {
            Navigator.pop(context);
            QuranAudio.play(s.ayahs.sublist(from - 1, to), repeat: repeat, loop: loop);
          },
          icon: const Icon(Icons.play_arrow),
          label: Text(settings.isAr ? 'ابدأ التحفيظ' : 'Start'),
        ),
        const SizedBox(height: 6),
        Text(settings.isAr ? 'نصيحة: اختر «الحصري (المعلّم)» من الإعدادات للتحفيظ، واستخدم زر الإخفاء أعلى الشاشة للتسميع.' : 'Tip: use the "Teacher mode" reciter and the 👁 button to hide verses.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: context.cs.onSurfaceVariant)),
      ]),
    );
  }
}
