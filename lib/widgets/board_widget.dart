import 'package:flutter/material.dart';
import '../game/poleana_engine.dart';
import 'chess_theme.dart';

/// Posición (columna, fila) de una casilla del circuito 0..55
/// en una cuadrícula de 15x15. El perímetro tiene 56 casillas.
({int col, int row}) circuitCell(int index) {
  if (index <= 14) return (col: index, row: 0);
  if (index <= 28) return (col: 14, row: index - 14);
  if (index <= 42) return (col: 42 - index, row: 14);
  return (col: 0, row: 56 - index);
}

/// Posición de una casilla de escalera (progreso 51..57).
({int col, int row}) ladderCell(PlayerColor color, int progress) {
  final i = progress - 51; // 0..6
  switch (color) {
    case PlayerColor.red:
      return (col: 1 + i, row: 6);
    case PlayerColor.blue:
      return (col: 8, row: 1 + i);
    case PlayerColor.green:
      return (col: 13 - i, row: 8);
    case PlayerColor.yellow:
      return (col: 6, row: 13 - i);
  }
}

/// Esquina superior izquierda de la cárcel (caja de 3x3).
({int col, int row}) jailBox(PlayerColor color) {
  switch (color) {
    case PlayerColor.red:
      return (col: 1, row: 1);
    case PlayerColor.blue:
      return (col: 11, row: 1);
    case PlayerColor.green:
      return (col: 11, row: 11);
    case PlayerColor.yellow:
      return (col: 1, row: 11);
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
          final cell = size / 15;
          return Container(
            decoration: BoxDecoration(
              color: WoodPalette.board,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: WoodPalette.frame, width: 3),
            ),
            child: Stack(
              children: [
                ..._circuitCells(cell),
                ..._ladderCells(cell),
                ..._jailBoxes(cell),
                _centerBox(cell),
                ..._pieces(cell),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _circuitCells(double cell) {
    final widgets = <Widget>[];
    for (var i = 0; i < 56; i++) {
      final pos = circuitCell(i);
      // Madera clara; las especiales (salida 0 y casilla 3 de cada
      // jugador) van en madera oscura con el número en negro.
      // La identidad del jugador es su pieza, no un color.
      Color bg = WoodPalette.cell;
      String label = '';
      PlayerColor? owner;
      for (final p in game.players) {
        if (p.color.startOffset == i) owner = p.color;
      }
      if (owner != null) {
        bg = WoodPalette.special;
        label = '0';
      } else if ({3, 17, 31, 45}.contains(i)) {
        // Casilla 3 de cada jugador.
        bg = WoodPalette.special;
        label = '3';
      } else if ({7, 21, 35, 49}.contains(i)) {
        bg = WoodPalette.cell;
        label = '★';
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
              fontSize: cell * 0.42,
              fontWeight: FontWeight.bold,
              color: WoodPalette.ink,
            ),
          ),
        ),
      ));
    }
    return widgets;
  }

  List<Widget> _ladderCells(double cell) {
    final widgets = <Widget>[];
    for (final p in game.players) {
      for (var progress = 51; progress <= 57; progress++) {
        final pos = ladderCell(p.color, progress);
        widgets.add(Positioned(
          left: pos.col * cell,
          top: pos.row * cell,
          width: cell,
          height: cell,
          child: Container(
            decoration: BoxDecoration(
              color: WoodPalette.ladder,
              border: Border.all(color: WoodPalette.brown, width: 0.7),
            ),
            alignment: Alignment.center,
            child: Text(
              '${progress - 50}',
              style: TextStyle(
                fontSize: cell * 0.32,
                color: WoodPalette.ink,
              ),
            ),
          ),
        ));
      }
    }
    return widgets;
  }

  List<Widget> _jailBoxes(double cell) {
    return game.players.map((p) {
      final box = jailBox(p.color);
      final info = pieceInfoFor(p.color);
      return Positioned(
        left: box.col * cell,
        top: box.row * cell,
        width: cell * 3,
        height: cell * 3,
        child: Container(
          decoration: BoxDecoration(
            color: WoodPalette.cell.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: WoodPalette.frame, width: 1.5),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'CÁRCEL',
                      style: TextStyle(
                        fontSize: cell * 0.3,
                        fontWeight: FontWeight.bold,
                        color: WoodPalette.ink,
                      ),
                    ),
                    Text(
                      info.name.toUpperCase(),
                      style: TextStyle(
                        fontSize: cell * 0.3,
                        fontWeight: FontWeight.bold,
                        color: WoodPalette.frame,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  // Dibujo grande de la pieza, de fondo, como en el
                  // tablero real de madera. Las fichas se dibujan
                  // encima de él.
                  child: Text(
                    info.glyphWhite,
                    style: TextStyle(
                      fontSize: cell * 1.6,
                      height: 1,
                      color: WoodPalette.brown.withValues(alpha: 0.35),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }).toList();
  }

  Widget _centerBox(double cell) {
    // Hueco con marco, tipo bandeja de dados, como en el tablero
    // real de madera. Sin cuadrado verde ni texto.
    return Positioned(
      left: cell * 6,
      top: cell * 6,
      width: cell * 3,
      height: cell * 3,
      child: Container(
        decoration: BoxDecoration(
          color: WoodPalette.frame,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: WoodPalette.brown, width: 2),
        ),
        padding: const EdgeInsets.all(4),
        child: Container(
          decoration: BoxDecoration(
            color: WoodPalette.recess,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: WoodPalette.special, width: 1.5),
          ),
        ),
      ),
    );
  }

  List<Widget> _pieces(double cell) {
    // Agrupar fichas por ubicación para desplazarlas si comparten casilla.
    final groups = <String, List<Piece>>{};
    String keyFor(Piece piece) {
      final player = game.players[piece.playerIndex];
      if (piece.inJail) return 'j${piece.playerIndex}';
      if (piece.isFree) return 'f${piece.playerIndex}';
      if (piece.onCircuit) {
        return 'c${game.circuitIndexFor(player, piece.progress)}';
      }
      return 'l${piece.playerIndex}_${piece.progress}';
    }

    for (final p in game.players) {
      for (final piece in p.pieces) {
        groups.putIfAbsent(keyFor(piece), () => []).add(piece);
      }
    }

    final widgets = <Widget>[];
    for (final entry in groups.entries) {
      for (var sub = 0; sub < entry.value.length; sub++) {
        final piece = entry.value[sub];
        final player = game.players[piece.playerIndex];
        final pieceSize = cell * 0.82;
        late double x, y;

        if (piece.inJail) {
          final box = jailBox(player.color);
          x = box.col * cell +
              cell * 0.35 +
              (piece.id % 2) * cell * 1.15;
          y = box.row * cell +
              cell * 0.75 +
              (piece.id ~/ 2) * cell * 1.05;
        } else if (piece.isFree) {
          // Fichas libres: alrededor del centro, por jugador.
          final freeIndex = player.pieces
              .where((p) => p.isFree)
              .toList()
              .indexOf(piece);
          final base = {
            PlayerColor.red: (6.2, 6.2),
            PlayerColor.blue: (8.0, 6.2),
            PlayerColor.green: (8.0, 8.0),
            PlayerColor.yellow: (6.2, 8.0),
          }[player.color]!;
          x = base.$1 * cell + (freeIndex % 2) * cell * 0.4;
          y = base.$2 * cell + (freeIndex ~/ 2) * cell * 0.4;
        } else if (piece.onCircuit) {
          final pos = circuitCell(
              game.circuitIndexFor(player, piece.progress));
          x = pos.col * cell +
              cell * 0.09 +
              (sub % 2) * cell * 0.45;
          y = pos.row * cell +
              cell * 0.09 +
              (sub ~/ 2) * cell * 0.45;
        } else {
          final pos = ladderCell(player.color, piece.progress);
          x = pos.col * cell +
              cell * 0.09 +
              (sub % 2) * cell * 0.45;
          y = pos.row * cell +
              cell * 0.09 +
              (sub ~/ 2) * cell * 0.45;
        }

        final key = '${piece.playerIndex}-${piece.id}';
        final isLegal = legalPieceKeys.contains(key);
        final isSelected = selectedKey == key;
        widgets.add(Positioned(
          left: x,
          top: y,
          width: pieceSize,
          height: pieceSize,
          child: GestureDetector(
            onTap: () => onPieceTap(piece.playerIndex, piece.id),
            child: ChessPieceToken(
              slot: player.color,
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
