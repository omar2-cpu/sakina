import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

import '../core/l10n.dart';
import '../core/native.dart';
import '../core/permissions.dart';
import '../core/settings.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../core/updater.dart';
import '../prayer/calc.dart';
import '../prayer/scheduler.dart';
import '../quran/audio.dart';
import '../quran/data.dart';
import 'cities.dart';
import '../more/adhan_check.dart';
import '../more/privacy.dart';
import '../more/support.dart';

const adhanSounds = <(String, String, String)>[
  ('raw:adhan_fakhry', 'أذان ١ — صباح فخري', 'Adhan 1 — Sabah Fakhri'),
  ('raw:adhan_beautiful', 'أذان ٢', 'Adhan 2'),
  ('raw:adhan_azan', 'أذان ٣', 'Adhan 3'),
  ('raw:adhan_azeez', 'أذان ٤ — عاقب عزيز', 'Adhan 4 — Aaqib Azeez'),
  ('raw:chime', 'نغمة تنبيه قصيرة', 'Short chime'),
];

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with WidgetsBindingObserver {
  bool exact = true, battery = false, dnd = false, notif = true;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPerms();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _checkPerms();
  }

  Future<void> _checkPerms() async {
    final e = await Native.canExact(), b = await Native.batteryOptimized(), d = await Native.hasDnd();
    final nn = await Permission.notification.isGranted;
    if (mounted) {
      setState(() {
        exact = e;
        battery = b;
        dnd = d;
        notif = nn;
      });
    }
  }

  /// أي تغيير يخص المواقيت أو التنبيهات: نعيد الجدولة (بعد ثانية عشان ما نكررش)
  void _resched() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), Scheduler.rescheduleAll);
  }

  void _set(String k, Object? v, {bool resched = false}) {
    settings.set(k, v);
    if (resched) _resched();
    setState(() {});
  }

  String _ar(String ar, String en) => settings.isAr ? ar : en;

  String _time(int m) => m < 0 ? t('off') : Scheduler.fmt(DateTime(2000, 1, 1).add(Duration(minutes: m)));

  Future<void> _pickTime(String key) async {
    final m = (settings[key] as num).toInt();
    final r = await showTimePicker(context: context, initialTime: TimeOfDay(hour: m < 0 ? 7 : m ~/ 60, minute: m < 0 ? 0 : m % 60));
    if (r != null) _set(key, r.hour * 60 + r.minute, resched: true);
  }

  Widget _switch(String key, String title, {String? sub, bool resched = true, IconData? icon}) => SwitchListTile(
        secondary: icon == null ? null : Icon(icon, color: context.cs.primary),
        title: Text(title),
        subtitle: sub == null ? null : Text(sub, style: const TextStyle(fontSize: 12.5)),
        value: settings[key] == true,
        onChanged: (v) => _set(key, v, resched: resched),
      );

  Widget _timeTile(String key, String title, IconData icon) {
    final m = (settings[key] as num).toInt();
    return ListTile(
      leading: Icon(icon, color: context.cs.primary),
      title: Text(title),
      subtitle: Text(_time(m)),
      onTap: () => _pickTime(key),
      trailing: Switch(value: m >= 0, onChanged: (v) => _set(key, v ? (key == 'morningAzkar' ? 420 : key == 'eveningAzkar' ? 1020 : 1200) : -1, resched: true)),
    );
  }

  Future<T?> _choose<T>(String title, List<(T, String)> options, T current) => showDialog<T>(
        context: context,
        builder: (c) => SimpleDialog(title: Text(title), children: [
          for (final (v, label) in options)
            ListTile(
              title: Text(label),
              leading: Icon(v == current ? Icons.radio_button_checked : Icons.radio_button_off, color: context.cs.primary),
              onTap: () => Navigator.pop(c, v),
            ),
        ]),
      );

  String _soundName(String s) {
    if (s == 'none') return t('noSound');
    if (s.startsWith('file:')) return s.split('/').last;
    final x = adhanSounds.where((e) => e.$1 == s);
    return x.isEmpty ? s : (settings.isAr ? x.first.$2 : x.first.$3);
  }

  Future<void> _pickSound(String key) async {
    final cur = settings[key] as String;
    final v = await showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(title: Text(key == 'fajrSound' ? t('fajrSound') : t('adhanSound')), children: [
        for (final (id, ar, en) in adhanSounds)
          ListTile(
            leading: Icon(id == cur ? Icons.radio_button_checked : Icons.radio_button_off, color: context.cs.primary),
            title: Text(settings.isAr ? ar : en),
            trailing: IconButton(icon: const Icon(Icons.play_circle_outline), onPressed: () => Native.previewAdhan(id)),
            onTap: () => Navigator.pop(c, id),
          ),
        ListTile(leading: const Icon(Icons.folder_open), title: Text(t('customFile')), onTap: () => Navigator.pop(c, 'pick')),
        ListTile(leading: const Icon(Icons.notifications_none), title: Text(t('noSound')), onTap: () => Navigator.pop(c, 'none')),
        TextButton(onPressed: () => Native.stopAdhan(), child: Text(t('stop'))),
      ]),
    );
    await Native.stopAdhan();
    if (v == null) return;
    if (v == 'pick') {
      final files = await FilePicker.pickFiles(type: FileType.audio);
      if (files.isEmpty || files.first.path == null) return;
      final src = File(files.first.path!);
      final dir = Directory('${(await getApplicationSupportDirectory()).path}/adhan');
      await dir.create(recursive: true);
      final dst = await src.copy('${dir.path}/${key}_${DateTime.now().millisecondsSinceEpoch}.${src.path.split('.').last}');
      _set(key, 'file:${dst.path}', resched: true);
    } else {
      _set(key, v, resched: true);
    }
  }

  // ===== الموقع =====
  Future<void> _locate() async {
    try {
      final st = await Permission.locationWhenInUse.request();
      if (!st.isGranted) throw 'perm';
      if (mounted) toast(context, _ar('جاري تحديد موقعك…', 'Locating…'));
      final pos = await Native.getLocation();
      if (pos == null) throw 'no-fix';
      settings.setAll({'lat': pos.lat, 'lng': pos.lng, 'place': '@me'});
      _resched();
      if (mounted) {
        setState(() {});
        toast(context, _ar('تم تحديث الموقع', 'Location updated ✓'));
      }
    } catch (_) {
      if (mounted) toast(context, _ar('تعذّر تحديد الموقع — اختر مدينة من القائمة', 'Could not get location — pick a city'));
    }
  }

  Future<void> _pickCity() async {
    String q = '';
    final r = await sheet<(String, String, double, double, String)>(
      context,
      StatefulBuilder(
        builder: (c, set) {
          final list = cities.where((x) => q.isEmpty || x.$1.contains(q) || x.$2.toLowerCase().contains(q.toLowerCase())).toList();
          return SizedBox(
            height: MediaQuery.of(c).size.height * 0.75,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  autofocus: false,
                  onChanged: (v) => set(() => q = v.trim()),
                  decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: t('city'), filled: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
                ),
              ),
              Expanded(
                child: ListView(children: [
                  for (final x in list) ListTile(title: Text(settings.isAr ? x.$1 : x.$2), onTap: () => Navigator.pop(c, x)),
                ]),
              ),
            ]),
          );
        },
      ),
    );
    if (r == null) return;
    settings.setAll({'place': settings.isAr ? r.$1 : r.$2, 'lat': r.$3, 'lng': r.$4, 'method': r.$5});
    _resched();
    setState(() {});
  }

  Future<void> _manual() async {
    final lat = TextEditingController(text: settings.lat.toStringAsFixed(4));
    final lng = TextEditingController(text: settings.lng.toStringAsFixed(4));
    final name = TextEditingController(text: settings.placeName);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t('manual')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: InputDecoration(labelText: _ar('اسم المكان', 'Place name'))),
          TextField(controller: lat, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true), decoration: InputDecoration(labelText: _ar('خط العرض', 'Latitude'))),
          TextField(controller: lng, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true), decoration: InputDecoration(labelText: _ar('خط الطول', 'Longitude'))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t('save'))),
        ],
      ),
    );
    final la = double.tryParse(lat.text), lo = double.tryParse(lng.text);
    if (ok != true || la == null || lo == null || la.abs() > 90 || lo.abs() > 180) return;
    settings.setAll({'lat': la, 'lng': lo, 'place': name.text.trim().isEmpty ? _ar('موقعي', 'My place') : name.text.trim()});
    _resched();
    setState(() {});
  }

  void _stepperSheet(String title, String mapKey, List<String> keys, int min, int max) => sheet(
        context,
        StatefulBuilder(
          builder: (c, set) => Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              for (final k in keys)
                ListTile(
                  title: Text(prayerName(k)),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () {
                          final v = (((settings[mapKey] as Map)[k] ?? 0) as num).toInt();
                          if (v > min) settings.setIn(mapKey, k, v - 1);
                          set(() {});
                        }),
                    SizedBox(
                        width: 48,
                        child: Center(child: Text(n(((settings[mapKey] as Map)[k] ?? 0).toString()), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)))),
                    IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () {
                          final v = (((settings[mapKey] as Map)[k] ?? 0) as num).toInt();
                          if (v < max) settings.setIn(mapKey, k, v + 1);
                          set(() {});
                        }),
                  ]),
                ),
            ]),
          ),
        ),
      ).then((_) {
        _resched();
        setState(() {});
      });

  // ===== النسخة الاحتياطية =====
  Future<void> _export() async {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/sakina-backup-${DateTime.now().toIso8601String().substring(0, 10)}.json');
    await f.writeAsString(jsonEncode({'app': 'sakina', 'v': 1, 'data': Store.exportAll()}));
    await SharePlus.instance.share(ShareParams(files: [XFile(f.path)], text: _ar('نسخة احتياطية من سكينة', 'Sakina backup')));
  }

  Future<void> _import() async {
    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['json']);
    if (files.isEmpty || files.first.path == null) return;
    try {
      final j = jsonDecode(await File(files.first.path!).readAsString()) as Map<String, dynamic>;
      if (j['app'] != 'sakina') throw 'bad';
      await Store.importAll(j['data'] as Map<String, dynamic>);
      settings.reload();
      Bookmarks.changes.value++;
      _resched();
      if (mounted) toast(context, _ar('تمت استعادة بياناتك', 'Backup restored ✓'));
    } catch (_) {
      if (mounted) toast(context, _ar('الملف غير صالح', 'Invalid file'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final m = methods[settings['method']]!;
    final adhanOn = settings['adhanOn'] as Map;
    final pre = (settings['preReminder'] as num).toInt();
    final reciter = reciters.firstWhere((r) => r.id == settings['reciter'], orElse: () => reciters.first);
    final tf = tafsirs.firstWhere((x) => x.id == settings['tafsir'], orElse: () => tafsirs.first);

    return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
      // ===== الموقع =====
      SectionTitle(t('location')),
      Group([
        ListTile(
          leading: Icon(Icons.place_outlined, color: cs.primary),
          title: Text(settings.placeName),
          subtitle: Text(n('${settings.lat.toStringAsFixed(3)}, ${settings.lng.toStringAsFixed(3)}')),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.tonalIcon(onPressed: _locate, icon: const Icon(Icons.my_location), label: Text(t('locate'))),
            OutlinedButton.icon(onPressed: _pickCity, icon: const Icon(Icons.location_city), label: Text(t('city'))),
            TextButton(onPressed: _manual, child: Text(t('manual'))),
          ]),
        ),
      ]),

      // ===== الحساب =====
      SectionTitle(t('method')),
      Group([
        Tile(
          icon: Icons.calculate_outlined,
          title: t('method'),
          subtitle: settings.isAr ? m.ar : m.en,
          onTap: () async {
            final v = await _choose(t('method'), [for (final e in methods.entries) (e.key, settings.isAr ? e.value.ar : e.value.en)], settings['method'] as String);
            if (v != null) _set('method', v, resched: true);
          },
        ),
        Tile(
          icon: Icons.wb_twilight,
          title: t('madhab'),
          subtitle: t(settings['madhab'] as String),
          onTap: () async {
            final v = await _choose(t('madhab'), [('shafi', t('shafi')), ('hanafi', t('hanafi'))], settings['madhab'] as String);
            if (v != null) _set('madhab', v, resched: true);
          },
        ),
        Tile(
          icon: Icons.tune,
          title: t('adjust'),
          subtitle: t('adjustSub'),
          onTap: () => _stepperSheet(t('adjust'), 'adjust', ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'], -30, 30),
        ),
        ListTile(
          leading: Icon(Icons.calendar_month_outlined, color: cs.primary),
          title: Text(_ar('تعديل التاريخ الهجري', 'Hijri date adjustment')),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(onPressed: () => _set('hijriOffset', ((settings['hijriOffset'] as num) - 1).clamp(-2, 2), resched: true), icon: const Icon(Icons.remove)),
            Text(n(settings['hijriOffset'])),
            IconButton(onPressed: () => _set('hijriOffset', ((settings['hijriOffset'] as num) + 1).clamp(-2, 2), resched: true), icon: const Icon(Icons.add)),
          ]),
        ),
      ]),

      // ===== الأذان =====
      SectionTitle(t('adhan')),
      Group([
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Wrap(spacing: 6, runSpacing: 6, children: [
            for (final k in prayerKeys)
              FilterChip(
                label: Text(prayerName(k)),
                selected: adhanOn[k] == true,
                onSelected: (v) {
                  settings.setIn('adhanOn', k, v);
                  _resched();
                  setState(() {});
                },
              ),
          ]),
        ),
        Tile(icon: Icons.volume_up_outlined, title: t('adhanSound'), subtitle: _soundName(settings['adhanSound'] as String), onTap: () => _pickSound('adhanSound')),
        Tile(icon: Icons.wb_sunny_outlined, title: t('fajrSound'), subtitle: _soundName(settings['fajrSound'] as String), onTap: () => _pickSound('fajrSound')),
        _switch('respectSilent', t('respectSilent'), sub: t('respectSilentSub'), icon: Icons.do_not_disturb_on_outlined),
        SwitchListTile(
          secondary: Icon(Icons.timer_outlined, color: cs.primary),
          title: Text(_ar('عدّاد الصلاة في شريط الإشعارات', 'Prayer countdown in notifications')),
          subtitle: Text(_ar('إشعار ثابت بالصلاة القادمة والوقت المتبقي', 'A persistent notification with the next prayer and time left'),
              style: const TextStyle(fontSize: 12.5)),
          value: settings['countdownNotif'] == true,
          onChanged: (v) {
            _set('countdownNotif', v);
            Native.setCountdownNotif(v);
          },
        ),
        Tile(
          icon: Icons.alarm,
          title: t('preReminder'),
          subtitle: pre == 0 ? t('off') : '${n(pre)} ${t('minutes')}',
          onTap: () async {
            final v = await _choose(t('preReminder'), [for (final x in [0, 5, 10, 15, 20, 30]) (x, x == 0 ? t('off') : '${n(x)} ${t('minutes')}')], pre);
            if (v != null) _set('preReminder', v, resched: true);
          },
        ),
        _switch('iqamaOn', t('iqama'), icon: Icons.groups_outlined),
        if (settings['iqamaOn'] == true)
          Tile(
              title: _ar('مدة الإقامة لكل صلاة', 'Iqama delay per prayer'),
              subtitle: prayerKeys.map((k) => '${prayerName(k)} ${n((settings['iqama'] as Map)[k])}').join(' · '),
              onTap: () => _stepperSheet(t('iqama'), 'iqama', prayerKeys, 1, 60)),
        SwitchListTile(
          secondary: Icon(Icons.phonelink_ring_outlined, color: cs.primary),
          title: Text(t('silent')),
          subtitle: Text(t('silentSub'), style: const TextStyle(fontSize: 12.5)),
          value: settings['silentOn'] == true,
          onChanged: (v) async {
            if (v && !dnd) {
              toast(context, _ar('فعّل إذن «عدم الإزعاج» لسكينة ثم عُد إلى التطبيق', 'Allow Do Not Disturb access, then come back'));
              await Native.openDndSettings();
            }
            _set('silentOn', v, resched: true);
          },
        ),
        if (settings['silentOn'] == true)
          Tile(
            title: _ar('مدة الصامت', 'Silent duration'),
            subtitle: '${n(settings['silentMinutes'])} ${t('minutes')}',
            onTap: () async {
              final v = await _choose(_ar('مدة الصامت', 'Silent duration'), [for (final x in [15, 20, 25, 30, 45, 60]) (x, '${n(x)} ${t('minutes')}')],
                  (settings['silentMinutes'] as num).toInt());
              if (v != null) _set('silentMinutes', v, resched: true);
            },
          ),
      ]),

      // ===== ضمان وصول الأذان =====
      SectionTitle(t('reliability')),
      Group([
        Tile(
          icon: Icons.health_and_safety_outlined,
          title: _ar('فحص الأذان واختباره', 'Check & test the adhan'),
          subtitle: _ar('يكشف ما قد يمنع الأذان، مع اختبار حقيقي بعد دقيقة', 'Finds anything that could block the adhan, with a 1-minute test'),
          onTap: () => openAdhanCheck(context),
        ),
        ValueListenableBuilder<int>(
          valueListenable: permMissing,
          builder: (_, miss, _) => Tile(
            icon: Icons.verified_user_outlined,
            title: _ar('الأذونات المطلوبة', 'Required permissions'),
            subtitle: miss == 0 ? _ar('جميعها مفعّلة', 'All enabled ✓') : _ar('${n(miss)} غير مفعّلة — اضغط للتفعيل', '$miss missing — tap to fix'),
            trailing: miss == 0 ? Icon(Icons.check_circle, color: cs.primary) : Icon(Icons.error_outline, color: cs.error),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PermissionsScreen())).then((_) => refreshPermMissing()),
          ),
        ),
      ]),

      // ===== التذكيرات =====
      SectionTitle(t('reminders')),
      Group([
        _timeTile('morningAzkar', t('morningAzkar'), Icons.wb_sunny_outlined),
        _timeTile('eveningAzkar', t('eveningAzkar'), Icons.nights_stay_outlined),
        _switch('kahf', t('kahf'), icon: Icons.menu_book_outlined),
        _switch('qiyam', t('qiyam'), icon: Icons.bedtime_outlined),
        _switch('whiteDays', t('whiteDays'), icon: Icons.brightness_2_outlined),
        _switch('events', t('events'), icon: Icons.celebration_outlined),
        _timeTile('khatmaReminder', t('khatmaReminder'), Icons.event_available),
      ]),

      // ===== القرآن =====
      SectionTitle(t('tab.quran')),
      Group([
        Tile(
          icon: Icons.record_voice_over_outlined,
          title: t('reciter'),
          subtitle: settings.isAr ? reciter.ar : reciter.en,
          onTap: () async {
            final v = await _choose(t('reciter'), [for (final r in reciters) (r.id, settings.isAr ? r.ar : r.en)], reciter.id);
            if (v != null) _set('reciter', v);
          },
        ),
        Tile(
          icon: Icons.repeat,
          title: t('repeat'),
          subtitle: n(settings['repeat']),
          onTap: () async {
            final v = await _choose(t('repeat'), [for (final x in [1, 2, 3, 5, 7, 10]) (x, n(x))], (settings['repeat'] as num).toInt());
            if (v != null) _set('repeat', v);
          },
        ),
        Tile(
          icon: Icons.chrome_reader_mode_outlined,
          title: t('readerMode'),
          subtitle: settings['readerMode'] == 'page' ? t('pages') : t('scroll'),
          onTap: () => _set('readerMode', settings['readerMode'] == 'page' ? 'scroll' : 'page'),
        ),
        Tile(
          icon: Icons.library_books_outlined,
          title: t('tafsir'),
          subtitle: settings.isAr ? tf.ar : tf.en,
          onTap: () async {
            final v = await _choose(t('tafsir'), [for (final x in tafsirs) (x.id, settings.isAr ? x.ar : x.en)], tf.id);
            if (v != null) _set('tafsir', v);
          },
        ),
      ]),

      // ===== المظهر =====
      SectionTitle(t('appearance')),
      Group([
        Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(spacing: 10, runSpacing: 10, children: [
            for (final th in themes)
              GestureDetector(
                onTap: () => _set('theme', th.id),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: th.id == 'dynamic'
                          ? const SweepGradient(colors: [Colors.red, Colors.orange, Colors.green, Colors.blue, Colors.purple, Colors.red])
                          : LinearGradient(colors: [th.seed, th.darkSurface ?? th.seed, th.gold]),
                      border: Border.all(color: settings['theme'] == th.id ? cs.primary : cs.outlineVariant, width: settings['theme'] == th.id ? 3 : 1),
                    ),
                    child: settings['theme'] == th.id ? const Icon(Icons.check, color: Colors.white) : null,
                  ),
                  const SizedBox(height: 4),
                  SizedBox(width: 72, child: Text(settings.isAr ? th.ar : th.en, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 10.5))),
                ]),
              ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'system', label: Text(t('system')), icon: const Icon(Icons.brightness_auto)),
              ButtonSegment(value: 'light', label: Text(t('light')), icon: const Icon(Icons.light_mode)),
              ButtonSegment(value: 'dark', label: Text(t('dark')), icon: const Icon(Icons.dark_mode)),
            ],
            selected: {settings['mode'] as String},
            onSelectionChanged: (s) => _set('mode', s.first),
          ),
        ),
        ListTile(
          leading: Icon(Icons.palette_outlined, color: cs.primary),
          title: Text(t('accent')),
          subtitle: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final c in accentChoices)
                GestureDetector(
                  onTap: () => _set('accent', c),
                  child: Container(
                    margin: const EdgeInsets.only(top: 8, left: 6),
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c == null ? null : Color(c),
                      border: Border.all(color: settings['accent'] == c ? cs.onSurface : cs.outlineVariant, width: settings['accent'] == c ? 2.5 : 1),
                    ),
                    child: c == null ? const Icon(Icons.auto_awesome, size: 16) : null,
                  ),
                ),
            ]),
          ),
        ),
        _switch('ramadanTheme', t('ramadanTheme'), resched: false, icon: Icons.nightlight_round),
        _switch('highContrast', t('highContrast'), resched: false, icon: Icons.contrast),
        Tile(
          icon: Icons.font_download_outlined,
          title: t('uiFont'),
          subtitle: uiFonts.firstWhere((f) => f.family == settings['uiFont'], orElse: () => uiFonts.first).ar,
          onTap: () async {
            final v = await _choose(t('uiFont'), [for (final f in uiFonts) (f.family, settings.isAr ? f.ar : f.en)], settings['uiFont'] as String);
            if (v != null) _set('uiFont', v);
          },
        ),
        ListTile(
          leading: Icon(Icons.format_size, color: cs.primary),
          title: Text(t('textScale')),
          subtitle: Slider(
            value: (settings['textScale'] as num).toDouble(),
            min: 0.85,
            max: 1.5,
            divisions: 13,
            onChanged: (v) => _set('textScale', v),
          ),
        ),
        Tile(
          icon: Icons.text_fields,
          title: t('quranFont'),
          subtitle: quranFonts.firstWhere((f) => f.family == settings['quranFont'], orElse: () => quranFonts.first).ar,
          onTap: () async {
            final v = await _choose(t('quranFont'), [for (final f in quranFonts) (f.family, settings.isAr ? f.ar : f.en)], settings['quranFont'] as String);
            if (v != null) _set('quranFont', v);
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(children: [
            Slider(
              value: (settings['quranSize'] as num).toDouble(),
              min: 18,
              max: 48,
              divisions: 15,
              label: n((settings['quranSize'] as num).round()),
              onChanged: (v) => _set('quranSize', v),
            ),
            Text(settings['quranFont'] == 'KFGQPC' ? 'ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ' : 'ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ',
                textDirection: TextDirection.rtl,
                style: TextStyle(fontFamily: settings['quranFont'] as String, fontSize: (settings['quranSize'] as num).toDouble(), height: 2)),
          ]),
        ),
      ]),

      // ===== اللغة والنسخة الاحتياطية =====
      SectionTitle(t('language')),
      Group([
        Padding(
          padding: const EdgeInsets.all(12),
          child: SegmentedButton<String>(
            segments: const [ButtonSegment(value: 'ar', label: Text('العربية')), ButtonSegment(value: 'en', label: Text('English'))],
            selected: {settings['lang'] as String},
            onSelectionChanged: (s) => _set('lang', s.first, resched: true),
          ),
        ),
      ]),
      SectionTitle(t('backup')),
      Group([
        Tile(icon: Icons.upload_file, title: t('export'), subtitle: _ar('العلامات، الختمة، السجل، الأذكار، الإعدادات', 'Bookmarks, khatma, log, adhkar, settings'), onTap: _export),
        Tile(icon: Icons.download, title: t('import'), onTap: _import),
      ]),
      SectionTitle(_ar('التحديثات', 'Updates')),
      Group([
        FutureBuilder<String>(
          future: Updater.currentVersion(),
          builder: (_, v) => Tile(
            icon: Icons.system_update,
            title: _ar('البحث عن تحديث الآن', 'Check for updates now'),
            subtitle: '${_ar('النسخة الحالية', 'Current version')}: ${v.data ?? '…'}',
            onTap: () => Updater.manualCheck(context),
          ),
        ),
        _switch('autoUpdate', _ar('تحديث تلقائي', 'Automatic updates'),
            sub: _ar('يسأل GitHub مرة في اليوم عن نسخة جديدة وينزّلها', 'Checks GitHub daily and installs new versions'),
            resched: false, icon: Icons.autorenew),
        Tile(
          icon: Icons.link,
          title: _ar('رابط تحميل سكينة', 'Sakina download link'),
          subtitle: Updater.directApk,
          onTap: () => SharePlus.instance.share(ShareParams(
              text: '${_ar('سكينة — صلاة وقرآن وأذكار بدون إعلانات', 'Sakina — prayer, Quran & adhkar, no ads 🌿')}\n${Updater.directApk}')),
        ),
      ]),
      SectionTitle(t('about')),
      Group([
        Tile(
          icon: Icons.volunteer_activism,
          title: _ar('ادعم سكينة', 'Support Sakina'),
          subtitle: _ar('صدقة جارية تساعد التطبيق يستمر', 'Help keep Sakina free'),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SupportScreen())),
        ),
        Tile(
          icon: Icons.privacy_tip_outlined,
          title: _ar('الخصوصية والصلاحيات', 'Privacy & permissions'),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PrivacyScreen())),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            '${t('aboutText')}\n\n'
            '${_ar('المصادر', 'Sources')}: ${_ar('نص المصحف من Tanzil وQuran.com، وخط حفص من مجمع الملك فهد لطباعة المصحف الشريف. التفسير الميسر والجلالين مدمجين، وباقي التفاسير من Quran.com. التلاوات من EveryAyah.com. حصن المسلم من hisnmuslim.com. الأربعون النووية من hadith-api. تسجيلات الأذان من ويكيميديا كومنز (ملكية عامة / CC0 / CC BY-SA).', 'Quran text: Tanzil & Quran.com; Hafs font: King Fahd Complex. Tafsir: Muyassar & Jalalayn bundled, others via Quran.com. Recitations: EveryAyah.com. Hisn al-Muslim: hisnmuslim.com. Adhan recordings: Wikimedia Commons (PD / CC0 / CC BY-SA).')}',
            style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant, height: 1.7),
          ),
        ),
      ]),
    ]);
  }
}
