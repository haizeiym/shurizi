import 'package:material_ui/material_ui.dart';

class AppColors {
  static const primary = Color(0xFF7A3B2E);
  static const onPrimary = Color(0xFFFFF8F3);
  static const primaryContainer = Color(0xFFF3D2C6);
  static const onPrimaryContainer = Color(0xFF3B140E);
  static const surface = Color(0xFFF7F1E8);
  static const surfaceLow = Color(0xFFFFFAF4);
  static const onSurface = Color(0xFF241C16);
  static const onVariant = Color(0xFF6D6258);
  static const outline = Color(0xFFD8CBBD);
}

class AppFonts {
  static const display = 'Songti SC';
}

const todoTints = [
  Color(0xFFF8E4DC),
  Color(0xFFE4EEDC),
  Color(0xFFF3EAD3),
  Color(0xFFEFE4D6),
];

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: Brightness.light,
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    primaryContainer: AppColors.primaryContainer,
    onPrimaryContainer: AppColors.onPrimaryContainer,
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
