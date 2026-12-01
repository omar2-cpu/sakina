import 'package:material_ui/material_ui.dart';

import 'settings.dart';

class AppTheme {
  final String id, ar, en;
  final Color seed, gold;
  final Color? lightSurface, darkSurface;
  final Brightness? force; // ثيمات بوضع ثابت (زي AMOLED)
  const AppTheme(this.id, this.ar, this.en, this.seed,
      {this.gold = const Color(0xFFB8893B), this.lightSurface, this.darkSurface, this.force});
}

const themes = [
  // ألوان هوية سكينة (من الأيقونة)
  AppTheme('green', 'أخضر سكينة', 'Sakina green', Color(0xFF15804C),
      lightSurface: Color(0xFFF5F8F6), darkSurface: Color(0xFF0D1712), gold: Color(0xFFE2A82E)),
  AppTheme('forest', 'الأخضر الغامق', 'Forest green', Color(0xFF1F4D3F),
      lightSurface: Color(0xFFF6F1E7), darkSurface: Color(0xFF111715)),
  AppTheme('amoled', 'ليلي أسود (AMOLED)', 'AMOLED black', Color(0xFF6FBF9F),
      darkSurface: Color(0xFF000000), force: Brightness.dark, gold: Color(0xFFD8B26A)),
  AppTheme('sepia', 'ورقي (Sepia)', 'Sepia paper', Color(0xFF7A5C3A),
      lightSurface: Color(0xFFF4ECD8), darkSurface: Color(0xFF1E1A14), gold: Color(0xFFA0712E)),
  AppTheme('blue', 'أزرق هادئ', 'Calm blue', Color(0xFF2C5D8A),
      lightSurface: Color(0xFFF2F5F9), darkSurface: Color(0xFF0F151C)),
  AppTheme('sand', 'رملي', 'Sand', Color(0xFFA07845),
      lightSurface: Color(0xFFF8F1E4), darkSurface: Color(0xFF1B1611)),
  AppTheme('purple', 'بنفسجي', 'Purple', Color(0xFF5B3F8C),
      lightSurface: Color(0xFFF6F2FA), darkSurface: Color(0xFF15111C)),
  AppTheme('ramadan', 'رمضان', 'Ramadan', Color(0xFF3B2A6B),
      lightSurface: Color(0xFFF7F2E8), darkSurface: Color(0xFF120E1F), gold: Color(0xFFD4A537)),
  AppTheme('dynamic', 'ألوان خلفية موبايلك (Material You)', 'Material You (wallpaper colors)', Color(0xFF1F4D3F)),
];

AppTheme themeById(String id) => themes.firstWhere((x) => x.id == id, orElse: () => themes.first);

class FontOption {
  final String family, ar, en;
  const FontOption(this.family, this.ar, this.en);
}

const quranFonts = [
  FontOption('KFGQPC', 'حفص — مجمع الملك فهد (مصحف المدينة)', 'KFGQPC Hafs (Madinah Mushaf)'),
  FontOption('AmiriQuran', 'أميري قرآن', 'Amiri Quran'),
  FontOption('Scheherazade', 'شهرزاد الجديد', 'Scheherazade New'),
  FontOption('NotoNaskh', 'نوتو نسخ', 'Noto Naskh Arabic'),
];
const uiFonts = [
  FontOption('NotoKufi', 'نوتو كوفي', 'Noto Kufi Arabic'),
  FontOption('IBMPlex', 'IBM Plex عربي', 'IBM Plex Sans Arabic'),
  FontOption('Cairo', 'القاهرة (Cairo)', 'Cairo'),
  FontOption('Tajawal', 'تجوال', 'Tajawal'),
  FontOption('Readex', 'ريدكس برو', 'Readex Pro'),
];

const accentChoices = [
  null, 0xFF15804C, 0xFF1F4D3F, 0xFF2C5D8A, 0xFF7A5C3A, 0xFF5B3F8C, 0xFFB03A48, 0xFF0F7C80, 0xFFB8893B, 0xFF37474F,
];

/// يبني ThemeData من الإعدادات الحالية (وألوان النظام لو Material You)
ThemeData buildTheme(Brightness b, {ColorScheme? dynamicScheme, bool ramadan = false}) {
  var th = themeById(settings['theme'] as String);
  if (ramadan && settings['ramadanTheme'] == true && th.id != 'amoled') th = themeById('ramadan');
  if (th.force != null) b = th.force!;
  final accent = settings['accent'] as int?;
  final hc = settings['highContrast'] == true;

  ColorScheme cs;
  if (th.id == 'dynamic' && dynamicScheme != null) {
    cs = dynamicScheme;
  } else {
    cs = ColorScheme.fromSeed(seedColor: accent != null ? Color(accent) : th.seed, brightness: b);
    final surface = b == Brightness.light ? th.lightSurface : th.darkSurface;
    if (surface != null) cs = cs.copyWith(surface: surface);
    if (b == Brightness.light && accent == null) cs = cs.copyWith(primary: th.seed);
  }
  if (hc) {
    cs = cs.copyWith(
      surface: b == Brightness.light ? Colors.white : Colors.black,
      onSurface: b == Brightness.light ? Colors.black : Colors.white,
      onSurfaceVariant: b == Brightness.light ? const Color(0xFF222222) : const Color(0xFFE0E0E0),
    );
  }
  final font = settings['uiFont'] as String;
  return ThemeData(
    colorScheme: cs,
    brightness: b,
    fontFamily: font,
    scaffoldBackgroundColor: cs.surface,
    extensions: [Gold(th.gold), Brand.of(cs, b, th.id)],
    textTheme: _typeScale(b == Brightness.light ? Colors.black : Colors.white),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Color.alphaBlend(cs.primary.withValues(alpha: b == Brightness.light ? 0.035 : 0.07), cs.surface),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: hc ? 1 : 0.5)),
      ),
      margin: EdgeInsets.zero,
    ),
    appBarTheme: AppBarTheme(backgroundColor: cs.surface, surfaceTintColor: Colors.transparent, centerTitle: false),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Color.alphaBlend(cs.primary.withValues(alpha: 0.05), cs.surface),
      indicatorColor: cs.primary.withValues(alpha: 0.15),
      labelTextStyle: WidgetStatePropertyAll(TextStyle(fontFamily: font, fontSize: 12)),
    ),
  );
}

/// مقاسات الخطوط الموحّدة في التطبيق كله
TextTheme _typeScale(Color base) => TextTheme(
      displaySmall: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, height: 1.25, color: base),
      headlineSmall: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.35, color: base),
      titleLarge: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, height: 1.4, color: base),
      titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.45, color: base),
      titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, height: 1.45, color: base),
      bodyLarge: TextStyle(fontSize: 16, height: 1.6, color: base),
      bodyMedium: TextStyle(fontSize: 14.5, height: 1.6, color: base),
      bodySmall: TextStyle(fontSize: 12.5, height: 1.55, color: base.withValues(alpha: 0.7)),
      labelLarge: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: base),
    );

/// مسافات موحّدة
class Sp {
  static const xs = 4.0, s = 8.0, m = 12.0, l = 16.0, xl = 24.0, xxl = 32.0;
}

/// ألوان الهوية: تدرّج البطاقة الرئيسية (نفس تدرّج الأيقونة)
class Brand extends ThemeExtension<Brand> {
  final Color heroTop, heroBottom, onHero;
  const Brand(this.heroTop, this.heroBottom, this.onHero);
  static Brand of(ColorScheme cs, Brightness b, String theme) {
    if (theme == 'green') {
      return b == Brightness.light
          ? const Brand(Color(0xFF4CC57A), Color(0xFF128049), Colors.white)
          : const Brand(Color(0xFF1F7D50), Color(0xFF0B3D27), Colors.white);
    }
    return Brand(cs.primary, Color.lerp(cs.primary, Colors.black, 0.35)!, cs.onPrimary);
  }

  @override
  Brand copyWith({Color? heroTop, Color? heroBottom, Color? onHero}) =>
      Brand(heroTop ?? this.heroTop, heroBottom ?? this.heroBottom, onHero ?? this.onHero);
  @override
  Brand lerp(Brand? o, double t) => o == null
      ? this
      : Brand(Color.lerp(heroTop, o.heroTop, t)!, Color.lerp(heroBottom, o.heroBottom, t)!, Color.lerp(onHero, o.onHero, t)!);
}

/// لون ذهبي للزخارف
class Gold extends ThemeExtension<Gold> {
  final Color color;
  const Gold(this.color);
  @override
  Gold copyWith({Color? color}) => Gold(color ?? this.color);
  @override
  Gold lerp(Gold? other, double t) => Gold(Color.lerp(color, other?.color, t)!);
}

extension ThemeX on BuildContext {
  ColorScheme get cs => Theme.of(this).colorScheme;
  Color get gold => Theme.of(this).extension<Gold>()?.color ?? const Color(0xFFB8893B);
  TextTheme get tt => Theme.of(this).textTheme;
  Brand get brand => Theme.of(this).extension<Brand>() ?? Brand.of(cs, Theme.of(this).brightness, 'x');
}
