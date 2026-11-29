import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n.dart';
import '../core/settings.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';

class ZikrCat {
  final int id;
  final String title;
  final List<(String, int)> items;
  const ZikrCat(this.id, this.title, this.items);
}

class Hisn {
  static List<ZikrCat> cats = [];
  static Future<void> load() async {
    if (cats.isNotEmpty) return;
    final raw = jsonDecode(await rootBundle.loadString('assets/data/hisn.json')) as List;
    cats = [
      for (final c in raw)
        ZikrCat(c['id'], c['t'], [for (final z in c['z'] as List) (z[0] as String, (z[1] as num).toInt().clamp(1, 1000))])
    ];
  }

  static ZikrCat byId(int id) => cats.firstWhere((c) => c.id == id);
}

/// عدّاد الأذكار، بيتصفّر لوحده كل يوم
class AzkarProgress {
  static String get _day {
    final d = DateTime.now();
    return '${d.year}-${d.month}-${d.day}';
  }

  static Map<String, dynamic> _get() {
    final p = Store.get<Map<String, dynamic>>('azkarProgress', {});
    return p['day'] == _day ? p : {'day': _day};
  }

  static int count(String cat, int i) => (((_get()[cat] as Map?)?['$i']) as num?)?.toInt() ?? 0;
  static void inc(String cat, int i) {
    final p = _get();
    final m = Map<String, dynamic>.from((p[cat] as Map?) ?? {});
    m['$i'] = ((m['$i'] as num?) ?? 0) + 1;
    p[cat] = m;
    Store.set('azkarProgress', p);
  }

  static void reset(String cat) {
    final p = _get()..remove(cat);
    Store.set('azkarProgress', p);
  }
}

class AzkarScreen extends StatefulWidget {
  const AzkarScreen({super.key});
  @override
  State<AzkarScreen> createState() => _AzkarScreenState();
}

class _AzkarScreenState extends State<AzkarScreen> {
  late String sel = () {
    final h = DateTime.now().hour;
    return h >= 21 || h < 3 ? 'sleep' : 'morning';
  }();

  @override
  Widget build(BuildContext context) {
    if (Hisn.cats.isEmpty) return const Center(child: CircularProgressIndicator());
    final tabs = {
      'morning': settings.isAr ? 'الصباح والمساء' : 'Morning & Evening',
      'prayer': settings.isAr ? 'بعد الصلاة' : 'After prayer',
      'sleep': settings.isAr ? 'النوم' : 'Sleep',
      'wake': settings.isAr ? 'الاستيقاظ' : 'Waking up',
      'tasbih': t('tasbih'),
      'custom': t('customAzkar'),
      'hisn': t('hisn'),
    };
    final ids = {'morning': 27, 'prayer': 25, 'sleep': 28, 'wake': 1};
    Widget body;
    if (ids.containsKey(sel)) {
      body = ZikrList(key: ValueKey(sel), cat: Hisn.byId(ids[sel]!));
    } else if (sel == 'tasbih') {
      body = const Tasbih();
    } else if (sel == 'custom') {
      body = const CustomAzkar();
    } else {
      body = const HisnIndex();
    }
    return Column(children: [
      SizedBox(
        height: 46,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
          for (final e in tabs.entries)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: ChoiceChip(label: Text(e.value), selected: sel == e.key, onSelected: (_) => setState(() => sel = e.key)),
            ),
        ]),
      ),
      Expanded(child: body),
    ]);
  }
}

/// قائمة أذكار بعدّادات
class ZikrList extends StatefulWidget {
  final ZikrCat cat;
  final bool standalone;
  const ZikrList({super.key, required this.cat, this.standalone = false});
  @override
  State<ZikrList> createState() => _ZikrListState();
}

class _ZikrListState extends State<ZikrList> {
  String get key => 'h${widget.cat.id}';

  @override
  Widget build(BuildContext context) {
    final items = widget.cat.items;
    final done = [for (var i = 0; i < items.length; i++) AzkarProgress.count(key, i) >= items[i].$2].where((x) => x).length;
    final cs = context.cs;
    final list = ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      Row(children: [
        Expanded(child: LinearProgressIndicator(value: items.isEmpty ? 0 : done / items.length, minHeight: 6, borderRadius: BorderRadius.circular(9))),
        const SizedBox(width: 10),
        Text('${n(done)} / ${n(items.length)}', style: TextStyle(color: cs.onSurfaceVariant)),
      ]),
      const SizedBox(height: 10),
      for (var i = 0; i < items.length; i++) ...[
        _card(i, items[i].$1, items[i].$2),
        const SizedBox(height: 10),
      ],
      OutlinedButton.icon(
        onPressed: () => setState(() => AzkarProgress.reset(key)),
        icon: const Icon(Icons.restart_alt),
        label: Text(t('reset')),
      ),
    ]);
    return widget.standalone ? Scaffold(appBar: AppBar(title: Text(widget.cat.title)), body: list) : list;
  }

  Widget _card(int i, String text, int target) {
    final c = AzkarProgress.count(key, i);
    final fin = c >= target;
    final cs = context.cs;
    return Opacity(
      opacity: fin ? 0.55 : 1,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: fin
              ? null
              : () {
                  AzkarProgress.inc(key, i);
                  c + 1 >= target ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
                  setState(() {});
                },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(text, style: const TextStyle(fontFamily: 'Amiri', fontSize: 20, height: 1.95), textDirection: TextDirection.rtl),
              const SizedBox(height: 10),
              Row(children: [
                IconButton(
                  icon: const Icon(Icons.copy, size: 18),
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: text));
                    toast(context, settings.isAr ? 'تم النسخ' : 'Copied');
                  },
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(color: fin ? cs.primary : cs.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(99)),
                  child: Text(fin ? '✓' : n(target - c),
                      style: TextStyle(color: fin ? cs.onPrimary : cs.primary, fontWeight: FontWeight.w700, fontSize: 16)),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

/// فهرس حصن المسلم كامل مع بحث
class HisnIndex extends StatefulWidget {
  const HisnIndex({super.key});
  @override
  State<HisnIndex> createState() => _HisnIndexState();
}

class _HisnIndexState extends State<HisnIndex> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final list = Hisn.cats.where((c) => q.isEmpty || c.title.contains(q)).toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        child: TextField(
          onChanged: (v) => setState(() => q = v.trim()),
          decoration: InputDecoration(
            hintText: settings.isAr ? 'ابحث: السفر، المطر، الكرب…' : 'Search…',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          ),
        ),
      ),
      Expanded(
        child: ListView.builder(
          itemCount: list.length,
          itemBuilder: (_, i) => ListTile(
            leading: StarNumber(n(i + 1), size: 34),
            title: Text(list[i].title),
            subtitle: Text('${n(list[i].items.length)} ${settings.isAr ? 'ذكر' : 'items'}', style: const TextStyle(fontSize: 12)),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ZikrList(cat: list[i], standalone: true))),
          ),
        ),
      ),
    ]);
  }
}

// ===================== السبحة =====================
const tasbihPhrases = [
  'سُبْحَانَ اللَّهِ',
  'الْحَمْدُ لِلَّهِ',
  'اللَّهُ أَكْبَرُ',
  'لَا إِلَٰهَ إِلَّا اللَّهُ',
  'أَسْتَغْفِرُ اللَّهَ',
  'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
  'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
  'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
];

class Tasbih extends StatefulWidget {
  const Tasbih({super.key});
  @override
  State<Tasbih> createState() => _TasbihState();
}

class _TasbihState extends State<Tasbih> {
  late Map<String, dynamic> d = Store.get<Map<String, dynamic>>('tasbih', {'phrase': 0, 'count': 0, 'target': 33, 'totals': {}});

  List<String> get phrases => [...tasbihPhrases, for (final c in Store.get<List>('customAzkar', [])) (c as Map)['t'] as String];

  void _save() => Store.set('tasbih', d);

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final ps = phrases;
    final pi = ((d['phrase'] as num).toInt()).clamp(0, ps.length - 1);
    final count = (d['count'] as num).toInt();
    final target = (d['target'] as num).toInt();
    final totals = Map<String, dynamic>.from(d['totals'] as Map);
    return ListView(padding: const EdgeInsets.all(16), children: [
      DropdownButtonFormField<int>(
        initialValue: pi,
        isExpanded: true,
        decoration: InputDecoration(filled: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
        items: [for (var i = 0; i < ps.length; i++) DropdownMenuItem(value: i, child: Text(ps[i], overflow: TextOverflow.ellipsis))],
        onChanged: (v) => setState(() {
          d['phrase'] = v;
          d['count'] = 0;
          _save();
        }),
      ),
      const SizedBox(height: 16),
      Text(ps[pi], textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Amiri', fontSize: 26, fontWeight: FontWeight.w700)),
      const SizedBox(height: 16),
      Center(
        child: GestureDetector(
          onTap: () {
            final c = count + 1;
            totals[ps[pi]] = ((totals[ps[pi]] as num?) ?? 0) + 1;
            d['totals'] = totals;
            if (target > 0 && c % target == 0) {
              HapticFeedback.heavyImpact();
            } else {
              HapticFeedback.selectionClick();
            }
            setState(() => d['count'] = c);
            _save();
          },
          child: Container(
            width: 210,
            height: 210,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [Color.lerp(cs.primary, Colors.white, 0.15)!, cs.primary]),
              boxShadow: [BoxShadow(color: cs.primary.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 8))],
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(n(count), style: TextStyle(color: cs.onPrimary, fontSize: 56, fontWeight: FontWeight.w700)),
              if (target > 0) Text('${n(count % target)} / ${n(target)}', style: TextStyle(color: cs.onPrimary.withValues(alpha: 0.8))),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 16),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (final x in [33, 100, 0])
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ChoiceChip(
              label: Text(x == 0 ? (settings.isAr ? 'مفتوح' : 'Open') : n(x)),
              selected: target == x,
              onSelected: (_) => setState(() {
                d['target'] = x;
                _save();
              }),
            ),
          ),
        const SizedBox(width: 8),
        IconButton.filledTonal(
            onPressed: () => setState(() {
                  d['count'] = 0;
                  _save();
                }),
            icon: const Icon(Icons.restart_alt)),
      ]),
      const SizedBox(height: 12),
      Center(
        child: Text('${settings.isAr ? 'الإجمالي لهذا الذكر' : 'All-time total'}: ${n(totals[ps[pi]] ?? 0)}',
            style: TextStyle(color: cs.onSurfaceVariant)),
      ),
    ]);
  }
}

// ===================== أذكاري =====================
class CustomAzkar extends StatefulWidget {
  const CustomAzkar({super.key});
  @override
  State<CustomAzkar> createState() => _CustomAzkarState();
}

class _CustomAzkarState extends State<CustomAzkar> {
  List get items => Store.get<List>('customAzkar', []);

  Future<void> _add() async {
    final text = TextEditingController(), count = TextEditingController(text: '1');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t('add')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: text, maxLines: 3, decoration: InputDecoration(hintText: settings.isAr ? 'نص الذكر' : 'Dhikr text')),
          TextField(controller: count, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: settings.isAr ? 'عدد المرات' : 'Times')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t('save'))),
        ],
      ),
    );
    if (ok != true || text.text.trim().isEmpty) return;
    await Store.set('customAzkar', [...items, {'t': text.text.trim(), 'n': int.tryParse(count.text) ?? 1}]);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final list = items;
    final cat = ZikrCat(-1, t('customAzkar'), [for (final m in list) ((m as Map)['t'] as String, (m['n'] as num).toInt())]);
    return Column(children: [
      Expanded(
        child: list.isEmpty
            ? Center(
                child: Text(settings.isAr ? 'أضف أذكارك الخاصة وعددها' : 'Add your own adhkar',
                    style: TextStyle(color: context.cs.onSurfaceVariant)))
            : ZikrList(key: ValueKey(list.length), cat: cat),
      ),
      Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Expanded(child: FilledButton.icon(onPressed: _add, icon: const Icon(Icons.add), label: Text(t('add')))),
          if (list.isNotEmpty) ...[
            const SizedBox(width: 8),
            IconButton.outlined(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: settings.isAr ? 'حذف آخر ذكر' : 'Delete last',
              onPressed: () async {
                await Store.set('customAzkar', list.sublist(0, list.length - 1));
                setState(() {});
              },
            ),
          ],
        ]),
      ),
    ]);
  }
}
