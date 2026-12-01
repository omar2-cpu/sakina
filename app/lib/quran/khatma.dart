import 'package:material_ui/material_ui.dart';

import '../core/l10n.dart';
import '../core/settings.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../prayer/scheduler.dart';
import 'reader.dart';

/// الختمة: تختار المدة والتطبيق يقسم الورد اليومي ويتابع التقدم من الصفحات اللي قريتها.
class Khatma {
  static Map<String, dynamic>? get data => Store.get<Map<String, dynamic>?>('khatma', null);

  static Future<void> start(int days) async {
    final now = DateTime.now();
    await Store.set('khatma', {
      'start': DateTime(now.year, now.month, now.day).millisecondsSinceEpoch,
      'days': days,
      'read': <int>[],
    });
    Scheduler.rescheduleAll();
  }

  static Future<void> stop() async {
    await Store.remove('khatma');
    Scheduler.rescheduleAll();
  }

  static void onPageViewed(int p) {
    final d = data;
    if (d == null) return;
    final read = Set<int>.from((d['read'] as List).cast<int>());
    if (read.add(p)) {
      d['read'] = read.toList();
      Store.set('khatma', d);
    }
  }

  static int get readCount => (data?['read'] as List?)?.length ?? 0;
  static int get daysTotal => (data?['days'] as num?)?.toInt() ?? 30;
  static int get perDay => (604 / daysTotal).ceil();
  static int get dayIndex {
    final s = DateTime.fromMillisecondsSinceEpoch((data!['start'] as num).toInt());
    return DateTime.now().difference(s).inDays;
  }

  /// صفحات ورد اليوم
  static (int, int) get todayRange {
    final from = (dayIndex * perDay + 1).clamp(1, 604);
    return (from, (from + perDay - 1).clamp(1, 604));
  }

  /// أول صفحة لسه ما اتقريتش
  static int get nextUnread {
    final read = Set<int>.from((data?['read'] as List? ?? const []).cast<int>());
    for (var p = 1; p <= 604; p++) {
      if (!read.contains(p)) return p;
    }
    return 604;
  }
}

class KhatmaScreen extends StatefulWidget {
  const KhatmaScreen({super.key});
  @override
  State<KhatmaScreen> createState() => _KhatmaScreenState();
}

class _KhatmaScreenState extends State<KhatmaScreen> {
  int days = 30;

  @override
  Widget build(BuildContext context) {
    final d = Khatma.data;
    final cs = context.cs;
    return Scaffold(
      appBar: AppBar(title: Text(t('khatma'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (d == null) ...[
          Text(settings.isAr ? 'اختر مدة الختمة' : 'Choose your khatma duration', style: context.tt.titleMedium),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final x in [7, 10, 15, 20, 30, 60, 90])
              ChoiceChip(label: Text(settings.isAr ? '${n(x)} يوم' : '$x days'), selected: days == x, onSelected: (_) => setState(() => days = x)),
          ]),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(settings.isAr
                  ? 'وردك اليومي: حوالي ${n((604 / days).ceil())} صفحة (${n((30 / days).toStringAsFixed(1))} جزء تقريبًا)'
                  : 'Daily portion: about ${(604 / days).ceil()} pages'),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
              onPressed: () async {
                await Khatma.start(days);
                setState(() {});
              },
              child: Text(settings.isAr ? 'ابدأ الختمة' : 'Start khatma')),
        ] else ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                SizedBox(
                  width: 150,
                  height: 150,
                  child: Stack(fit: StackFit.expand, children: [
                    CircularProgressIndicator(value: Khatma.readCount / 604, strokeWidth: 10, backgroundColor: cs.outlineVariant.withValues(alpha: 0.4)),
                    Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text('${n((Khatma.readCount / 604 * 100).round())}٪', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700)),
                        Text('${n(Khatma.readCount)} / ${n(604)}', style: TextStyle(color: cs.onSurfaceVariant)),
                      ]),
                    ),
                  ]),
                ),
                const SizedBox(height: 16),
                Text(settings.isAr
                    ? 'اليوم ${n(Khatma.dayIndex + 1)} من ${n(Khatma.daysTotal)}'
                    : 'Day ${Khatma.dayIndex + 1} of ${Khatma.daysTotal}'),
                const SizedBox(height: 4),
                Text(
                    settings.isAr
                        ? 'ورد اليوم: من صفحة ${n(Khatma.todayRange.$1)} إلى ${n(Khatma.todayRange.$2)}'
                        : "Today's portion: pages ${Khatma.todayRange.$1}–${Khatma.todayRange.$2}",
                    style: TextStyle(color: cs.primary, fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () async {
              openReader(context, page: Khatma.nextUnread);
            },
            icon: const Icon(Icons.menu_book),
            label: Text(settings.isAr ? 'أكمل من صفحة ${n(Khatma.nextUnread)}' : 'Continue from page ${Khatma.nextUnread}'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () async {
              await Khatma.stop();
              setState(() {});
            },
            child: Text(settings.isAr ? 'إنهاء الختمة / البدء من جديد' : 'End / restart khatma'),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
                settings.isAr ? 'يُسجَّل تقدّمك تلقائيًا من الصفحات التي تفتحها في وضع الصفحات.' : 'Progress is tracked automatically from pages you open.',
                textAlign: TextAlign.center,
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5)),
          ),
        ],
      ]),
    );
  }
}

void openKhatma(BuildContext c) => Navigator.of(c).push(MaterialPageRoute(builder: (_) => const KhatmaScreen()));
