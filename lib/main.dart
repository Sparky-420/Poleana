import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'theme/wood_theme.dart';

void main() {
  runApp(const PoleanaApp());
}

class PoleanaApp extends StatelessWidget {
  const PoleanaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Poleana',
      debugShowCheckedModeBanner: false,
      theme: Wood.theme(),
      home: const HomeScreen(),
    );
  }
}
