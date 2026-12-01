import 'package:material_ui/material_ui.dart';

import '../core/settings.dart';
import '../core/theme.dart';
import '../core/ui.dart';

/// صفحة الخصوصية والصلاحيات: كل صلاحية بيطلبها التطبيق وليه
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  String _t(String ar, String en) => settings.isAr ? ar : en;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final perms = <(IconData, String, String)>[
      (Icons.place_outlined, _t('الموقع (اختياري)', 'Location (optional)'),
          _t('لحساب مواقيت الصلاة واتجاه القبلة بدقة. يُحسب على جهازك ولا يُرسل إلى أي جهة، ويمكنك اختيار مدينتك بدلًا من منح الإذن.',
              'To calculate prayer times and Qibla. Computed on your device and never sent anywhere. You can pick a city instead.')),
      (Icons.notifications_outlined, _t('الإشعارات', 'Notifications'),
          _t('للأذان والتذكيرات (الأذكار، الكهف، الختمة…).', 'For the adhan and reminders.')),
      (Icons.alarm_on, _t('المنبهات الدقيقة', 'Exact alarms'),
          _t('ليُرفع الأذان في وقته تمامًا حتى والتطبيق مغلق.', 'So the adhan plays exactly on time, even when the app is closed.')),
      (Icons.restart_alt, _t('التشغيل بعد إعادة التشغيل', 'Run at startup'),
          _t('لاستعادة مواعيد الأذان بعد إعادة تشغيل الهاتف.', 'To restore adhan alarms after you restart your phone.')),
      (Icons.do_not_disturb_on_outlined, _t('عدم الإزعاج (اختياري)', 'Do Not Disturb (optional)'),
          _t('بس لو فعّلت "الصامت وقت الصلاة".', 'Only if you enable "Silence during prayer".')),
      (Icons.wifi, _t('الإنترنت', 'Internet'),
          _t('بس لتحميل التلاوات الصوتية والتفاسير الأونلاين لما تطلبها، وللبحث عن تحديثات من GitHub مرة في اليوم (تقدر تقفلها). المصحف والمواقيت والأذكار شغالين من غير نت.',
              'Only to stream recitations and online tafsir when you ask, and to check GitHub for updates once a day (can be turned off). Quran, prayer times and adhkar work offline.')),
      (Icons.system_update, _t('تثبيت التحديثات', 'Install updates'),
          _t('عشان سكينة يحدّث نفسه من GitHub. أندرويد بيرفض أي ملف مش متوقّع بنفس مفتاح سكينة، فمفيش أي ملف غريب يقدر يتسطّب.',
              'So Sakina can update itself from GitHub. Android rejects any file not signed with the Sakina key.')),
    ];
    final never = [
      _t('جهات الاتصال', 'Contacts'), _t('الصور والملفات', 'Photos & files'), _t('الكاميرا', 'Camera'),
      _t('الميكروفون', 'Microphone'), _t('الرسائل والمكالمات', 'SMS & calls'),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(_t('الخصوصية والصلاحيات', 'Privacy & permissions'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          color: cs.primary.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final s in [
                _t('✓ بدون إعلانات', '✓ No ads'),
                _t('✓ بدون أدوات تتبّع أو تحليلات (Analytics)', '✓ No trackers or analytics'),
                _t('✓ بدون حسابات ولا تسجيل', '✓ No accounts or sign-up'),
                _t('✓ كل بياناتك (العلامات، الختمة، السجل) على جهازك فقط', '✓ All your data stays on your device'),
              ])
                Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text(s, style: const TextStyle(fontWeight: FontWeight.w600))),
            ]),
          ),
        ),
        SectionTitle(_t('الأذونات التي نطلبها، ولماذا', 'Permissions we use, and why')),
        Group([
          for (final (i, title, why) in perms)
            ListTile(
              leading: Icon(i, color: cs.primary),
              title: Text(title),
              subtitle: Text(why, style: const TextStyle(fontSize: 12.5, height: 1.6)),
            ),
        ]),
        SectionTitle(_t('صلاحيات عمرنا ما هنطلبها', 'Permissions we never ask for')),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in never) Chip(avatar: Icon(Icons.block, size: 16, color: cs.error), label: Text(s)),
        ]),
        SectionTitle(_t('الخدمات الخارجية', 'External services')),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              _t('عند الاستماع إلى تلاوة تُحمَّل من EveryAyah.com، وعند فتح تفسير عبر الإنترنت يُحمَّل من Quran.com. لا نرسل إليهم أي بيانات عنك، وما يصلهم هو طلب عادي كأي موقع تفتحه.',
                  'Recitations stream from EveryAyah.com and online tafsir from Quran.com. We send no information about you — they only see a normal web request.'),
              style: const TextStyle(height: 1.7),
            ),
          ),
        ),
      ]),
    );
  }
}
