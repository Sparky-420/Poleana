// Tablero de Poleana — geometría del Reglamento v3.3.
//
// Cuadrícula de 16x16. El perímetro (60 casillas) es el anillo exterior,
// recorrido en sentido horario desde la esquina superior izquierda.
// Cada lado tiene 15 casillas numeradas 9...14, 0...8 (como la página):
// la casilla 9 de cada color es la esquina, su 0 está a 6 casillas de
// ahí y su 3 (policía) a 3 más.
//
// Interior (x=1..14, y=1..14):
// - Rectas finales: diagonales desde cada esquina hacia el centro.
//   Azul (1,1)..(6,6) meta (7,7); Amarillo (14,1)..(9,6) meta (8,7);
//   Rojo (14,14)..(9,9) meta (8,8); Verde (1,14)..(6,9) meta (7,8).
// - Desvíos por inmunidad (7 casillas cada uno), junto al lado de la
//   base a la que pertenecen: Azul y=1 x=5..11; Amarillo x=14 y=4..10;
//   Rojo y=14 x=10..4; Verde x=1 y=5..11. El paso 1 está junto a la
//   casilla 14 de entrada y el paso 7 junto a la casilla 4 de salida.
// - Cárceles (caja 2x2): Azul (6,2), Amarillo (12,6), Rojo (8,12),
//   Verde (2,8).
// - Las metas forman el centro 2x2; no hay bandeja de dados central.
import 'package:flutter/material.dart';

import '../game/poleana_engine.dart';
import 'chess_theme.dart';
import 'player_colors.dart';

/// Números de casilla por lado, como en la página: 9...14, 0...8.
const List<int> _sideNumbers = [9, 10, 11, 12, 13, 14, 0, 1, 2, 3, 4, 5, 6, 7, 8];

/// Número de casilla (0..14) de una celda del perímetro, como en la página.
int sideNumberFor(int cell) => _sideNumbers[cell % 15];

/// Posición (columna, fila) de una celda del perímetro 0..59
/// en una cuadrícula de 16x16. Sentido horario desde (0,0).
({int col, int row}) circuitCell(int cell) {
  if (cell <= 15) return (col: cell, row: 0);
  if (cell <= 30) return (col: 15, row: cell - 15);
  if (cell <= 45) return (col: 45 - cell, row: 15);
  return (col: 0, row: 60 - cell);
}

/// Posición de una casilla de recta final (progreso 55..60).
({int col, int row}) straightCell(PlayerColor color, int progress) {
  final i = progress - 55; // 0..5
  switch (color) {
    case PlayerColor.blue:
      return (col: 1 + i, row: 1 + i);
    case PlayerColor.yellow:
      return (col: 14 - i, row: 1 + i);
    case PlayerColor.red:
      return (col: 14 - i, row: 14 - i);
    case PlayerColor.green:
      return (col: 1 + i, row: 14 - i);
  }
}

/// Posición de la meta de un color (progreso 61).
({int col, int row}) goalCell(PlayerColor color) {
  switch (color) {
    case PlayerColor.blue:
      return (col: 7, row: 7);
    case PlayerColor.yellow:
      return (col: 8, row: 7);
    case PlayerColor.red:
      return (col: 8, row: 8);
    case PlayerColor.green:
      return (col: 7, row: 8);
  }
}

/// Posición de un paso del desvío por inmunidad (paso 1..7) de la base
/// de [baseColor].
({int col, int row}) immunityCell(PlayerColor baseColor, int step) {
  final i = step - 1; // 0..6
  switch (baseColor) {
    case PlayerColor.blue:
      return (col: 5 + i, row: 1);
    case PlayerColor.yellow:
      return (col: 14, row: 4 + i);
    case PlayerColor.red:
      return (col: 10 - i, row: 14);
    case PlayerColor.green:
      return (col: 1, row: 5 + i);
  }
}

/// Esquina superior izquierda de la cárcel (caja de 2x2).
({int col, int row}) jailBox(PlayerColor color) {
  switch (color) {
    case PlayerColor.blue:
      return (col: 6, row: 2);
    case PlayerColor.yellow:
      return (col: 12, row: 6);
    case PlayerColor.red:
      return (col: 8, row: 12);
    case PlayerColor.green:
      return (col: 2, row: 8);
  }
}

class BoardWidget extends StatelessWidget {
  const BoardWidget({
    super.key,
    required this.game,
    required this.legalPieceKeys,
    required this.selectedKey,
    required this.onPieceTap,
  });

  final PoleanaGame game;

  /// Claves "jugador-ficha" que tienen jugada legal.
  final Set<String> legalPieceKeys;

  /// Clave de la ficha seleccionada, o null.
  final String? selectedKey;

  final void Function(int playerIndex, int pieceId) onPieceTap;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.maxWidth;
          // El marco tiene 4 px de padding por lado: la cuadrícula
          // 16x16 vive en el interior.
          final cell = (size - 8) / 16;
          return Container(
            decoration: BoxDecoration(
              // Marco de madera oscura con gradiente y sombra de
              // contacto (solo presentación: la geometría no cambia).
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF4A2E18), Color(0xFF2A1A0C)],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF6D4C2F), width: 4),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black54,
                  blurRadius: 16,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            padding: const EdgeInsets.all(4),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                children: [
                  ..._circuitCells(cell),
                  ..._straightCells(cell),
                  ..._immunityCells(cell),
                  ..._goalCells(cell),
                  ..._jailBoxes(cell),
                  ..._pieces(cell),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _circuitCells(double cell) {
    final widgets = <Widget>[];
    for (var i = 0; i < circuitSize; i++) {
      final pos = circuitCell(i);
      Color bg = WoodPalette.cell;
      Color labelColor = WoodPalette.ink;
      String label = '${sideNumberFor(i)}';
      double fontScale = 0.34;
      for (final p in game.players) {
        if (p.color.startCell == i) {
          // Tu casilla 0: la única segura del perímetro.
          bg = playerColorValue(p.color);
          labelColor = onPlayerColor(p.color);
          label = '0';
          fontScale = 0.42;
        } else if (p.color.policeCell == i) {
          // Tu casilla 3: policías.
          bg = playerColorValue(p.color).withValues(alpha: 0.35);
          label = '3';
          fontScale = 0.42;
        } else if ((p.color.startCell + 54) % circuitSize == i) {
          // Tu casilla 9: entrada a tu recta final (la esquina).
          bg = playerColorLight(p.color);
          label = '9';
          fontScale = 0.42;
        }
      }
      widgets.add(Positioned(
        left: pos.col * cell,
        top: pos.row * cell,
        width: cell,
        height: cell,
        child: Container(
          decoration: BoxDecoration(
            color: bg,
            border: Border.all(color: WoodPalette.brown, width: 0.7),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: cell * fontScale,
              fontWeight: FontWeight.bold,
              color: labelColor,
            ),
          ),
        ),
      ));
    }
    return widgets;
  }

  List<Widget> _straightCells(double cell) {
    final widgets = <Widget>[];
    for (final p in game.players) {
      for (var progress = 55; progress <= 60; progress++) {
        final pos = straightCell(p.color, progress);
        widgets.add(Positioned(
          left: pos.col * cell,
          top: pos.row * cell,
          width: cell,
          height: cell,
          child: Container(
            decoration: BoxDecoration(
              color: playerColorLight(p.color),
              border: Border.all(color: WoodPalette.brown, width: 0.7),
            ),
            alignment: Alignment.center,
            child: Text(
              '${progress - 54}',
              style: TextStyle(
                fontSize: cell * 0.34,
                fontWeight: FontWeight.bold,
                color: WoodPalette.ink,
              ),
            ),
          ),
        ));
      }
    }
    return widgets;
  }

  List<Widget> _immunityCells(double cell) {
    final widgets = <Widget>[];
    for (final color in PlayerColor.values) {
      for (var step = 1; step <= 7; step++) {
        final pos = immunityCell(color, step);
        widgets.add(Positioned(
          left: pos.col * cell,
          top: pos.row * cell,
          width: cell,
          height: cell,
          child: Container(
            decoration: BoxDecoration(
              color: playerColorLight(color),
              border: Border.all(color: WoodPalette.brown, width: 0.7),
            ),
            alignment: Alignment.center,
            child: Text(
              '$step',
              style: TextStyle(
                fontSize: cell * 0.34,
                color: WoodPalette.ink,
              ),
            ),
          ),
        ));
      }
    }
    return widgets;
  }

  List<Widget> _goalCells(double cell) {
    return PlayerColor.values.map((color) {
      final pos = goalCell(color);
      return Positioned(
        left: pos.col * cell,
        top: pos.row * cell,
        width: cell,
        height: cell,
        child: Container(
          decoration: BoxDecoration(
            color: playerColorValue(color),
            border: Border.all(color: WoodPalette.brown, width: 0.7),
          ),
          alignment: Alignment.center,
          child: Text(
            '★',
            style: TextStyle(
              fontSize: cell * 0.5,
              color: onPlayerColor(color),
            ),
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _jailBoxes(double cell) {
    return game.players.map((p) {
      final box = jailBox(p.color);
      final color = playerColorValue(p.color);
      return Positioned(
        left: box.col * cell,
        top: box.row * cell,
        width: cell * 2,
        height: cell * 2,
        child: Container(
          decoration: BoxDecoration(
            color: playerColorLight(p.color),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: color, width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Text(
                  'CÁRCEL ${p.color.label.toUpperCase()}',
                  style: TextStyle(
                    fontSize: cell * 0.24,
                    fontWeight: FontWeight.bold,
                    color: WoodPalette.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _pieces(double cell) {
    // Agrupar fichas por ubicación para desplazarlas si comparten casilla.
    final groups = <String, List<({int playerIndex, Piece piece})>>{};
    for (var pi = 0; pi < game.players.length; pi++) {
      for (final piece in game.players[pi].pieces) {
        final key = piece.inJail
            ? 'j$pi'
            : 'c${game.cellIdFor(game.players[pi], piece.progress)}';
        groups.putIfAbsent(key, () => []).add((playerIndex: pi, piece: piece));
      }
    }

    final widgets = <Widget>[];
    for (final entry in groups.entries) {
      final group = entry.value;
      for (var sub = 0; sub < group.length; sub++) {
        final playerIndex = group[sub].playerIndex;
        final piece = group[sub].piece;
        final player = game.players[playerIndex];

        double pieceSize = cell * 0.82;
        double dx = 0.09;
        double dy = 0.09;
        late double x, y;

        if (piece.inJail) {
          // 2x2 dentro de la caja, bajo la etiqueta.
          pieceSize = cell * 0.62;
          final box = jailBox(player.color);
          x = box.col * cell +
              (piece.id % 2) * cell +
              cell * 0.19;
          y = box.row * cell +
              cell * 0.38 +
              (piece.id ~/ 2) * cell * 0.8;
        } else if (piece.isFree) {
          // Fichas libres: 2x2 dentro de la meta.
          pieceSize = cell * 0.44;
          final freeIndex = player.pieces
              .where((p) => p.isFree)
              .toList()
              .indexOf(piece);
          final pos = goalCell(player.color);
          x = pos.col * cell +
              (freeIndex % 2) * cell * 0.5 +
              cell * 0.03;
          y = pos.row * cell +
              (freeIndex ~/ 2) * cell * 0.5 +
              cell * 0.03;
        } else {
          late ({int col, int row}) pos;
          if (piece.onCircuit) {
            pos = circuitCell(
                game.cellIdFor(player, piece.progress));
          } else if (piece.inStraight) {
            pos = straightCell(player.color, piece.progress);
          } else {
            pos = immunityCell(
              game.detourBaseColor(player, piece.progress),
              game.detourStep(piece.progress),
            );
          }
          if (group.length > 1) {
            // Tope: dos fichas lado a lado, más chicas.
            pieceSize = cell * 0.48;
            dx = 0.02 + (sub % 2) * 0.5;
            dy = 0.26;
          }
          x = pos.col * cell + dx * cell;
          y = pos.row * cell + dy * cell;
        }

        final key = '$playerIndex-${piece.id}';
        final isLegal = legalPieceKeys.contains(key);
        final isSelected = selectedKey == key;
        widgets.add(Positioned(
          left: x,
          top: y,
          width: pieceSize,
          height: pieceSize,
          child: GestureDetector(
            onTap: () => onPieceTap(playerIndex, piece.id),
            child: PlayerToken(
              color: player.color,
              pieceId: piece.id,
              size: pieceSize,
              isLegal: isLegal,
              isSelected: isSelected,
            ),
          ),
        ));
      }
    }
    return widgets;
  }
}
