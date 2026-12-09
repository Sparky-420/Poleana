// Colores de la página (azul/amarillo/rojo/verde) para la app.
//
// Las piezas de ajedrez quedaron fuera del rebuild v3.3: la identidad
// de cada jugador es su color, como en juegopoleana.com. El ajedrez
// como skin es una decisión posterior de Daniel.
import 'package:flutter/material.dart';

import '../game/poleana_engine.dart';

/// Color principal del jugador.
Color playerColorValue(PlayerColor color) {
  switch (color) {
    case PlayerColor.blue:
      return const Color(0xFF1D4ED8);
    case PlayerColor.yellow:
      return const Color(0xFFF59E0B);
    case PlayerColor.red:
      return const Color(0xFFDC2626);
    case PlayerColor.green:
      return const Color(0xFF16A34A);
  }
}

/// Color de texto sobre el color del jugador.
Color onPlayerColor(PlayerColor color) {
  switch (color) {
    case PlayerColor.yellow:
      return const Color(0xFF451A03);
    default:
      return Colors.white;
  }
}

/// Tinte claro del color, para casillas de su recta y su cárcel.
Color playerColorLight(PlayerColor color) {
  return playerColorValue(color).withValues(alpha: 0.22);
}

/// Letra de la ficha (A, B, C, D).
String pieceLetter(int pieceId) {
  return String.fromCharCode('A'.codeUnitAt(0) + pieceId);
}

/// Estado corto de una ficha para las tarjetas (A–D).
String pieceStateText(PoleanaGame game, Player player, Piece piece) {
  if (piece.inJail) return 'Cárcel';
  if (piece.isFree) return 'Meta';
  if (piece.inDetour) {
    final base = game.detourBaseColor(player, piece.progress);
    return 'I${game.detourStep(piece.progress)} (${base.label})';
  }
  if (piece.inStraight) return 'R${piece.progress - 54}';
  // Perímetro: número de casilla como en la página (1..60).
  return '${game.cellIdFor(player, piece.progress) + 1}';
}

/// Ficha redonda con la letra A–D, en el color del jugador.
class PlayerToken extends StatelessWidget {
  const PlayerToken({
    super.key,
    required this.color,
    required this.pieceId,
    this.size = 22,
    this.isLegal = false,
    this.isSelected = false,
  });

  final PlayerColor color;
  final int pieceId;
  final double size;
  final bool isLegal;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final base = playerColorValue(color);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [base.withValues(alpha: 0.85), base],
        ),
        border: Border.all(
          color: isSelected
              ? Colors.amber
              : isLegal
                  ? Colors.white
                  : Colors.black54,
          width: isSelected || isLegal ? 2.5 : 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black38,
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        pieceLetter(pieceId),
        style: TextStyle(
          color: onPlayerColor(color),
          fontWeight: FontWeight.bold,
          fontSize: size * 0.55,
        ),
      ),
    );
  }
}

/// Alias usado por las pantallas de la app.
Color colorFor(PlayerColor color) => playerColorValue(color);
