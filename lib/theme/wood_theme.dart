import 'package:flutter/material.dart';

/// Sistema visual Poleana basado en el diseño de Canva:
/// navy profundo, paneles de vidrio, tipografía clara y acentos por estado.
class Wood {
  static const bg = Color(0xFF071426);
  static const bg2 = Color(0xFF0B1B31);
  static const ink = Color(0xFFF3F6FC);
  static const muted = Color(0xFFA9B8CC);
  static const panel = Color(0xCC142943);
  static const panel2 = Color(0xFF1A3452);
  static const chipBg = Color(0xFF10243B);
  static const line = Color(0x3D9AB1CC);
  static const amber = Color(0xFF3488F5);
  static const amber2 = Color(0xFF2369D5);
  static const gold = Color(0xFFFFC928);
  static const onAmber = Color(0xFFFFFFFF);
  static const danger = Color(0xFFFF5C68);
  static const success = Color(0xFF43D6A0);
  static const blue = Color(0xFF4C9EFF);
  static const red = Color(0xFFFF626E);
  static const yellow = Color(0xFFFFC247);
  static const green = Color(0xFF43D6A0);

  static const amberGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3488F5), Color(0xFF2369D5)],
  );

  static ThemeData theme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: blue,
      brightness: Brightness.dark,
    ).copyWith(
      primary: blue,
      onPrimary: Colors.white,
      secondary: amber,
      surface: panel2,
      onSurface: ink,
      error: danger,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg2,
      dialogTheme: DialogThemeData(
        backgroundColor: panel2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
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
          minimumSize: const Size(56, 56),
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          minimumSize: const Size(56, 56),
          side: const BorderSide(color: line),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: panel2,
        contentTextStyle: TextStyle(color: ink),
        behavior: SnackBarBehavior.floating,
      ),
      popupMenuTheme: const PopupMenuThemeData(color: panel2),
      cardTheme: CardThemeData(
        color: panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: line),
        ),
      ),
    );
  }
}

class WoodBackground extends StatelessWidget {
  const WoodBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(-0.7, -1.0),
          radius: 1.5,
          colors: [Color(0xFF183A5C), Color(0xFF0B1B31), Wood.bg],
          stops: [0, 0.48, 1],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _AmbientGlowPainter()),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _AmbientGlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..shader = RadialGradient(
        colors: [const Color(0x224C9EFF), Colors.transparent],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * .9, size.height * .18),
        radius: size.width * .72,
      ));
    canvas.drawRect(Offset.zero & size, p);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class AmberButton extends StatelessWidget {
  const AmberButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 56,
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
      opacity: enabled ? 1 : 0.42,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: enabled ? Wood.amberGradient : null,
          color: enabled ? null : Wood.panel2,
          borderRadius: BorderRadius.circular(18),
          boxShadow: enabled
              ? const [BoxShadow(color: Color(0x443488F5), blurRadius: 22, offset: Offset(0, 7))]
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onPressed,
            child: SizedBox(
              height: height,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: Wood.onAmber, size: 22),
                    const SizedBox(width: 9),
                  ],
                  Flexible(
                    child: Text(label,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Wood.onAmber, fontWeight: FontWeight.w900, fontSize: 16)),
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
  fontWeight: FontWeight.w900,
  color: Wood.ink,
  letterSpacing: 0.2,
);
const woodLabelStyle = TextStyle(
  color: Wood.muted,
  fontSize: 12,
  fontWeight: FontWeight.w800,
  letterSpacing: 1.5,
);
