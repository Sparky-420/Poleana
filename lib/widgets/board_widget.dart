import 'package:flutter/material.dart';
import '../game/poleana_engine.dart';

Color colorFor(PlayerColor c) {
  switch (c) {
    case PlayerColor.red:
      return const Color(0xFFD32F2F);
    case PlayerColor.blue:
      return const Color(0xFF1976D2);
    case PlayerColor.green:
      return const Color(0xFF388E3C);
    case PlayerColor.yellow:
      return const Color(0xFFF9A825);
  }
}

Color lightColorFor(PlayerColor c) =>
    Color.lerp(colorFor(c), Colors.white, 0.65)!;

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
              color: const Color(0xFFFFF8E1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.brown.shade300, width: 2),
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
      Color bg = Colors.white;
      String label = '';
      PlayerColor? owner;
      for (final p in game.players) {
        if (p.color.startOffset == i) owner = p.color;
      }
      if (owner != null) {
        bg = colorFor(owner);
        label = '0';
      } else if ({3, 17, 31, 45}.contains(i)) {
        // Casilla 3 de cada jugador.
        final ownerColor = PlayerColor.values[
            [3, 17, 31, 45].toList().indexOf(i)];
        bg = lightColorFor(ownerColor);
        label = '3';
      } else if ({7, 21, 35, 49}.contains(i)) {
        bg = const Color(0xFFFFECB3);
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
            border: Border.all(color: Colors.brown.shade200, width: 0.7),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: cell * 0.42,
              fontWeight: FontWeight.bold,
              color: owner != null ? Colors.white : Colors.brown.shade700,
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
              color: lightColorFor(p.color),
              border: Border.all(color: Colors.brown.shade200, width: 0.7),
            ),
            alignment: Alignment.center,
            child: Text(
              '${progress - 50}',
              style: TextStyle(
                fontSize: cell * 0.32,
                color: Colors.brown.shade600,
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
      return Positioned(
        left: box.col * cell,
        top: box.row * cell,
        width: cell * 3,
        height: cell * 3,
        child: Container(
          decoration: BoxDecoration(
            color: colorFor(p.color).withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colorFor(p.color), width: 1.5),
          ),
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              'CÁRCEL',
              style: TextStyle(
                fontSize: cell * 0.3,
                fontWeight: FontWeight.bold,
                color: colorFor(p.color),
              ),
            ),
          ),
        ),
      );
    }).toList();
  }

  Widget _centerBox(double cell) {
    return Positioned(
      left: cell * 6,
      top: cell * 6,
      width: cell * 3,
      height: cell * 3,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF2E7D32),
          borderRadius: BorderRadius.circular(8),
        ),
        alignment: Alignment.center,
        child: const Text(
          'POLEANA',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 11,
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
            child: Container(
              decoration: BoxDecoration(
                color: colorFor(player.color),
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? Colors.black
                      : isLegal
                          ? Colors.amber.shade700
                          : Colors.white,
                  width: isSelected ? 3 : (isLegal ? 3 : 2),
                ),
                boxShadow: const [
                  BoxShadow(
                      color: Colors.black38,
                      blurRadius: 3,
                      offset: Offset(0, 1)),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                '${piece.id + 1}',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: cell * 0.36,
                ),
              ),
            ),
          ),
        ));
      }
    }
    return widgets;
  }
}
