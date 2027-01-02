// Tema de presentación: madera clara (el tablero) y colores de la página.
//
// Solo presentación. En el rebuild v3.3 la identidad de cada jugador
// es su COLOR (azul/amarillo/rojo/verde, como en juegopoleana.com),
// no una pieza de ajedrez. Las piezas de ajedrez quedan aparcadas
// como posible skin futura: pieceInfoFor y ChessPieceToken siguen
// aquí para eso, sin usarse en el tablero actual.
// El motor (lib/game/) usa PlayerColor como el color del jugador.
import 'package:flutter/material.dart';

import '../game/poleana_engine.dart';

/// Paleta de madera clara, como el tablero real de madera de Daniel
/// y el prototipo web: fondo #ecd9a8, casillas #f8efdb y
/// especiales en #d9bd7f, con líneas y números en negro.
abstract class WoodPalette {
  static const Color board = Color(0xFFECD9A8);
  static const Color cell = Color(0xFFF8EFDB);
  static const Color special = Color(0xFFD9BD7F);
  static const Color ladder = Color(0xFFEAD9A6);
  static const Color ink = Color(0xFF2B2118);
  static const Color brown = Color(0xFF8D6E3F);
  static const Color frame = Color(0xFF6D4C2F);
  static const Color recess = Color(0xFF241A10);
  static const Color gold = Color(0xFFB8860B);
}

class ChessPieceInfo {
  const ChessPieceInfo({
    required this.name,
    required this.glyphWhite,
    required this.glyphBlack,
  });

  /// Nombre del jugador, p. ej. "Peones".
  final String name;

  /// Glifo blanco de la pieza (♙, ♖, ♗, ♘).
  final String glyphWhite;

  /// Glifo negro de la pieza (♟, ♜, ♝, ♞).
  final String glyphBlack;
}

/// Pieza de ajedrez que identifica a cada hueco de jugador.
/// El orden es el mismo que en la web: Peones, Torres, Alfiles,
/// Caballos, recorriendo el tablero en sentido horario.
ChessPieceInfo pieceInfoFor(PlayerColor slot) {
  switch (slot) {
    case PlayerColor.red:
      return const ChessPieceInfo(
          name: 'Peones', glyphWhite: '♙', glyphBlack: '♟');
    case PlayerColor.blue:
      return const ChessPieceInfo(
          name: 'Torres', glyphWhite: '♖', glyphBlack: '♜');
    case PlayerColor.green:
      return const ChessPieceInfo(
          name: 'Alfiles', glyphWhite: '♗', glyphBlack: '♝');
    case PlayerColor.yellow:
      return const ChessPieceInfo(
          name: 'Caballos', glyphWhite: '♘', glyphBlack: '♞');
  }
}

String pieceNameFor(PlayerColor slot) => pieceInfoFor(slot).name;

/// Glifo de una ficha: las fichas 0 y 1 son blancas, la 2 y la 3
/// son negras (2 blancas y 2 negras por jugador).
String glyphFor(PlayerColor slot, int pieceId) {
  final info = pieceInfoFor(slot);
  return pieceId < 2 ? info.glyphWhite : info.glyphBlack;
}

bool isWhitePiece(int pieceId) => pieceId < 2;

/// Ficha de ajedrez con relieve: base redondeada con degradado,
/// sombra de contacto y borde. Las blancas son de marfil con el
/// glifo en negro; las negras, de madera oscura con el glifo en
/// marfil. Sin color de jugador: la pieza la identifica el glifo.
class ChessPieceToken extends StatelessWidget {
  const ChessPieceToken({
    super.key,
    required this.slot,
    required this.pieceId,
    required this.size,
    this.isLegal = false,
    this.isSelected = false,
  });

  final PlayerColor slot;
  final int pieceId;
  final double size;
  final bool isLegal;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final white = isWhitePiece(pieceId);
    final borderColor = isSelected
        ? WoodPalette.gold
        : isLegal
            ? WoodPalette.gold
            : (white ? WoodPalette.brown : WoodPalette.cell);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: white
              ? const [Color(0xFFFFFFFF), Color(0xFFE8DCC0)]
              : const [Color(0xFF4A3524), Color(0xFF241A10)],
        ),
        border: Border.all(
          color: borderColor,
          width: isSelected || isLegal ? 3 : 2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 3,
            offset: Offset(0, 2),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        glyphFor(slot, pieceId),
        style: TextStyle(
          fontSize: size * 0.62,
          height: 1,
          color: white ? WoodPalette.ink : WoodPalette.cell,
          shadows: [
            Shadow(
              color: white ? Colors.black26 : Colors.white24,
              offset: const Offset(0, 1),
              blurRadius: 1,
            ),
          ],
        ),
      ),
    );
  }
}
