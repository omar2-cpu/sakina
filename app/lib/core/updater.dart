import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import 'native.dart';
import 'settings.dart';
import 'store.dart';
import 'ui.dart';

/// التحديث التلقائي من GitHub Releases — من غير أي متجر.
/// الطلب الوحيد اللي بيطلع: سؤال GitHub عن آخر إصدار (من غير أي بيانات عن المستخدم).
/// أندرويد نفسه بيرفض أي ملف مش متوقّع بنفس مفتاح سكينة، فمستحيل يتسطّب تحديث مزوّر.
class UpdateInfo {
  final String version, url, notes;
  final int size;
  const UpdateInfo(this.version, this.url, this.notes, this.size);
}

class Updater {
  static const repo = 'omar2-cpu/sakina';
  static const downloadPage = 'https://github.com/$repo/releases/latest';
  static const directApk = 'https://github.com/$repo/releases/latest/download/sakina.apk';
  static bool _busy = false;

  static Future<String> currentVersion() async => (await PackageInfo.fromPlatform()).version;

  static bool _newer(String a, String b) {
    List<int> p(String v) => v.replaceAll(RegExp('[^0-9.]'), '').split('.').map((x) => int.tryParse(x) ?? 0).toList();
    final x = p(a), y = p(b);
    for (var i = 0; i < 3; i++) {
      final ai = i < x.length ? x[i] : 0, bi = i < y.length ? y[i] : 0;
      if (ai != bi) return ai > bi;
    }
    return false;
  }

  /// يرجّع معلومات التحديث لو فيه نسخة أحدث، وإلا null
  static Future<UpdateInfo?> check() async {
    final r = await http.get(Uri.parse('https://api.github.com/repos/$repo/releases/latest'),
        headers: {'Accept': 'application/vnd.github+json'}).timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) return null;
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    final tag = (j['tag_name'] as String?) ?? '';
    await Store.set('lastUpdateCheck', DateTime.now().millisecondsSinceEpoch);
    if (!_newer(tag, await currentVersion())) return null;
    final assets = (j['assets'] as List).cast<Map<String, dynamic>>();
    // ملف لكل نوع معالج عشان الحجم يبقى أصغر: sakina.apk = arm64 (أغلب الموبايلات)
    final abi = await Native.abi();
    final wanted = abi.startsWith('armeabi') ? 'sakina-armeabi-v7a.apk' : (abi == 'x86_64' ? 'sakina-x86_64.apk' : 'sakina.apk');
    Map<String, dynamic> find(bool Function(String) test) =>
        assets.firstWhere((a) => test(a['name'] as String), orElse: () => <String, dynamic>{});
    var apk = find((n) => n == wanted);
    if (apk.isEmpty) apk = find((n) => n == 'sakina.apk');
    if (apk.isEmpty) apk = find((n) => n.endsWith('.apk'));
    if (apk.isEmpty) return null;
    return UpdateInfo(tag.replaceFirst('v', ''), apk['browser_download_url'] as String, (j['body'] as String?) ?? '', (apk['size'] as num).toInt());
  }

  static Future<File> download(UpdateInfo u, void Function(double) progress) async {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/sakina-${u.version}.apk');
    if (await f.exists() && await f.length() == u.size) return f;
    final req = await http.Client().send(http.Request('GET', Uri.parse(u.url)));
    final sink = f.openWrite();
    var got = 0;
    await for (final chunk in req.stream) {
      sink.add(chunk);
      got += chunk.length;
      if (u.size > 0) progress(got / u.size);
    }
    await sink.close();
    if (u.size > 0 && await f.length() != u.size) throw Exception('incomplete');
    return f;
  }

  /// فحص تلقائي (مرة كل يوم تقريبًا) — بيتنادى عند فتح التطبيق
  static Future<void> autoCheck(BuildContext context) async {
    if (_busy || settings['autoUpdate'] != true) return;
    final last = Store.get<num>('lastUpdateCheck', 0).toInt();
    if (DateTime.now().millisecondsSinceEpoch - last < const Duration(hours: 20).inMilliseconds) return;
    _busy = true;
    try {
      final u = await check();
      if (u == null || !context.mounted) return;
      final f = await download(u, (_) {}); // تنزيل في الخلفية
      if (!context.mounted) return;
      await _install(context, u, f, silentIfPossible: true);
    } catch (_) {
      // مفيش نت أو GitHub مش متاح — نحاول المرة الجاية
    } finally {
      _busy = false;
    }
  }

  /// فحص يدوي من الإعدادات
  static Future<void> manualCheck(BuildContext context) async {
    if (_busy) return;
    _busy = true;
    final ar = settings.isAr;
    try {
      toast(context, ar ? 'جارٍ البحث عن تحديث…' : 'Checking for updates…');
      final u = await check();
      if (!context.mounted) return;
      if (u == null) {
        toast(context, ar ? 'لديك أحدث إصدار' : "You're up to date ✓");
        return;
      }
      final progress = ValueNotifier<double>(0);
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (c) => AlertDialog(
          title: Text(ar ? 'جاري تنزيل ${u.version}' : 'Downloading ${u.version}'),
          content: ValueListenableBuilder<double>(valueListenable: progress, builder: (_, v, _) => LinearProgressIndicator(value: v)),
        ),
      );
      final f = await download(u, (p) => progress.value = p);
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
      if (context.mounted) await _install(context, u, f, silentIfPossible: false);
    } catch (_) {
      if (context.mounted) toast(context, ar ? 'تعذّر التحديث، تحقّق من اتصال الإنترنت' : 'Update failed — check your connection');
    } finally {
      _busy = false;
    }
  }

  static Future<void> _install(BuildContext context, UpdateInfo u, File f, {required bool silentIfPossible}) async {
    final ar = settings.isAr;
    if (!await Native.canInstall()) {
      if (!context.mounted) return;
      // أول مرة بس: أندرويد بيطلب إذن "تثبيت التحديثات" لسكينة
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(ar ? 'تحديث جديد: ${u.version}' : 'New update: ${u.version}'),
          content: Text(ar
              ? 'ليتمكن سكينة من تحديث نفسه، يحتاج أندرويد إلى إذنك مرة واحدة فقط.\n\nستُفتح الإعدادات: فعّل «السماح من هذا المصدر» ثم عُد إلى التطبيق.'
              : 'To let Sakina update itself, Android needs a one-time permission.\n\nEnable "Allow from this source" and come back.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(ar ? 'لاحقًا' : 'Later')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(ar ? 'تمام' : 'OK')),
          ],
        ),
      );
      if (ok != true) return;
      await Store.set('lastUpdateCheck', 0); // نعيد المحاولة أول ما يرجع للتطبيق
      await Native.openInstallPermission();
      return; // هيكمّل في الفحص الجاي لما يرجع للتطبيق
    }
    if (!silentIfPossible && context.mounted) toast(context, ar ? 'جارٍ التثبيت…' : 'Installing…');
    await Native.installApk(f.path);
  }
}
