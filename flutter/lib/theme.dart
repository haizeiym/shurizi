import 'package:material_ui/material_ui.dart';

class AppThemePreset {
  const AppThemePreset({
    required this.id,
    required this.name,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.surface,
    required this.surfaceLow,
    required this.onSurface,
    required this.heroDay,
    required this.onVariant,
    required this.outline,
    required this.monthCardBg,
    required this.todoTints,
  });

  final String id;
  final String name;
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color surface;
  final Color surfaceLow;
  final Color onSurface;
  final Color heroDay;
  final Color onVariant;
  final Color outline;
  final Color monthCardBg;
  final List<Color> todoTints;
}

const appThemePresets = <AppThemePreset>[
  AppThemePreset(
    id: 'cinnabar',
    name: '朱砂棕',
    primary: Color(0xFF7A3B2E),
    onPrimary: Color(0xFFFFF8F3),
    primaryContainer: Color(0xFFF3D2C6),
    onPrimaryContainer: Color(0xFF3B140E),
    surface: Color(0xFFF7F1E8),
    surfaceLow: Color(0xFFFFFAF4),
    onSurface: Color(0xFF2B201A),
    heroDay: Color(0xFF180C07),
    onVariant: Color(0xFF6D6258),
    outline: Color(0xFFD8CBBD),
    monthCardBg: Color(0xFFF6E4D8),
    todoTints: [
      Color(0xFFF8E4DC),
      Color(0xFFE4EEDC),
      Color(0xFFF3EAD3),
      Color(0xFFEFE4D6),
    ],
  ),
  AppThemePreset(
    id: 'pine',
    name: '松烟青',
    primary: Color(0xFF2F5D4E),
    onPrimary: Color(0xFFF4FBF7),
    primaryContainer: Color(0xFFD3E7DD),
    onPrimaryContainer: Color(0xFF123026),
    surface: Color(0xFFECF3EE),
    surfaceLow: Color(0xFFF7FCF8),
    onSurface: Color(0xFF192B24),
    heroDay: Color(0xFF0A2018),
    onVariant: Color(0xFF536A61),
    outline: Color(0xFFC2D4CA),
    monthCardBg: Color(0xFFDCECE3),
    todoTints: [
      Color(0xFFDDEEE4),
      Color(0xFFE6EFE2),
      Color(0xFFDFECEA),
      Color(0xFFE8EFE7),
    ],
  ),
  AppThemePreset(
    id: 'indigo',
    name: '靛蓝墨',
    primary: Color(0xFF2E4A7A),
    onPrimary: Color(0xFFF5F8FF),
    primaryContainer: Color(0xFFD5E1F4),
    onPrimaryContainer: Color(0xFF142442),
    surface: Color(0xFFEDF1F7),
    surfaceLow: Color(0xFFF7FAFF),
    onSurface: Color(0xFF182438),
    heroDay: Color(0xFF0A162B),
    onVariant: Color(0xFF54637A),
    outline: Color(0xFFC4CFE0),
    monthCardBg: Color(0xFFDDE7F6),
    todoTints: [
      Color(0xFFE0E9F7),
      Color(0xFFE3EEF2),
      Color(0xFFE6E5F5),
      Color(0xFFE2EBF4),
    ],
  ),
  AppThemePreset(
    id: 'amber',
    name: '琥珀金',
    primary: Color(0xFF8A5A1E),
    onPrimary: Color(0xFFFFFAF2),
    primaryContainer: Color(0xFFF2DFC0),
    onPrimaryContainer: Color(0xFF3D2508),
    surface: Color(0xFFF6F0E2),
    surfaceLow: Color(0xFFFFFBF0),
    onSurface: Color(0xFF2D2214),
    heroDay: Color(0xFF1C1306),
    onVariant: Color(0xFF73634D),
    outline: Color(0xFFDCCCB2),
    monthCardBg: Color(0xFFF4E4CA),
    todoTints: [
      Color(0xFFF6E7CE),
      Color(0xFFECEFD9),
      Color(0xFFF4E2D0),
      Color(0xFFF0E6D2),
    ],
  ),
];

const customThemeId = 'custom';

AppThemePreset buildCustomThemePreset(Color seed) {
  final hsl = HSLColor.fromColor(seed);
  final hue = hsl.hue;
  final sat = hsl.saturation.clamp(0.24, 0.72);
  final primary = HSLColor.fromAHSL(1, hue, sat, hsl.lightness.clamp(0.28, 0.44)).toColor();
  final onPrimary = primary.computeLuminance() > 0.45 ? const Color(0xFF1A1410) : const Color(0xFFFFFAF5);
  final primaryContainer = HSLColor.fromAHSL(1, hue, (sat * 0.75).clamp(0.18, 0.55), 0.88).toColor();
  final onPrimaryContainer = HSLColor.fromAHSL(1, hue, (sat * 0.85).clamp(0.22, 0.65), 0.16).toColor();
  final surface = HSLColor.fromAHSL(1, hue, (sat * 0.34).clamp(0.10, 0.28), 0.94).toColor();
  final surfaceLow = HSLColor.fromAHSL(1, hue, (sat * 0.28).clamp(0.08, 0.22), 0.98).toColor();
  final onSurface = HSLColor.fromAHSL(1, hue, (sat * 0.42).clamp(0.14, 0.36), 0.15).toColor();
  final heroDay = HSLColor.fromAHSL(1, hue, (sat * 0.48).clamp(0.16, 0.42), 0.08).toColor();
  final onVariant = HSLColor.fromAHSL(1, hue, (sat * 0.26).clamp(0.10, 0.26), 0.40).toColor();
  final outline = HSLColor.fromAHSL(1, hue, (sat * 0.28).clamp(0.10, 0.28), 0.80).toColor();
  final monthCardBg = HSLColor.fromAHSL(1, hue, (sat * 0.58).clamp(0.16, 0.45), 0.90).toColor();
  return AppThemePreset(
    id: customThemeId,
    name: '自定义',
    primary: primary,
    onPrimary: onPrimary,
    primaryContainer: primaryContainer,
    onPrimaryContainer: onPrimaryContainer,
    surface: surface,
    surfaceLow: surfaceLow,
    onSurface: onSurface,
    heroDay: heroDay,
    onVariant: onVariant,
    outline: outline,
    monthCardBg: monthCardBg,
    todoTints: [
      HSLColor.fromAHSL(1, hue, (sat * 0.48).clamp(0.14, 0.38), 0.91).toColor(),
      HSLColor.fromAHSL(1, (hue + 28) % 360, (sat * 0.40).clamp(0.12, 0.34), 0.91).toColor(),
      HSLColor.fromAHSL(1, (hue + 332) % 360, (sat * 0.42).clamp(0.12, 0.34), 0.91).toColor(),
      HSLColor.fromAHSL(1, (hue + 14) % 360, (sat * 0.34).clamp(0.10, 0.28), 0.92).toColor(),
    ],
  );
}

AppThemePreset themePresetById(String id, {int? customColorValue}) {
  if (id == customThemeId && customColorValue != null) {
    return buildCustomThemePreset(Color(customColorValue));
  }
  for (final item in appThemePresets) {
    if (item.id == id) return item;
  }
  return appThemePresets.first;
}

class AppColors {
  static Color primary = const Color(0xFF7A3B2E);
  static Color onPrimary = const Color(0xFFFFF8F3);
  static Color primaryContainer = const Color(0xFFF3D2C6);
  static Color onPrimaryContainer = const Color(0xFF3B140E);
  static Color surface = const Color(0xFFF7F1E8);
  static Color surfaceLow = const Color(0xFFFFFAF4);
  static Color onSurface = const Color(0xFF2B201A);
  static Color heroDay = const Color(0xFF180C07);
  static Color onVariant = const Color(0xFF6D6258);
  static Color outline = const Color(0xFFD8CBBD);
  static Color monthCardBg = const Color(0xFFF6E4D8);
  static List<Color> todoTints = appThemePresets.first.todoTints;

  static void applyPreset(AppThemePreset preset) {
    primary = preset.primary;
    onPrimary = preset.onPrimary;
    primaryContainer = preset.primaryContainer;
    onPrimaryContainer = preset.onPrimaryContainer;
    surface = preset.surface;
    surfaceLow = preset.surfaceLow;
    onSurface = preset.onSurface;
    heroDay = preset.heroDay;
    onVariant = preset.onVariant;
    outline = preset.outline;
    monthCardBg = preset.monthCardBg;
    todoTints = preset.todoTints;
  }
}

class AppFonts {
  static const display = 'Songti SC';
}

List<Color> get todoTints => AppColors.todoTints;

class TrackNodeTheme {
  const TrackNodeTheme({required this.bg, required this.ink, required this.accent});

  final Color bg;
  final Color ink;
  final Color accent;
}

const _trackNodeThemes = <String, TrackNodeTheme>{
  // 法定节日
  '元旦': TrackNodeTheme(bg: Color(0xFFFAE6DE), ink: Color(0xFF9E3324), accent: Color(0xFFC4432E)),
  '春节': TrackNodeTheme(bg: Color(0xFFF9DFDC), ink: Color(0xFF9B1E1A), accent: Color(0xFFC82822)),
  '清明': TrackNodeTheme(bg: Color(0xFFE2EFE3), ink: Color(0xFF2D5B3E), accent: Color(0xFF3F7D56)),
  '劳动节': TrackNodeTheme(bg: Color(0xFFF6ECD4), ink: Color(0xFF835B1F), accent: Color(0xFFB17B26)),
  '端午': TrackNodeTheme(bg: Color(0xFFDFEEE6), ink: Color(0xFF245746), accent: Color(0xFF337860)),
  '中秋': TrackNodeTheme(bg: Color(0xFFF7EAD0), ink: Color(0xFF875A1B), accent: Color(0xFFBA7F25)),
  '国庆': TrackNodeTheme(bg: Color(0xFFF8E0DC), ink: Color(0xFF962420), accent: Color(0xFFC2322B)),

  // 二十四节气
  '立春': TrackNodeTheme(bg: Color(0xFFE6F1DC), ink: Color(0xFF3D692F), accent: Color(0xFF568B42)),
  '雨水': TrackNodeTheme(bg: Color(0xFFE1EEF0), ink: Color(0xFF2F5E6A), accent: Color(0xFF427F8E)),
  '惊蛰': TrackNodeTheme(bg: Color(0xFFEAF0DA), ink: Color(0xFF4E682B), accent: Color(0xFF6B8A3A)),
  '春分': TrackNodeTheme(bg: Color(0xFFF4E6E8), ink: Color(0xFF8A3E4F), accent: Color(0xFFB5566B)),
  '谷雨': TrackNodeTheme(bg: Color(0xFFE0EFE6), ink: Color(0xFF2D6048), accent: Color(0xFF3E8262)),
  '立夏': TrackNodeTheme(bg: Color(0xFFE6F0DF), ink: Color(0xFF3A6533), accent: Color(0xFF508747)),
  '小满': TrackNodeTheme(bg: Color(0xFFF2EED8), ink: Color(0xFF726222), accent: Color(0xFF9B852D)),
  '芒种': TrackNodeTheme(bg: Color(0xFFF4EBD4), ink: Color(0xFF83601E), accent: Color(0xFFB08128)),
  '夏至': TrackNodeTheme(bg: Color(0xFFF9E5DA), ink: Color(0xFF9D4424), accent: Color(0xFFC95A31)),
  '小暑': TrackNodeTheme(bg: Color(0xFFF8E7D8), ink: Color(0xFF964E22), accent: Color(0xFFC2662E)),
  '大暑': TrackNodeTheme(bg: Color(0xFFF9E2D6), ink: Color(0xFFA23C22), accent: Color(0xFFCE502E)),
  '立秋': TrackNodeTheme(bg: Color(0xFFF4EBD6), ink: Color(0xFF7F5C24), accent: Color(0xFFAA7B31)),
  '处暑': TrackNodeTheme(bg: Color(0xFFF3E8D4), ink: Color(0xFF7E5528), accent: Color(0xFFA87236)),
  '白露': TrackNodeTheme(bg: Color(0xFFE7EDF0), ink: Color(0xFF3E5968), accent: Color(0xFF56798C)),
  '秋分': TrackNodeTheme(bg: Color(0xFFF6E9D2), ink: Color(0xFF885D1F), accent: Color(0xFFB67E2B)),
  '寒露': TrackNodeTheme(bg: Color(0xFFEBEAE4), ink: Color(0xFF545A4D), accent: Color(0xFF727A68)),
  '霜降': TrackNodeTheme(bg: Color(0xFFF5E3DD), ink: Color(0xFF8C3B2F), accent: Color(0xFFB85141)),
  '立冬': TrackNodeTheme(bg: Color(0xFFE4EAEF), ink: Color(0xFF395066), accent: Color(0xFF4F6E8B)),
  '小雪': TrackNodeTheme(bg: Color(0xFFE5EDF3), ink: Color(0xFF385770), accent: Color(0xFF4D7696)),
  '大雪': TrackNodeTheme(bg: Color(0xFFE2EBF4), ink: Color(0xFF2F4F6E), accent: Color(0xFF426C94)),
  '冬至': TrackNodeTheme(bg: Color(0xFFEBE4EC), ink: Color(0xFF5D3D63), accent: Color(0xFF7E5485)),
  '小寒': TrackNodeTheme(bg: Color(0xFFE2EBF0), ink: Color(0xFF315263), accent: Color(0xFF447087)),
  '大寒': TrackNodeTheme(bg: Color(0xFFE0EAEB), ink: Color(0xFF2A5156), accent: Color(0xFF3B6E75)),

  // 十二星座
  '摩羯座': TrackNodeTheme(bg: Color(0xFFEBE6DF), ink: Color(0xFF594A3C), accent: Color(0xFF7B6652)),
  '水瓶座': TrackNodeTheme(bg: Color(0xFFE1EEF4), ink: Color(0xFF2B5B73), accent: Color(0xFF3B7C9C)),
  '双鱼座': TrackNodeTheme(bg: Color(0xFFEAE5F3), ink: Color(0xFF544278), accent: Color(0xFF725AA1)),
  '白羊座': TrackNodeTheme(bg: Color(0xFFF8E3DE), ink: Color(0xFF9C3728), accent: Color(0xFFC84A37)),
  '金牛座': TrackNodeTheme(bg: Color(0xFFE6EFE0), ink: Color(0xFF446334), accent: Color(0xFF5C8547)),
  '双子座': TrackNodeTheme(bg: Color(0xFFF5EED6), ink: Color(0xFF7D661E), accent: Color(0xFFA88929)),
  '巨蟹座': TrackNodeTheme(bg: Color(0xFFE5ECF2), ink: Color(0xFF3D576E), accent: Color(0xFF537594)),
  '狮子座': TrackNodeTheme(bg: Color(0xFFF8EAD2), ink: Color(0xFF915D19), accent: Color(0xFFC27E22)),
  '处女座': TrackNodeTheme(bg: Color(0xFFE7EDE4), ink: Color(0xFF485E45), accent: Color(0xFF62805E)),
  '天秤座': TrackNodeTheme(bg: Color(0xFFF4E6EC), ink: Color(0xFF823F5B), accent: Color(0xFFAD557A)),
  '天蝎座': TrackNodeTheme(bg: Color(0xFFEEE3EC), ink: Color(0xFF6B355F), accent: Color(0xFF8F4880)),
  '射手座': TrackNodeTheme(bg: Color(0xFFE8ECDF), ink: Color(0xFF4A5C30), accent: Color(0xFF657D41)),
};

TrackNodeTheme trackNodeTheme(String name, {required TrackNodeTheme fallback}) {
  final base = _trackNodeThemes[name] ?? fallback;
  // 提升背景与强调色鲜活度，同时轻柔融入当前 App 主题基调
  final hslBg = HSLColor.fromColor(Color.lerp(base.bg, AppColors.primaryContainer, 0.24)!);
  final vividBg = hslBg
      .withSaturation((hslBg.saturation + 0.16).clamp(0.24, 0.72))
      .withLightness(hslBg.lightness.clamp(0.84, 0.92))
      .toColor();
  final hslAccent = HSLColor.fromColor(Color.lerp(base.accent, AppColors.primary, 0.22)!);
  final vividAccent = hslAccent
      .withSaturation((hslAccent.saturation + 0.14).clamp(0.42, 0.85))
      .withLightness(hslAccent.lightness.clamp(0.36, 0.50))
      .toColor();
  return TrackNodeTheme(
    bg: vividBg,
    ink: Color.lerp(base.ink, AppColors.primary, 0.20)!,
    accent: vividAccent,
  );
}

ThemeData buildTheme([AppThemePreset? preset]) {
  final active = preset ?? appThemePresets.first;
  AppColors.applyPreset(active);
  final scheme = ColorScheme.fromSeed(
    seedColor: active.primary,
    brightness: Brightness.light,
    primary: active.primary,
    onPrimary: active.onPrimary,
    primaryContainer: active.primaryContainer,
    onPrimaryContainer: active.onPrimaryContainer,
    surface: AppColors.surface,
    onSurface: AppColors.onSurface,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.surface,
    fontFamily: 'PingFang SC',
  );
}
