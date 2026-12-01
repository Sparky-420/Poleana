import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'screens/home_screen.dart';
import 'widgets/chess_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    // Sin Firebase la app sigue funcionando: los modos locales
    // (contra CPU y local entre amigos) no lo necesitan.
    debugPrint('Firebase no disponible: $e');
  }
  runApp(const PoleanaApp());
}

class PoleanaApp extends StatelessWidget {
  const PoleanaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Poleana',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: WoodPalette.brown,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: WoodPalette.cell,
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: WoodPalette.frame,
          foregroundColor: Colors.white,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
