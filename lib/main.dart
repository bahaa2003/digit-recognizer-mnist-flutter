import 'package:flutter/material.dart';

import 'screens/draw_screen.dart';

void main() => runApp(const DigitRecognizerApp());

class DigitRecognizerApp extends StatelessWidget {
  const DigitRecognizerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Digit Recognizer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo, brightness: Brightness.dark),
        useMaterial3: true,
      ),
      home: const DrawScreen(),
    );
  }
}
