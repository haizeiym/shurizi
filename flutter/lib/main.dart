import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'home_screen.dart';
import 'notifications.dart';
import 'rive_assets.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initRive();
  await initNotifications();
  runApp(const ShuriziApp());
}

class ShuriziApp extends StatelessWidget {
  const ShuriziApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '数日子',
      debugShowCheckedModeBanner: true,
      theme: buildTheme(),
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const HomeScreen(),
      themeMode: .system,
      debugShowMaterialGrid: false,
    );
  }
}
