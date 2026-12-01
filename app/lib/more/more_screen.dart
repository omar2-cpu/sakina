import 'package:material_ui/material_ui.dart';

import '../azkar/azkar_screen.dart';
import '../core/l10n.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../quran/khatma.dart';
import 'adhan_check.dart';
import 'calendar.dart';
import 'content.dart';
import 'prayer_log.dart';
import 'privacy.dart';
import 'qibla.dart';
import 'support.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, Widget)>[
      (Icons.explore_outlined, t('qibla'), const QiblaScreen()),
      (Icons.health_and_safety_outlined, settings.isAr ? 'فحص الأذان' : 'Adhan check', const AdhanCheckScreen()),
      (Icons.event_available, t('khatma'), const KhatmaScreen()),
      (Icons.calendar_month_outlined, t('calendar'), const CalendarScreen()),
      (Icons.nights_stay_outlined, t('imsakiya'), const ImsakiyaScreen()),
      (Icons.fact_check_outlined, t('prayerLog'), const PrayerLogScreen()),
      (Icons.auto_awesome_outlined, t('names'), const NamesScreen()),
      (Icons.format_quote_outlined, t('nawawi'), const NawawiScreen()),
      (Icons.volunteer_activism_outlined, t('duas'), const DuasScreen()),
      (Icons.touch_app_outlined, t('tasbih'), Scaffold(appBar: AppBar(title: Text(t('tasbih'))), body: const Tasbih())),
      (Icons.privacy_tip_outlined, settings.isAr ? 'الخصوصية' : 'Privacy', const PrivacyScreen()),
      (Icons.volunteer_activism, settings.isAr ? 'ادعم سكينة' : 'Support', const SupportScreen()),
    ];
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 180, mainAxisExtent: 112, crossAxisSpacing: 10, mainAxisSpacing: 10),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final (icon, label, page) = items[i];
        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: context.cs.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: Icon(icon, color: context.cs.primary, size: 26),
              ),
              const SizedBox(height: 8),
              Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
          ),
        );
      },
    );
  }
}
