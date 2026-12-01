import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/l10n.dart';
import '../core/native.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../prayer/scheduler.dart';

/// فحص الأذان: بيقول للمستخدم بالظبط إيه اللي ممكن يمنع الأذان عنده، وإزاي يصلّحه،
/// وفيه اختبار حقيقي: أذان بعد دقيقة والتطبيق مقفول.
class AdhanCheckScreen extends StatefulWidget {
  const AdhanCheckScreen({super.key});
  @override
  State<AdhanCheckScreen> createState() => _AdhanCheckScreenState();
}

class _Check {
  final String title, okText, badText;
  final bool ok;
  final VoidCallback? fix;
  const _Check(this.title, this.ok, this.okText, this.badText, this.fix);
}

class _AdhanCheckScreenState extends State<AdhanCheckScreen> with WidgetsBindingObserver {
  Map<String, dynamic> st = {};
  bool notif = true, exact = true, battery = false, dnd = true, loading = true;
  DateTime? testAt;
  Timer? ticker;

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
    ticker?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    await Scheduler.rescheduleAll();
    final s = await Native.adhanStatus();
    final n = await Permission.notification.isGranted;
    final e = await Native.canExact();
    final b = await Native.batteryOptimized();
    final d = await Native.hasDnd();
    if (!mounted) return;
    setState(() {
      st = s;
      notif = n;
      exact = e;
      battery = b;
      dnd = d;
      loading = false;
    });
  }

  String get maker => (st['manufacturer'] as String?) ?? '';
  bool get isXiaomi => ['xiaomi', 'redmi', 'poco'].contains(maker);

  /// خطوات خاصة بكل شركة — دي أكتر حاجة بتمنع الأذان في مصر
  List<String> get oemSteps {
    if (isXiaomi) {
      return [
        _t('الإعدادات ← التطبيقات ← إدارة التطبيقات ← سكينة', 'Settings → Apps → Manage apps → Sakina'),
        _t('فعّل «التشغيل التلقائي»', 'Enable “Autostart”'),
        _t('توفير البطارية ← «بلا قيود»', 'Battery saver → “No restrictions”'),
        _t('أذونات أخرى ← «العرض على شاشة القفل» و«عرض النوافذ المنبثقة أثناء التشغيل في الخلفية» ← السماح (لتظهر شاشة الأذان والهاتف مقفل)',
            'Other permissions → allow “Show on Lock screen” and “Display pop-up windows while running in the background”'),
        _t('في قائمة التطبيقات المفتوحة: اسحب سكينة لأسفل لتثبيته', 'In Recents, pull Sakina down to lock it'),
      ];
    }
    if (maker == 'samsung') {
      return [
        _t('الإعدادات ← البطارية ← حدود استخدام الخلفية', 'Settings → Battery → Background usage limits'),
        _t('أضف سكينة إلى «تطبيقات لا تدخل في وضع السكون أبدًا»', 'Add Sakina to “Never sleeping apps”'),
      ];
    }
    if (['oppo', 'realme', 'oneplus'].contains(maker)) {
      return [
        _t('الإعدادات ← البطارية ← سكينة ← «السماح بالنشاط في الخلفية»', 'Settings → Battery → Sakina → Allow background activity'),
        _t('فعّل «التشغيل التلقائي»', 'Enable “Auto launch”'),
      ];
    }
    if (['vivo', 'iqoo'].contains(maker)) {
      return [
        _t('الإعدادات ← البطارية ← استهلاك الطاقة في الخلفية ← سكينة ← السماح', 'Settings → Battery → Background power → Sakina → Allow'),
        _t('فعّل «التشغيل التلقائي»', 'Enable “Autostart”'),
      ];
    }
    if (['huawei', 'honor'].contains(maker)) {
      return [
        _t('الإعدادات ← البطارية ← تشغيل التطبيقات ← سكينة', 'Settings → Battery → App launch → Sakina'),
        _t('اختر «إدارة يدوية» وفعّل الخيارات الثلاثة', 'Choose “Manage manually” and enable all three'),
      ];
    }
    if (['infinix', 'tecno', 'itel'].contains(maker)) {
      return [
        _t('افتح «Phone Master» ← إدارة التشغيل التلقائي ← فعّل سكينة', 'Phone Master → Auto-start management → enable Sakina'),
      ];
    }
    return [_t('تأكد من أن سكينة غير مقيّد في إعدادات البطارية', 'Make sure Sakina is not restricted in battery settings')];
  }

  Future<void> _test() async {
    final sound = settings['adhanSound'] as String;
    await Native.testAdhan({
      'title': _t('اختبار الأذان', 'Adhan test'),
      'body': _t('إن سمعت الأذان الآن فكل شيء يعمل كما يجب', 'If you hear this, everything works ✓'),
      'sound': sound,
      'respectSilent': settings['respectSilent'] == true,
      'delay': 60000,
    });
    setState(() => testAt = DateTime.now().add(const Duration(minutes: 1)));
    ticker?.cancel();
    ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (testAt != null && DateTime.now().isAfter(testAt!)) {
        ticker?.cancel();
        testAt = null;
      }
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final full = st['fullScreen'] != false;
    final checks = [
      _Check(_t('الإشعارات', 'Notifications'), notif, _t('مسموحة', 'Allowed'), _t('متوقفة، ولن يظهر الأذان', 'Blocked — adhan won’t show'),
          () async {
        await Scheduler.requestPermissions();
        if (!await Permission.notification.isGranted) await Native.openAppDetails();
        _load();
      }),
      _Check(_t('المنبّهات الدقيقة', 'Exact alarms'), exact, _t('سيُرفع الأذان في وقته بالدقيقة', 'Adhan plays on the exact minute'),
          _t('قد يتأخر الأذان بضع دقائق', 'Adhan may be late by minutes'), Native.openExactSettings),
      _Check(_t('توفير البطارية', 'Battery optimization'), !battery, _t('سكينة مستثنى', 'Sakina is exempt'),
          _t('النظام ممكن يوقف الأذان', 'The system may block the adhan'), Native.openBatterySettings),
      _Check(_t('شاشة الأذان', 'Adhan screen'), full, _t('هتظهر وقت الأذان حتى والموبايل مقفول', 'Shows over the lock screen'),
          _t('سيظهر إشعار فقط دون شاشة الأذان', 'Only a notification will show'), Native.openFullScreenSettings),
      if (settings['silentOn'] == true)
        _Check(_t('عدم الإزعاج', 'Do Not Disturb access'), dnd, _t('سيعمل الوضع الصامت تلقائيًا', 'Auto-silence will work'),
            _t('لن يعمل الوضع الصامت التلقائي', 'Auto-silence won’t work'), Native.openDndSettings),
    ];
    final allOk = checks.every((c) => c.ok);
    final nextAt = (st['nextAt'] as num?)?.toInt() ?? 0;
    final left = testAt?.difference(DateTime.now()).inSeconds;

    return Scaffold(
      appBar: AppBar(title: Text(_t('فحص الأذان', 'Adhan check'))),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(padding: const EdgeInsets.all(16), children: [
                // الخلاصة
                Card(
                  color: (allOk ? cs.primary : cs.error).withValues(alpha: 0.1),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(children: [
                      Icon(allOk ? Icons.verified_outlined : Icons.warning_amber_rounded, color: allOk ? cs.primary : cs.error, size: 32),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(allOk ? _t('الأذان جاهز', 'Adhan is ready') : _t('بعض الإعدادات تحتاج إلى ضبط', 'Some settings need attention'),
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                          if (nextAt > 0)
                            Text(
                              '${_t('الأذان القادم', 'Next adhan')}: ${st['nextTitle'] ?? ''} — ${Scheduler.fmt(DateTime.fromMillisecondsSinceEpoch(nextAt))}',
                              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
                            ),
                          Text('${_t('متسجّل', 'Scheduled')}: ${n(st['count'] ?? 0)} ${_t('أذان للأيام الجاية', 'adhans ahead')}',
                              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
                        ]),
                      ),
                    ]),
                  ),
                ),
                SectionTitle(_t('الصلاحيات', 'Permissions')),
                Group([
                  for (final c in checks)
                    ListTile(
                      leading: Icon(c.ok ? Icons.check_circle : Icons.error_outline, color: c.ok ? cs.primary : cs.error),
                      title: Text(c.title),
                      subtitle: Text(c.ok ? c.okText : c.badText, style: const TextStyle(fontSize: 12.5)),
                      trailing: c.ok ? null : FilledButton.tonal(onPressed: c.fix, child: Text(_t('اضبط', 'Fix'))),
                    ),
                ]),
                SectionTitle(_t('إعدادات خاصة بموبايلك', 'Settings for your phone')),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(
                        _t('بعض الشركات بتقفل التطبيقات في الخلفية حتى لو كل الصلاحيات تمام. اعمل الخطوات دي مرة واحدة:',
                            'Some manufacturers kill background apps even with all permissions granted. Do this once:'),
                        style: TextStyle(color: cs.onSurfaceVariant, height: 1.6),
                      ),
                      const SizedBox(height: 10),
                      for (var i = 0; i < oemSteps.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            CircleAvatar(radius: 11, backgroundColor: cs.primary.withValues(alpha: 0.15),
                                child: Text(n(i + 1), style: TextStyle(fontSize: 12, color: cs.primary))),
                            const SizedBox(width: 10),
                            Expanded(child: Text(oemSteps[i], style: const TextStyle(height: 1.5))),
                          ]),
                        ),
                      const SizedBox(height: 10),
                      if (isXiaomi) ...[
                        FilledButton.icon(
                          onPressed: Native.openMiuiPermissions,
                          icon: const Icon(Icons.lock_open),
                          label: Text(_t('افتح «أذونات أخرى» (شاشة القفل)', 'Open “Other permissions” (lock screen)')),
                        ),
                        const SizedBox(height: 8),
                      ],
                      OutlinedButton.icon(
                        onPressed: Native.openAutostart,
                        icon: const Icon(Icons.open_in_new),
                        label: Text(_t('افتح إعدادات التشغيل التلقائي', 'Open autostart settings')),
                      ),
                    ]),
                  ),
                ),
                SectionTitle(_t('اختبار حقيقي', 'Real test')),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(
                        _t('سنضبط أذانًا تجريبيًا بعد دقيقة. أغلق سكينة واقفل الشاشة، فإن رُفع الأذان فسيُرفع في كل الصلوات.',
                            'We schedule an adhan in one minute. Close Sakina and lock the screen — if it plays, prayers will too.'),
                        style: TextStyle(color: cs.onSurfaceVariant, height: 1.6),
                      ),
                      const SizedBox(height: 12),
                      if (left != null && left > 0)
                        Column(children: [
                          Text(n('0:${left.toString().padLeft(2, '0')}'),
                              textDirection: TextDirection.ltr,
                              style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, color: cs.primary)),
                          Text(_t('أغلق التطبيق واقفل الشاشة الآن', 'Close the app and lock the screen now'), style: TextStyle(color: cs.onSurfaceVariant)),
                        ])
                      else
                        FilledButton.icon(
                          onPressed: _test,
                          icon: const Icon(Icons.alarm_add),
                          label: Text(_t('اختبر الأذان بعد دقيقة', 'Test adhan in 1 minute')),
                        ),
                      if (settings['respectSilent'] == true)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(_t('ملاحظة: إذا كان الهاتف على الوضع الصامت فسيظهر إشعار دون صوت (حسب إعداداتك).',
                              'Note: in silent mode you’ll get a notification without sound (per your settings).'),
                              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                        ),
                    ]),
                  ),
                ),
                const SizedBox(height: 8),
                Text(_t('يمكنك إيقاف الأذان بزر «إيقاف» أو بأي زر من أزرار الصوت.', 'Stop the adhan with the Stop button or any volume key.'),
                    textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5)),
              ]),
            ),
    );
  }
}

/// شارة صغيرة في الإعدادات
void openAdhanCheck(BuildContext c) => Navigator.of(c).push(MaterialPageRoute(builder: (_) => const AdhanCheckScreen()));
