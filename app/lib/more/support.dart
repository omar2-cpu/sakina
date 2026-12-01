import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/settings.dart';
import '../core/theme.dart';
import '../core/ui.dart';

/// بيانات الدعم — التحويل بيتم من تطبيق البنك نفسه، والتطبيق عمره ما يشوف أي بيانات دفع
const instapayAddress = 'ajjxy1@instapay';
const instapayLink = 'https://ipn.eg/S/ajjxy1/instapay/0wJaeu';

class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  String _t(String ar, String en) => settings.isAr ? ar : en;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    Widget point(IconData i, String s) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(i, size: 20, color: context.gold),
            const SizedBox(width: 10),
            Expanded(child: Text(s)),
          ]),
        );
    return Scaffold(
      appBar: AppBar(title: Text(_t('ادعم سكينة', 'Support Sakina'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Icon(Icons.volunteer_activism, size: 56, color: cs.primary),
        const SizedBox(height: 12),
        Text(_t('سكينة مجاني وهيفضل مجاني', 'Sakina is free and will stay free'),
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(
          _t('من غير إعلانات، ومن غير تتبّع، ومن غير ما نبيع بياناتك. لو التطبيق نفعك وحابب تساهم في استمراره، دعمك صدقة جارية بإذن الله 🤍',
              'No ads, no tracking, no selling your data. If Sakina benefits you, your support keeps it going 🤍'),
          textAlign: TextAlign.center,
          style: TextStyle(color: cs.onSurfaceVariant, height: 1.7),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(children: [
              Text('InstaPay', style: TextStyle(fontWeight: FontWeight.w700, color: cs.primary, fontSize: 16)),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                padding: const EdgeInsets.all(8),
                child: QrImageView(data: instapayLink, size: 190, backgroundColor: Colors.white),
              ),
              const SizedBox(height: 12),
              SelectableText(instapayAddress, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () async {
                      final ok = await launchUrl(Uri.parse(instapayLink), mode: LaunchMode.externalApplication);
                      if (!ok && context.mounted) toast(context, _t('تعذّر فتح الرابط', 'Could not open link'));
                    },
                    icon: const Icon(Icons.open_in_new),
                    label: Text(_t('افتح InstaPay', 'Open InstaPay')),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  tooltip: _t('نسخ العنوان', 'Copy address'),
                  onPressed: () {
                    Clipboard.setData(const ClipboardData(text: instapayAddress));
                    toast(context, _t('تم نسخ العنوان', 'Address copied'));
                  },
                  icon: const Icon(Icons.copy),
                ),
              ]),
            ]),
          ),
        ),
        SectionTitle(_t('دعمك بيروح فين؟', 'Where does it go?')),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              point(Icons.code, _t('تطوير مميزات جديدة وإصلاح المشاكل', 'New features and fixes')),
              point(Icons.record_voice_over_outlined, _t('شراء حقوق أصوات أذان وتلاوات إضافية', 'Licensing more adhan and recitation audio')),
              point(Icons.cloud_outlined, _t('تكاليف السيرفر والنشر على المتاجر', 'Server and store costs')),
              point(Icons.phone_iphone, _t('نسخة الآيفون', 'An iPhone version')),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: cs.primary.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Icon(Icons.lock_outline, color: cs.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _t('يتم التحويل من تطبيق البنك أو InstaPay الخاص بك، ولا يطلب سكينة أي بيانات بنكية ولا يطّلع عليها.',
                      'Payment happens in your own bank/InstaPay app. Sakina never asks for or sees any card or bank data.'),
                  style: const TextStyle(fontSize: 13, height: 1.6),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Text(_t('والدعم لا يقتصر على المال: دعوة صادقة، أو مشاركة التطبيق مع من يحتاجه، دعمٌ كبير أيضًا.', 'A prayer or sharing the app with a friend is great support too 🌿'),
            textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
      ]),
    );
  }
}
