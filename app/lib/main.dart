import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'settings.dart';
import 'strings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized(); // needed before using plugins
  L.lang.value = await Settings.language(); // SharedPreferences (Chapter 5)
  themeMode.value = await Settings.themeMode();
  runApp(const MeetingAiApp());
}

class MeetingAiApp extends StatelessWidget {
  const MeetingAiApp({super.key});

  ThemeData _theme(Brightness b) => ThemeData(
        colorSchemeSeed: const Color(0xFF7C5CFC),
        brightness: b,
        useMaterial3: true,
      );

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: L.lang,
      builder: (context, lang, _) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: themeMode,
          builder: (context, mode, _) {
            return MaterialApp(
              title: 'MeetingAI',
              debugShowCheckedModeBanner: false,
              theme: _theme(Brightness.light),
              darkTheme: _theme(Brightness.dark),
              themeMode: mode,
              // Arabic is written right-to-left
              builder: (context, child) => Directionality(
                textDirection: L.isRtl ? TextDirection.rtl : TextDirection.ltr,
                child: child!,
              ),
              // the key rebuilds the home screen when the language changes
              home: HomeScreen(key: ValueKey(lang)),
            );
          },
        );
      },
    );
  }
}
