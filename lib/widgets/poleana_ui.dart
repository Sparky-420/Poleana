// Widgets reutilizables del sistema UI Poleana (Canva).
//
// Todas las pantallas usan estos componentes; no se duplican estilos
// a mano en cada screen. Botones pill, altura táctil mínima 72 px en
// acciones principales (56-64 en secundarias), radio 16, texto bold
// 18-20. Música/sonido: SOLO preferencia visual por ahora — no hay
// motor de audio en la app, los sliders guardan un valor local y no
// suenan nada.
import 'package:flutter/material.dart';

import '../game/poleana_engine.dart';
import 'poleana_theme.dart';
import 'player_colors.dart';

/// Variantes de botón del sistema UI.
enum PoleanaButtonVariant {
  primary, // Azul: Jugar / Iniciar / Lanzar / Continuar.
  danger, // Rojo: Capturar / Salir.
  warning, // Amarillo: Confirmar / +10 (texto oscuro encima).
  success, // Verde: Listo / Jugar de nuevo / Editar nombre.
  ghost, // Panel vidrio con texto crema.
  navy, // Navy: Volver al menú.
}

/// Botón pill del sistema UI. Con [onPressed] null queda deshabilitado
/// (gris, sin fingir que funciona).
class PoleanaButton extends StatelessWidget {
  const PoleanaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = PoleanaButtonVariant.primary,
    this.icon,
    this.height = 72,
    this.fontSize = 20,
    this.expanded = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final PoleanaButtonVariant variant;
  final IconData? icon;
  final double height;
  final double fontSize;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final Color bg;
    final Color fg;
    final Color borderColor;
    switch (variant) {
      case PoleanaButtonVariant.primary:
        bg = PoleanaColors.blue;
        fg = Colors.white;
        borderColor = Colors.transparent;
      case PoleanaButtonVariant.danger:
        bg = PoleanaColors.red;
        fg = Colors.white;
        borderColor = Colors.transparent;
      case PoleanaButtonVariant.warning:
        bg = PoleanaColors.yellow;
        fg = PoleanaColors.onYellow;
        borderColor = Colors.transparent;
      case PoleanaButtonVariant.success:
        bg = PoleanaColors.green;
        fg = Colors.white;
        borderColor = Colors.transparent;
      case PoleanaButtonVariant.ghost:
        bg = PoleanaColors.panel;
        fg = PoleanaColors.cream;
        borderColor = PoleanaColors.border;
      case PoleanaButtonVariant.navy:
        bg = PoleanaColors.panelAlt;
        fg = PoleanaColors.cream;
        borderColor = PoleanaColors.border;
    }
    final button = SizedBox(
      height: height,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: enabled ? bg : PoleanaColors.disabled,
          foregroundColor:
              enabled ? fg : PoleanaColors.cream.withValues(alpha: 0.6),
          disabledBackgroundColor: PoleanaColors.disabled,
          disabledForegroundColor:
              PoleanaColors.cream.withValues(alpha: 0.6),
          elevation: enabled ? 4 : 0,
          shadowColor: Colors.black54,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: borderColor, width: 1.5),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 22),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (!expanded) return button;
    return SizedBox(width: double.infinity, child: button);
  }
}

/// Panel vidrio oscuro: fondo translúcido, radio 20-24, sombra de
/// contacto, borde suave.
class PoleanaPanel extends StatelessWidget {
  const PoleanaPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 22,
    this.color,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? PoleanaColors.panel,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: PoleanaColors.border, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Chip superior "Turno de X": vidrio oscuro sobre el tablero.
class TurnChip extends StatelessWidget {
  const TurnChip({super.key, required this.playerName, this.color});

  final String playerName;
  final PlayerColor? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: PoleanaColors.glass,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PoleanaColors.border, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (color != null) ...[
            PlayerDot(color: color!, size: 18),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              'Turno de $playerName',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: PoleanaColors.cream,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Chip superior "Dados · d1 + d2": vidrio oscuro sobre el tablero.
class DiceChip extends StatelessWidget {
  const DiceChip({super.key, required this.die1, required this.die2});

  final int? die1;
  final int? die2;

  @override
  Widget build(BuildContext context) {
    final text = die1 != null && die2 != null
        ? 'Dados · $die1 + $die2'
        : 'Dados · —';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: PoleanaColors.glass,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PoleanaColors.border, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: PoleanaColors.cream,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

/// Punto de color del jugador.
class PlayerDot extends StatelessWidget {
  const PlayerDot({super.key, required this.color, this.size = 16});

  final PlayerColor color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: playerColorValue(color),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white70, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
    );
  }
}

/// Avatar del jugador: círculo con su inicial y su color.
/// Sin fotos ni personajes 3D: la identidad es el color + inicial.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    super.key,
    required this.name,
    required this.color,
    this.size = 56,
  });

  final String name;
  final PlayerColor color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: playerColorValue(color),
        shape: BoxShape.circle,
        border: Border.all(color: PoleanaColors.cream, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: TextStyle(
          color: onPlayerColor(color),
          fontSize: size * 0.42,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

/// Hoja inferior del sistema UI: título, contenido y botón Cancelar.
Future<T?> showPoleanaBottomSheet<T>({
  required BuildContext context,
  required String title,
  required Widget child,
  String cancelLabel = 'Cancelar',
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: PoleanaColors.panel,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 48,
              height: 5,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: PoleanaColors.disabled,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: PoleanaColors.cream,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    cancelLabel,
                    style: const TextStyle(
                      color: PoleanaColors.muted,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(child: child),
          ],
        ),
      ),
    ),
  );
}

/// Diálogo del sistema UI: título grande crema, contenido y acciones
/// como botones pill. [actions] son widgets (normalmente
/// PoleanaButton) apilados.
Future<T?> showPoleanaDialog<T>({
  required BuildContext context,
  required String title,
  required Widget content,
  required List<Widget> actions,
  bool barrierDismissible = true,
  Color? titleColor,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (context) => AlertDialog(
      backgroundColor: PoleanaColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      title: Text(
        title,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: titleColor ?? PoleanaColors.cream,
          fontSize: 26,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: content,
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < actions.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              actions[i],
            ],
          ],
        ),
      ],
    ),
  );
}

/// Etiqueta de botón para una jugada legal real del motor.
/// Reutilizada por la partida local y la partida en línea.
String moveButtonLabel(Move move, PoleanaGame game) {
  var label = move.label;
  if (move.kind == MoveKind.move) {
    final sum = (game.die1 ?? 0) + (game.die2 ?? 0);
    label = 'Mover ${move.steps}'
        '${move.steps == sum ? ' (suma)' : ''}';
  }
  if (move.kind == MoveKind.bonus) {
    label = 'Bonus +10 (${move.steps})';
  }
  if (move.isCapture) label += ' ¡come!';
  return label;
}

/// Sliders de Música / Sonido para Pausa y Opciones.
///
/// PREFERENCIA VISUAL POR AHORA: no hay motor de audio en la app,
/// estos sliders solo guardan un valor local en el estado del
/// diálogo y no suenan nada. Cuando exista audio real, este widget
/// debe conectarse a él.
class SoundPrefsSliders extends StatefulWidget {
  const SoundPrefsSliders({super.key});

  @override
  State<SoundPrefsSliders> createState() => _SoundPrefsSlidersState();
}

class _SoundPrefsSlidersState extends State<SoundPrefsSliders> {
  double _music = 0.7;
  double _sound = 0.8;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Música',
          style: TextStyle(
            color: PoleanaColors.cream,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Slider(
          value: _music,
          onChanged: (v) => setState(() => _music = v),
          activeColor: PoleanaColors.blue,
        ),
        const Text(
          'Sonido',
          style: TextStyle(
            color: PoleanaColors.cream,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Slider(
          value: _sound,
          onChanged: (v) => setState(() => _sound = v),
          activeColor: PoleanaColors.green,
        ),
        const Text(
          'Preferencia visual por ahora: aún no hay audio en la app.',
          style: TextStyle(color: PoleanaColors.muted, fontSize: 13),
        ),
      ],
    );
  }
}

/// Hoja de Opciones (música/sonido como preferencia visual, sin
/// motor de audio). Reutilizada por el menú y por la pausa.
Future<void> showPoleanaOptionsSheet(BuildContext context) {
  return showPoleanaBottomSheet<void>(
    context: context,
    title: 'Opciones',
    child: const SoundPrefsSliders(),
  );
}

/// Hoja inferior con las jugadas legales reales de una ficha.
/// Devuelve la jugada elegida, o null si se cancela.
Future<Move?> showMovePickerSheet({
  required BuildContext context,
  required PoleanaGame game,
  required String pieceLetterLabel,
  required List<Move> moves,
  String title = 'Selecciona un prisionero',
}) {
  return showPoleanaBottomSheet<Move>(
    context: context,
    title: title,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Ficha $pieceLetterLabel · elige el movimiento:',
          style: const TextStyle(
            color: PoleanaColors.muted,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 12),
        for (final move in moves) ...[
          PoleanaButton(
            label: moveButtonLabel(move, game),
            variant: move.kind == MoveKind.police
                ? PoleanaButtonVariant.navy
                : move.kind == MoveKind.bonus
                    ? PoleanaButtonVariant.warning
                    : move.isCapture
                        ? PoleanaButtonVariant.danger
                        : PoleanaButtonVariant.primary,
            height: 60,
            fontSize: 18,
            onPressed: () => Navigator.pop(context, move),
          ),
          const SizedBox(height: 10),
        ],
      ],
    ),
  );
}
