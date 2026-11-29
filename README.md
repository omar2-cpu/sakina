<p align="center"><img src="tools/icon-512.png" width="110" alt="Sakina icon"></p>

# سكينة — Sakina

**صلاة وقرآن وأذكار — بدون إعلانات، بدون تتبّع، ويعمل بدون إنترنت.**
**Prayer times, Quran & adhkar — no ads, no tracking, works offline.**

[⬇️ تحميل مباشر / Direct download (APK)](https://github.com/omar2-cpu/sakina/releases/latest/download/sakina.apk) · [سياسة الخصوصية / Privacy](PRIVACY.md) · License: GPL-3.0

<p align="center">
<img src="fastlane/metadata/android/ar/images/phoneScreenshots/1_quran_index.png" width="200">
<img src="fastlane/metadata/android/ar/images/phoneScreenshots/2_mushaf_page.png" width="200">
<img src="fastlane/metadata/android/ar/images/phoneScreenshots/3_ayah_menu.png" width="200">
</p>

### English
Sakina is a free, open-source Android app (Flutter). No ads, no analytics, no accounts — all data stays on your device, and the APK contains no Google Play Services / Firebase code.
Highlights: on-device prayer times with a real background adhan, auto-silence, home-screen widget; the Madinah Mushaf (604 pages) in the official KFGQPC Hafs font with 18 reciters, memorization mode and 7 tafsirs; the complete Hisn al-Muslim; Hijri calendar, Qibla, khatma planner, themes and Arabic/English UI.

**Verify the APK signature** (SHA-256 of the signing certificate):
`DA:2A:A4:1F:A6:A8:7B:E1:17:77:E6:58:8C:3B:40:DD:78:FB:8C:63:8B:9B:E4:C6:7C:2A:4C:F3:D6:97:C7:1D`

---

تطبيق أندرويد (Flutter) مجاني ومفتوح المصدر: بدون إعلانات، بدون تتبّع، بدون حسابات. كل البيانات على الجهاز، والتطبيق خالي من مكتبات جوجل المغلقة.

## محتوى الفولدر
| المسار | إيه هو |
|---|---|
| `app/` | تطبيق Flutter |
| `app/lib/` | كود التطبيق (Dart) |
| `app/android/app/src/main/kotlin/` | كود أندرويد الأصلي: الأذان، الصامت، الـ Widget |
| `app/assets/data/` | القرآن (رسم Tanzil + رسم مجمع الملك فهد) بأرقام صفحات مصحف المدينة، التفسير الميسر والجلالين، حصن المسلم، الأربعون النووية |
| `app/assets/fonts/` | خطوط المصحف والواجهة |
| `app/android/app/src/main/res/raw/` | أصوات الأذان |
| `tools/build_data.py` | سكربت تجهيز البيانات |
| `tools/src_audio/` | تسجيلات الأذان الأصلية قبل المعالجة |

## المميزات
**الصلاة:** حساب على الجهاز (٩ طرق حساب + الحنفي)، أذان كامل في الخلفية بخدمة أندرويد (يشتغل والتطبيق مقفول ويرجع بعد إعادة التشغيل)، صوت مختلف للفجر أو ملف من الجهاز، تنبيه قبل الصلاة، تنبيه الإقامة، تعديل يدوي بالدقيقة، الصامت التلقائي وقت الصلاة، Widget للشاشة الرئيسية، سجل الصلوات وعدّاد القضاء، إمساكية رمضان، القبلة.

**القرآن:** وضع صفحات (٦٠٤ صفحة بترقيم مصحف المدينة) ووضع تمرير، ٤ خطوط منها خط حفص الرسمي، ١٨ قارئ مع تمييز الآية الجارية وتحميل للاستماع بدون نت، التحفيظ (تكرار آية/مقطع + إخفاء الآيات للتسميع)، ٧ تفاسير (٢ مدمجين + ٥ أونلاين بتتحفظ بعد أول فتح)، علامات ملونة بملاحظات، بحث في القرآن كله، الختمة بورد يومي وتذكير.

**الأذكار:** حصن المسلم كامل (١٣٢ باب) بعدّادات يومية، سبحة، أذكار مخصصة.

**المزيد:** التقويم الهجري بالمناسبات والأيام البيض، أسماء الله الحسنى، الأربعون النووية، أدعية من القرآن.

**المظهر:** ٨ ثيمات (منها AMOLED وSepia وMaterial You وثيم رمضان تلقائي)، لون تمييز مخصص، تباين عالي، ٥ خطوط واجهة، حجم خط الواجهة والمصحف، عربي/إنجليزي، نسخة احتياطية (تصدير/استيراد ملف).

## البناء
```powershell
cd app
flutter build apk --release
```
الـ APK بيطلع في `app/build/app/outputs/flutter-apk/app-release.apk`.

## ⚠️ مفتاح التوقيع (مهم جدًا)
التطبيق متوقّع بمفتاح خاص في `keys/sakina-release.jks` وكلمة السر في `keys/key.properties.backup`.
- **خد نسخة احتياطية من فولدر `keys` في مكان آمن** (فلاشة + Google Drive). لو ضاع، مش هتقدر تنزّل تحديثات لنفس التطبيق تاني، والناس هتضطر تمسحه وتسطّبه من جديد.
- **ما ترفعوش على GitHub ولا تبعته لحد** (هو متضاف في `.gitignore`).
- بصمة الشهادة (SHA-256) — الناس تقدر تتأكد بيها إن الملف منك:
  `DA:2A:A4:1F:A6:A8:7B:E1:17:77:E6:58:8C:3B:40:DD:78:FB:8C:63:8B:9B:E4:C6:7C:2A:4C:F3:D6:97:C7:1D`

## المصادر والتراخيص
- نص القرآن: [Tanzil](https://tanzil.net) عبر alquran.cloud، ورسم مجمع الملك فهد (QPC Hafs) عبر Quran.com API.
- خط حفص: مجمع الملك فهد لطباعة المصحف الشريف (مسموح بالاستخدام والتوزيع مجانًا بدون تعديل أو بيع).
- خطوط الواجهة وأميري وشهرزاد ونوتو: رخصة SIL Open Font License.
- التفسير: الميسر والجلالين (alquran.cloud)، والباقي من Quran.com API.
- التلاوات: [EveryAyah.com](https://everyayah.com).
- حصن المسلم: hisnmuslim.com — الأربعون النووية: fawazahmed0/hadith-api.
- الأذان: ويكيميديا كومنز — صباح فخري (ملكية عامة)، "Beautiful adhan" (CC0)، "Azan.ogg" لـ Andrewler (CC BY-SA 4.0)، عاقب عزيز لـ Atcovi (CC BY-SA 4.0).
