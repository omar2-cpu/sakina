import 'package:dynamic_color/dynamic_color.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:material_ui/material_ui.dart';

import 'azkar/azkar_screen.dart';
import 'core/auto_setup.dart';
import 'core/hijri.dart';
import 'core/l10n.dart';
import 'core/permissions.dart';
import 'core/settings.dart';
import 'core/store.dart';
import 'core/theme.dart';
import 'core/updater.dart';
import 'more/more_screen.dart';
import 'prayer/prayer_screen.dart';
import 'prayer/scheduler.dart';
import 'quran/data.dart';
import 'quran/quran_screen.dart';
import 'settings/settings_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.init();
  settings = await Settings.load();
  // أول تشغيل: لغة الموبايل + طريقة الحساب والمدينة من المنطقة الزمنية
  WidgetsLocale.isArabic = WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'ar';
  if (settings['onboarded'] != true) await autoSetupFromTimezone();
  // التلاوة تكمّل في الخلفية مع تحكم من شاشة القفل والسماعة
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.sakina.recitation',
    androidNotificationChannelName: 'التلاوة',
    androidNotificationOngoing: true,
    androidNotificationIcon: 'drawable/ic_stat_mosque',
    notificationColor: const Color(0xFF1F4D3F),
  );
  runApp(const SakinaApp());
  // التحميل التقيل بعد ما الواجهة تظهر
  Quran.load();
  Hisn.load();
  Scheduler.rescheduleAll();
}

class SakinaApp extends StatelessWidget {
  const SakinaApp({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: settings,
        builder: (context, _) => DynamicColorBuilder(
          builder: (light, dark) {
            final ramadan = hijriOf(DateTime.now()).m == 9;
            final mode = settings['mode'] as String;
            return MaterialApp(
              title: 'سكينة',
              debugShowCheckedModeBanner: false,
              locale: Locale(settings['lang'] as String),
              supportedLocales: const [Locale('ar'), Locale('en')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              theme: buildTheme(Brightness.light, dynamicScheme: light, ramadan: ramadan),
              darkTheme: buildTheme(Brightness.dark, dynamicScheme: dark, ramadan: ramadan),
              themeMode: mode == 'light' ? ThemeMode.light : (mode == 'dark' ? ThemeMode.dark : ThemeMode.system),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear((settings['textScale'] as num).toDouble())),
                child: child!,
              ),
              home: const Home(),
            );
          },
        ),
      );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  int tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _waitForData();
    refreshPermMissing();
    if (settings['onboarded'] != true) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _onboard());
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => Updater.autoCheck(context));
    }
  }

  Future<void> _waitForData() async {
    await Future.wait([Quran.load(), Hisn.load()]);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// كل ما المستخدم يرجع للتطبيق نجدد الجدولة (عشان الأيام الجاية تفضل متغطية)
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      Scheduler.rescheduleAll();
      refreshPermMissing();
      Updater.autoCheck(context);
    }
  }

  Future<void> _onboard() async {
    await Navigator.of(context).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const Welcome()));
    if (!mounted) return;
    // الأذونات مطلوبة من أول تشغيل عشان الأذان يشتغل صح
    await Navigator.of(context).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const PermissionsScreen(onboarding: true)));
    settings.set('onboarded', true);
    Scheduler.rescheduleAll();
    refreshPermMissing();
  }

  @override
  Widget build(BuildContext context) {
    final titles = [t('app'), t('tab.quran'), t('tab.azkar'), t('tab.more'), t('tab.settings')];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[tab], style: TextStyle(fontWeight: FontWeight.w700, color: tab == 0 ? context.cs.primary : null)),
      ),
      body: IndexedStack(index: tab, children: [
        PrayerScreen(onOpenSettings: () => setState(() => tab = 4), onOpenTab: (i) => setState(() => tab = i)),
        // المفتاح بيتغير لما البيانات تخلص تحميل، فالشاشة تتبني من جديد
        QuranScreen(key: ValueKey('q${Quran.loaded}')),
        AzkarScreen(key: ValueKey('a${Hisn.cats.isNotEmpty}')),
        const MoreScreen(),
        const SettingsScreen(),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.access_time), selectedIcon: const Icon(Icons.access_time_filled), label: t('tab.prayer')),
          NavigationDestination(icon: const Icon(Icons.menu_book_outlined), selectedIcon: const Icon(Icons.menu_book), label: t('tab.quran')),
          NavigationDestination(icon: const Icon(Icons.spa_outlined), selectedIcon: const Icon(Icons.spa), label: t('tab.azkar')),
          NavigationDestination(icon: const Icon(Icons.grid_view_outlined), selectedIcon: const Icon(Icons.grid_view_rounded), label: t('tab.more')),
          NavigationDestination(icon: const Icon(Icons.settings_outlined), selectedIcon: const Icon(Icons.settings), label: t('tab.settings')),
        ],
      ),
    );
  }
}

/// شاشة الترحيب أول مرة
class Welcome extends StatelessWidget {
  const Welcome({super.key});
  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    Widget point(IconData i, String s) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [Icon(i, color: context.gold), const SizedBox(width: 12), Expanded(child: Text(s))]),
        );
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Spacer(),
            Center(child: Image.asset('assets/images/glyph.png', height: 96, color: cs.primary)),
            const SizedBox(height: 12),
            Text(t('app'), textAlign: TextAlign.center, style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, color: cs.primary)),
            Text(settings.isAr ? 'صلاة وقرآن وأذكار — بهدوء' : 'Prayer, Quran & adhkar — peacefully',
                textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
            const SizedBox(height: 28),
            point(Icons.block, settings.isAr ? 'بدون إعلانات نهائيًا' : 'No ads, ever'),
            point(Icons.lock_outline, settings.isAr ? 'بدون تتبّع ولا حسابات — بياناتك على جهازك' : 'No tracking, no accounts'),
            point(Icons.wifi_off, settings.isAr ? 'المصحف والمواقيت والأذكار تعمل بدون إنترنت' : 'Works offline'),
            const Spacer(),
            Text(
              settings.isAr
                  ? 'في الخطوة التالية سنطلب الأذونات اللازمة للأذان. ويمكنك تحديد موقعك أو اختيار مدينتك من الإعدادات.'
                  : "We'll ask for notification permission for the adhan. Set your location in Settings (default: Cairo).",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: () => Navigator.pop(context),
              child: Text(settings.isAr ? 'ابدأ' : 'Start', style: const TextStyle(fontSize: 16)),
            ),
            TextButton(
              onPressed: () {
                settings.set('lang', settings.isAr ? 'en' : 'ar');
              },
              child: Text(settings.isAr ? 'English' : 'العربية'),
            ),
          ]),
        ),
      ),
    );
  }
}
