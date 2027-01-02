import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'home_screen.dart';
import 'notifications.dart';
import 'rive_assets.dart';
import 'storage.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initRive();
  await initNotifications();
  final initialSettings = await loadAppSettings();
  final initialPreset = themePresetById(
    initialSettings.themeId,
    customColorValue: initialSettings.customThemeColor,
  );
  AppColors.applyPreset(initialPreset);
  runApp(
    ShuriziApp(
      initialThemeId: initialPreset.id,
      initialCustomColor: initialSettings.customThemeColor,
    ),
  );
}

class ShuriziApp extends StatefulWidget {
  const ShuriziApp({super.key, this.initialThemeId = 'cinnabar', this.initialCustomColor});
  final String initialThemeId;
  final int? initialCustomColor;

  @override
  State<ShuriziApp> createState() => _ShuriziAppState();
}

class _ShuriziAppState extends State<ShuriziApp> {
  late String themeId;
  int? customColor;

  @override
  void initState() {
    super.initState();
    themeId = widget.initialThemeId;
    customColor = widget.initialCustomColor;
  }

  void _handleThemeChanged(String nextThemeId, int? nextCustomColor) {
    if (themeId == nextThemeId && customColor == nextCustomColor) return;
    setState(() {
      themeId = nextThemeId;
      customColor = nextCustomColor;
    });
  }

  @override
  Widget build(BuildContext context) {
    final preset = themePresetById(themeId, customColorValue: customColor);
    return MaterialApp(
      title: '数日子',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(preset),
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: HomeScreen(onThemeChanged: _handleThemeChanged),
    );
  }
}
