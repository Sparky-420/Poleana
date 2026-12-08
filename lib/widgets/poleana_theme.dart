// Sistema UI Poleana (Canva, PDF "Poleana UI System", autor Daniel Vargas).
//
// Tokens de color, tipografía y tema oscuro. La paleta de madera clara
// (WoodPalette) queda solo como paleta del tablero, no del chrome de la
// app: aquí todo el chrome es navy oscuro con texto crema.
import 'package:flutter/material.dart';

/// Tokens del sistema UI de Canva.
abstract class PoleanaColors {
  /// Fondo de la app.
  static const Color background = Color(0xFF0F1B2D);

  /// Panel vidrio oscuro (principal).
  static const Color panel = Color(0xFF1E2F45);

  /// Panel vidrio oscuro (variante).
  static const Color panelAlt = Color(0xFF1C2B3F);

  /// Vidrio translúcido sobre el tablero (chips de turno/dados).
  static const Color glass = Color(0xCC1E2F45);

  /// Texto principal crema.
  static const Color cream = Color(0xFFF5EBD9);

  /// Texto crema (variante).
  static const Color creamAlt = Color(0xFFEDE6D6);

  /// Texto secundario gris azulado.
  static const Color muted = Color(0xFF9AA8BC);

  /// Azul: foco / Jugar / Iniciar / Lanzar / Continuar.
  static const Color blue = Color(0xFF2E7CF6);

  /// Rojo: alerta / Capturar / Salir.
  static const Color red = Color(0xFFF04444);

  /// Amarillo: premio / Confirmar / +10. Texto oscuro encima.
  static const Color yellow = Color(0xFFFFC107);

  /// Texto oscuro sobre amarillo.
  static const Color onYellow = Color(0xFF451A03);

  /// Verde: éxito / Listo / Jugar de nuevo / Editar nombre.
  static const Color green = Color(0xFF2ECC71);

  /// Deshabilitado.
  static const Color disabled = Color(0xFF64748B);

  /// Policía: navy + destello rojo/azul.
  static const Color policeNavy = Color(0xFF1B2A6B);
  static const Color policeRed = Color(0xFFF04444);
  static const Color policeBlue = Color(0xFF2E7CF6);

  /// Anillo de selección (crema) y dorado de ficha seleccionada.
  static const Color gold = Color(0xFFFFC107);

  /// Borde suave sobre paneles vidrio.
  static const Color border = Color(0x33F5EBD9);
}

/// Nombre del jugador en memoria (sin persistencia: no se guarda en
/// disco; se pierde al cerrar la app). Lo comparten el menú y la
/// pantalla de Perfil.
class PlayerNameStore {
  static final ValueNotifier<String> name = ValueNotifier<String>('Jugador');
}

/// Tema oscuro de la app: scaffold navy, AppBar navy, botones y cards
/// por defecto en vidrio con texto crema.
ThemeData poleanaTheme() {
  const colorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: PoleanaColors.blue,
    onPrimary: Colors.white,
    secondary: PoleanaColors.green,
    onSecondary: Colors.white,
    error: PoleanaColors.red,
    onError: Colors.white,
    surface: PoleanaColors.panel,
    onSurface: PoleanaColors.cream,
    tertiary: PoleanaColors.yellow,
    onTertiary: PoleanaColors.onYellow,
  );
  return ThemeData(
    brightness: Brightness.dark,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: PoleanaColors.background,
    useMaterial3: true,
    appBarTheme: const AppBarTheme(
      backgroundColor: PoleanaColors.background,
      foregroundColor: PoleanaColors.cream,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: PoleanaColors.cream,
        fontSize: 22,
        fontWeight: FontWeight.bold,
      ),
    ),
    cardTheme: CardThemeData(
      color: PoleanaColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: PoleanaColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      titleTextStyle: const TextStyle(
        color: PoleanaColors.cream,
        fontSize: 22,
        fontWeight: FontWeight.bold,
      ),
      contentTextStyle: const TextStyle(
        color: PoleanaColors.creamAlt,
        fontSize: 16,
        height: 1.4,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: PoleanaColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    textTheme: const TextTheme(
      displayLarge: TextStyle(
          color: PoleanaColors.cream, fontWeight: FontWeight.bold),
      headlineLarge: TextStyle(
          color: PoleanaColors.cream, fontWeight: FontWeight.bold),
      headlineMedium: TextStyle(
          color: PoleanaColors.cream, fontWeight: FontWeight.bold),
      titleLarge: TextStyle(
          color: PoleanaColors.cream, fontWeight: FontWeight.bold),
      titleMedium: TextStyle(color: PoleanaColors.cream),
      bodyLarge: TextStyle(color: PoleanaColors.creamAlt),
      bodyMedium: TextStyle(color: PoleanaColors.creamAlt),
      bodySmall: TextStyle(color: PoleanaColors.muted),
      labelLarge: TextStyle(
          color: PoleanaColors.cream, fontWeight: FontWeight.bold),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: PoleanaColors.panelAlt,
      labelStyle: const TextStyle(color: PoleanaColors.muted),
      hintStyle: const TextStyle(color: PoleanaColors.muted),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide:
            const BorderSide(color: PoleanaColors.border, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide:
            const BorderSide(color: PoleanaColors.blue, width: 2),
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: PoleanaColors.blue,
      inactiveTrackColor: PoleanaColors.disabled.withValues(alpha: 0.5),
      thumbColor: PoleanaColors.cream,
      overlayColor: PoleanaColors.blue.withValues(alpha: 0.15),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: PoleanaColors.blue,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: PoleanaColors.panel,
      contentTextStyle: TextStyle(color: PoleanaColors.cream),
    ),
    dividerColor: PoleanaColors.border,
  );
}
