import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/l10n.dart';
import '../core/settings.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../prayer/scheduler.dart';

/// سجل الصلوات + عدّاد القضاء. بدون نقاط ولا ضغط — مجرد متابعة شخصية.
class PrayerLog {
  static Timer? _sync;
  static String _key(DateTime d) => '${d.year}-${d.month}-${d.day}';
  static Map<String, dynamic> get _all => Store.get<Map<String, dynamic>>('prayerLog', {});

  static bool isDone(DateTime d, String p) => ((_all[_key(d)] as List?) ?? const []).contains(p);

  static void toggle(DateTime d, String p) {
    final all = _all;
    final list = List<String>.from((all[_key(d)] as List?) ?? const []);
    list.contains(p) ? list.remove(p) : list.add(p);
    all[_key(d)] = list;
    Store.set('prayerLog', all);
    // علامة ✓ في الـ Widget الكبير تتحدّث (بعد ثانيتين عشان الضغطات المتتالية)
    _sync?.cancel();
    _sync = Timer(const Duration(seconds: 2), Scheduler.rescheduleAll);
  }

  static int countDay(DateTime d) => ((_all[_key(d)] as List?) ?? const []).length;
}

class PrayerLogScreen extends StatefulWidget {
  const PrayerLogScreen({super.key});
  @override
  State<PrayerLogScreen> createState() => _PrayerLogScreenState();
}

class _PrayerLogScreenState extends State<PrayerLogScreen> {
  Map<String, dynamic> qada = Store.get<Map<String, dynamic>>('qada', {});

  void _qada(String p, int delta) {
    final v = ((qada[p] ?? 0) as num).toInt() + delta;
    setState(() => qada[p] = v < 0 ? 0 : v);
    Store.set('qada', qada);
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final days = [for (var i = 0; i < 14; i++) today.subtract(Duration(days: i))];
    final cs = context.cs;
    return Scaffold(
      appBar: AppBar(title: Text(t('prayerLog'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Row(children: [
                const SizedBox(width: 72),
                for (final p in prayerKeys)
                  Expanded(child: Center(child: Text(prayerName(p), style: const TextStyle(fontSize: 12)))),
              ]),
              for (final d in days)
                Row(children: [
                  SizedBox(
                      width: 72,
                      child: Text(d == today ? t('today') : n('${d.day}/${d.month}'),
                          style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13))),
                  for (final p in prayerKeys)
                    Expanded(
                      child: IconButton(
                        icon: Icon(PrayerLog.isDone(d, p) ? Icons.check_circle : Icons.radio_button_unchecked,
                            color: PrayerLog.isDone(d, p) ? cs.primary : cs.outlineVariant),
                        onPressed: () => setState(() => PrayerLog.toggle(d, p)),
                      ),
                    ),
                ]),
            ]),
          ),
        ),
        SectionTitle(t('qada')),
        Group([
          for (final p in prayerKeys)
            ListTile(
              title: Text(prayerName(p)),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: () => _qada(p, -1)),
                SizedBox(width: 40, child: Center(child: Text(n(qada[p] ?? 0), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)))),
                IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () => _qada(p, 1)),
              ]),
            ),
        ]),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
              settings.isAr
                  ? 'سجّل عدد الصلوات الفائتة، وكل ما تقضي صلاة انقص واحدة. البيانات على جهازك فقط.'
                  : 'Track missed prayers and decrease as you make them up. Data stays on your device.',
              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5)),
        ),
      ]),
    );
  }
}
