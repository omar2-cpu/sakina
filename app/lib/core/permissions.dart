import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../prayer/scheduler.dart';
import 'l10n.dart';
import 'native.dart';
import 'settings.dart';
import 'store.dart';
import 'theme.dart';
import 'ui.dart';

/// عدد الأذونات المطلوبة الناقصة — الشاشة الرئيسية بتسمعه وتعرض تنبيه
final permMissing = ValueNotifier<int>(0);
Future<void> refreshPermMissing() async => permMissing.value = await Perms.missingRequired();

/// حالة كل إذن: مفعّل، ناقص، أو مش معروف (أذونات الشركات اللي أندرويد مش بيكشفها — المستخدم بيأكدها بنفسه)
enum PermState { ok, missing, unknown }

class Perm {
  final String id, title, why;
  final IconData icon;
  final bool required;
  final PermState state;
  final Future<void> Function() open;
  const Perm(this.id, this.title, this.why, this.icon, this.required, this.state, this.open);
  bool get done => state == PermState.ok || (state == PermState.unknown && Perms.confirmed.contains(id));
}

class Perms {
  static Set<String> get confirmed => Set<String>.from(Store.get<List>('permConfirmed', []));
  static Future<void> confirm(String id) => Store.set('permConfirmed', [...confirmed, id]);

  static String _t(String ar, String en) => settings.isAr ? ar : en;
  static bool _xiaomi(String m) => ['xiaomi', 'redmi', 'poco'].contains(m);

  /// كل الأذونات بحالتها الحالية على الموبايل ده
  static Future<List<Perm>> load() async {
    final s = await Native.permState();
    if (s.isEmpty) return []; // مش أندرويد
    final maker = (s['manufacturer'] as String?) ?? '';
    final sdk = (s['sdk'] as num?)?.toInt() ?? 0;
    PermState b(Object? v) => v == true ? PermState.ok : (v == false ? PermState.missing : PermState.unknown);
    final loc = await Permission.locationWhenInUse.isGranted;

    return [
      Perm('notifications', _t('الإشعارات', 'Notifications'), _t('عشان الأذان والتذكيرات يظهروا', 'So the adhan and reminders can appear'),
          Icons.notifications_active_outlined, true, b(s['notifications']), () async {
        final r = await Permission.notification.request();
        if (!r.isGranted) await Native.openNotificationSettings();
      }),
      if (sdk >= 31)
        Perm('exact', _t('المنبّهات الدقيقة', 'Exact alarms'), _t('عشان الأذان يشتغل في الدقيقة بالظبط', 'So the adhan plays on the exact minute'),
            Icons.alarm_on, true, b(s['exact']), Native.openExactSettings),
      Perm('battery', _t('استثناء من توفير البطارية', 'Battery exemption'),
          _t('عشان النظام ما يوقفش الأذان وهو في الخلفية', 'So the system doesn’t stop the adhan in the background'),
          Icons.battery_charging_full, true, b(s['battery']), Native.requestBattery),
      if (sdk >= 34)
        Perm('fullScreen', _t('شاشة الأذان', 'Adhan screen'), _t('عشان شاشة الأذان تظهر والموبايل مقفول', 'So the adhan screen shows on the lock screen'),
            Icons.fullscreen, true, b(s['fullScreen']), Native.openFullScreenSettings),
      if (_xiaomi(maker)) ...[
        Perm('miuiLock', _t('العرض على شاشة القفل (شاومي)', 'Show on lock screen (Xiaomi)'),
            _t('من «أذونات أخرى»: فعّل «العرض على شاشة القفل» و«عرض النوافذ المنبثقة أثناء التشغيل في الخلفية»',
                'In “Other permissions”: allow “Show on Lock screen” and “Display pop-up windows while running in the background”'),
            Icons.screen_lock_portrait_outlined, true,
            (s['miuiLock'] == true && s['miuiBackground'] == true)
                ? PermState.ok
                : (s['miuiLock'] == null || s['miuiBackground'] == null ? PermState.unknown : PermState.missing),
            Native.openMiuiPermissions),
        Perm('autostart', _t('التشغيل التلقائي (شاومي)', 'Autostart (Xiaomi)'),
            _t('فعّل «التشغيل التلقائي» لسكينة عشان الأذان يرجع بعد إعادة تشغيل الموبايل', 'Enable “Autostart” so the adhan survives a reboot'),
            Icons.restart_alt, true, PermState.unknown, Native.openAutostart),
      ] else if (['oppo', 'realme', 'oneplus', 'vivo', 'iqoo', 'huawei', 'honor', 'infinix', 'tecno', 'itel', 'samsung'].contains(maker))
        Perm('autostart', _t('التشغيل في الخلفية', 'Background activity'),
            _t('اسمح لسكينة يشتغل في الخلفية / التشغيل التلقائي', 'Allow Sakina to run in the background / auto-launch'),
            Icons.restart_alt, true, PermState.unknown, Native.openAutostart),
      Perm('location', _t('الموقع', 'Location'), _t('لحساب المواقيت والقبلة بدقة (أو اختار مدينتك يدويًا)', 'For accurate times and Qibla (or pick a city)'),
          Icons.place_outlined, false, loc ? PermState.ok : PermState.missing, () async {
        final r = await Permission.locationWhenInUse.request();
        if (r.isGranted) {
          final pos = await Native.getLocation();
          if (pos != null) settings.setAll({'lat': pos.lat, 'lng': pos.lng, 'place': _t('موقعي الحالي', 'My location')});
        } else if (r.isPermanentlyDenied) {
          await Native.openAppDetails();
        }
      }),
      if (settings['silentOn'] == true)
        Perm('dnd', _t('عدم الإزعاج', 'Do Not Disturb'), _t('عشان الصامت التلقائي وقت الصلاة', 'For auto-silence during prayer'),
            Icons.do_not_disturb_on_outlined, false, b(s['dnd']), Native.openDndSettings),
      Perm('install', _t('تثبيت التحديثات', 'Install updates'), _t('عشان سكينة يحدّث نفسه لوحده', 'So Sakina can update itself'),
          Icons.system_update, false, b(s['install']), Native.openInstallPermission),
    ];
  }

  /// عدد الأذونات المطلوبة الناقصة (لتنبيه الشاشة الرئيسية)
  static Future<int> missingRequired() async => (await load()).where((p) => p.required && !p.done).length;
}

/// شاشة الأذونات: كل عنصر بيوديك على الصفحة اللي تفعّله منها، والحالة بتتحدّث أول ما ترجع.
class PermissionsScreen extends StatefulWidget {
  final bool onboarding;
  const PermissionsScreen({super.key, this.onboarding = false});
  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> with WidgetsBindingObserver {
  List<Perm>? perms;
  String? pendingConfirm; // إذن من النوع "مش معروف" المستخدم فتح صفحته

  String _t(String ar, String en) => settings.isAr ? ar : en;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final p = await Perms.load();
    if (mounted) setState(() => perms = p);
  }

  Future<void> _tap(Perm p) async {
    if (p.state == PermState.unknown) setState(() => pendingConfirm = p.id);
    await p.open();
    await Future.delayed(const Duration(milliseconds: 400));
    _load();
  }

  Future<void> _finish() async {
    await Scheduler.rescheduleAll();
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _skip() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(_t('متأكد؟', 'Are you sure?')),
        content: Text(_t('من غير الأذونات دي الأذان ممكن يتأخر أو ما يشتغلش خالص. تقدر تكمّلها بعدين من الإعدادات.',
            'Without these, the adhan may be late or not play at all. You can finish later from Settings.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(_t('تخطي', 'Skip'))),
          FilledButton(onPressed: () => Navigator.pop(c, false), child: Text(_t('أكمّل الأذونات', 'Continue setup'))),
        ],
      ),
    );
    if (ok == true) _finish();
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final list = perms;
    final req = list?.where((p) => p.required).toList() ?? [];
    final opt = list?.where((p) => !p.required).toList() ?? [];
    final left = req.where((p) => !p.done).length;

    Widget item(Perm p) {
      final done = p.done;
      final waiting = pendingConfirm == p.id && !done;
      return Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _tap(p),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(color: (done ? cs.primary : (p.required ? cs.error : cs.outline)).withValues(alpha: 0.12), shape: BoxShape.circle),
                  child: Icon(p.icon, color: done ? cs.primary : (p.required ? cs.error : cs.onSurfaceVariant), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(p.why, style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant, height: 1.5)),
                  ]),
                ),
                const SizedBox(width: 8),
                done
                    ? Icon(Icons.check_circle, color: cs.primary)
                    : Text(_t('فعّل', 'Enable'), style: TextStyle(color: cs.primary, fontWeight: FontWeight.w700)),
              ]),
              if (waiting) ...[
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: Text(_t('أندرويد مش بيقولنا حالة الإذن ده — فعّلته؟', 'Android can’t report this one — did you enable it?'),
                        style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
                  ),
                  FilledButton.tonal(
                    onPressed: () async {
                      await Perms.confirm(p.id);
                      setState(() => pendingConfirm = null);
                      _load();
                    },
                    child: Text(_t('أيوه، فعّلته', 'Yes, done')),
                  ),
                ]),
              ],
            ]),
          ),
        ),
      );
    }

    return PopScope(
      canPop: !widget.onboarding,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_t('الأذونات المطلوبة', 'Required permissions')),
          automaticallyImplyLeading: !widget.onboarding,
        ),
        body: list == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                Text(
                  _t('عشان الأذان يوصلك في وقته حتى والتطبيق مقفول، سكينة محتاج الأذونات دي. اضغط على أي إذن يوديك على الصفحة اللي تفعّله منها، وارجع هنا.',
                      'For the adhan to reach you on time even when the app is closed, Sakina needs these. Tap each one to open its settings page, then come back.'),
                  style: TextStyle(color: cs.onSurfaceVariant, height: 1.7),
                ),
                const SizedBox(height: 12),
                if (req.isNotEmpty) ...[
                  Row(children: [
                    Expanded(child: LinearProgressIndicator(value: (req.length - left) / req.length, minHeight: 6, borderRadius: BorderRadius.circular(9))),
                    const SizedBox(width: 10),
                    Text('${n(req.length - left)} / ${n(req.length)}', style: TextStyle(color: cs.onSurfaceVariant)),
                  ]),
                  SectionTitle(_t('مطلوبة', 'Required')),
                  for (final p in req) ...[item(p), const SizedBox(height: 8)],
                ],
                if (opt.isNotEmpty) ...[
                  SectionTitle(_t('اختيارية', 'Optional')),
                  for (final p in opt) ...[item(p), const SizedBox(height: 8)],
                ],
                if (!widget.onboarding)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(_t('الصلاحيات دي مستخدمة للأذان بس. شوف صفحة «الخصوصية» للتفاصيل.', 'These are used only for the adhan. See “Privacy” for details.'),
                        textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                  ),
              ]),
        bottomNavigationBar: widget.onboarding && list != null
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                      onPressed: left == 0 ? _finish : null,
                      child: Text(left == 0 ? _t('كده تمام — ابدأ', 'All set — start') : _t('فاضل ${n(left)} إذن مطلوب', '$left required left')),
                    ),
                    TextButton(onPressed: _skip, child: Text(_t('تخطي الآن', 'Skip for now'), style: TextStyle(color: cs.onSurfaceVariant))),
                  ]),
                ),
              )
            : null,
      ),
    );
  }
}

void openPermissions(BuildContext c) => Navigator.of(c).push(MaterialPageRoute(builder: (_) => const PermissionsScreen()));
