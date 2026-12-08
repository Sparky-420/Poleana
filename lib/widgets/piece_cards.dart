// Tarjetas de fichas A–D con su estado (Reglamento v3.3).
//
// Muestra para cada jugador sus 4 fichas con su posición actual:
// número de casilla en el perímetro (1..60), R1..R6 en su recta final,
// I1..I7 en un desvío por inmunidad, Cárcel o Meta.
import 'package:flutter/material.dart';

import '../game/poleana_engine.dart';
import 'poleana_theme.dart';
import 'player_colors.dart';

class PieceCards extends StatelessWidget {
  const PieceCards({super.key, required this.game});

  final PoleanaGame game;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < game.players.length; i++)
          _PlayerPieceRow(
            game: game,
            player: game.players[i],
            isCurrent: i == game.currentPlayerIndex,
          ),
      ],
    );
  }
}

class _PlayerPieceRow extends StatelessWidget {
  const _PlayerPieceRow({
    required this.game,
    required this.player,
    required this.isCurrent,
  });

  final PoleanaGame game;
  final Player player;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final color = playerColorValue(player.color);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isCurrent
            ? color.withValues(alpha: 0.22)
            : PoleanaColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCurrent ? color : PoleanaColors.border,
          width: isCurrent ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.black45),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 78,
            child: Text(
              player.name,
              style: const TextStyle(
                color: PoleanaColors.cream,
                fontWeight: FontWeight.bold,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (player.errors > 0) ...[
            const SizedBox(width: 4),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: player.disqualified ? Colors.red : Colors.amber,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                player.disqualified
                    ? 'Descalif.'
                    : 'Errores: ${player.errors}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
          const Spacer(),
          for (final piece in player.pieces)
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Chip(
                labelPadding: EdgeInsets.zero,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                backgroundColor: piece.isFree
                    ? color.withValues(alpha: 0.35)
                    : PoleanaColors.panelAlt,
                label: Text(
                  '${pieceLetter(piece.id)} · ${pieceStateText(game, player, piece)}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: PoleanaColors.cream,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
