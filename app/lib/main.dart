import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() => runApp(const MeetingAiApp());

class MeetingAiApp extends StatelessWidget {
  const MeetingAiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MeetingAI',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const HomeScreen(),
    );
  }
}
