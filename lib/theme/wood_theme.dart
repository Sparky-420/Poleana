import 'package:flutter/material.dart';

/// Sistema visual Poleana UI System: navy, azul de acción, rojo de alerta y amarillo de premio.
class Wood {
  static const bg = Color(0xFF07111F);
  static const bg2 = Color(0xFF101B2B);
  static const ink = Color(0xFFF4EAD8);
  static const muted = Color(0xFFA9B6C7);
  static const panel = Color(0xFF18283B);
  static const panel2 = Color(0xFF101B2B);
  static const chipBg = Color(0xFF18283B);
  static const line = Color(0x557A91AC);
  static const amber = Color(0xFF3388FF);
  static const amber2 = Color(0xFF2368D8);
  static const gold = Color(0xFFFFC928);
  static const onAmber = Color(0xFFF4EAD8);
  static const danger = Color(0xFFFF4D4D);

  static const amberGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [amber, amber2],
  );

  static ThemeData theme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: amber,
      brightness: Brightness.dark,
    ).copyWith(
      primary: amber,
      onPrimary: onAmber,
      secondary: gold,
      surface: panel,
      onSurface: ink,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg2,
      dialogTheme: DialogThemeData(
        backgroundColor: panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: line),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: ink,
        elevation: 0,
        centerTitle: false,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: amber,
          foregroundColor: onAmber,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          minimumSize: const Size(48, 48),
          side: const BorderSide(color: line),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: panel2,
        contentTextStyle: TextStyle(color: ink),
        behavior: SnackBarBehavior.floating,
      ),
      popupMenuTheme: const PopupMenuThemeData(color: panel2),
    );
  }
}

/// Fondo de mesa de madera con luz cálida y viñeta.
class WoodBackground extends StatelessWidget {
  const WoodBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -1.1),
          radius: 1.4,
          colors: [Color(0xFF18283B), Color(0xFF101B2B), Wood.bg],
          stops: [0, 0.48, 1],
        ),
      ),
      child: child,
    );
  }
}

/// Botón principal ámbar con degradado.
class AmberButton extends StatelessWidget {
  const AmberButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 52,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: enabled ? 1 : 0.45,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: Wood.amberGradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: enabled
              ? const [
                  BoxShadow(
                    color: Color(0x66E8A33D),
                    blurRadius: 16,
                    offset: Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onPressed,
            child: SizedBox(
              height: height,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: Wood.onAmber, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Wood.onAmber,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const woodTitleStyle = TextStyle(
  fontFamily: 'serif',
  fontWeight: FontWeight.w800,
  color: Wood.ink,
  letterSpacing: 0.5,
);

const woodLabelStyle = TextStyle(
  color: Wood.gold,
  fontSize: 12,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.6,
);
