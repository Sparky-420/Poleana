// IA sencilla pero sensata para la CPU (Reglamento v3.3).
//
// Prioridad: comer (+10) > salir de la cárcel > mover la ficha
// más adelantada. Prefiere tu propia casilla 0 (la única segura) y
// formar tope, y evita dejar fichas solas al alcance si hay
// alternativa clara. El motor ya filtra las jugadas obligatorias
// (salida y captura), así que la CPU solo elige entre las legales.
import 'poleana_engine.dart';

Move? chooseCpuMove(PoleanaGame game) {
  final moves = game.legalMoves();
  if (moves.isEmpty) return null;

  final player = game.currentPlayer;
  final playerIndex = game.currentPlayerIndex;
  Move? best;
  var bestScore = -1e9;

  for (final move in moves) {
    var score = 0.0;
    final targetProgress = move.targetProgress;

    if (move.isCapture) score += 100;
    if (move.kind == MoveKind.exitStart ||
        move.kind == MoveKind.exitThree) {
      score += 60;
    }
    if (move.kind == MoveKind.bonus) score += 40;
    if (move.kind == MoveKind.police) score += 90;
    if (targetProgress == finishProgress) score += 90;
    if (targetProgress >= 55 && targetProgress < finishProgress) {
      // En tu recta final estás a salvo.
      score += 30 + (targetProgress - 54) * 2;
    }
    if (targetProgress >= 100) {
      // En el desvío por inmunidad estás a salvo.
      score += 30;
    }

    if (move.pieceIds.isNotEmpty) {
      final piece = player.pieces[move.pieceIds.first];
      final from = piece.progress;
      score += (targetProgress - from).clamp(0, 20).toDouble();

      // Tu propia casilla 0 es la única segura del perímetro.
      if (targetProgress == 0) score += 30;

      // Formar tope con otra ficha propia.
      if (targetProgress >= 0 && targetProgress < 55) {
        final cell = game.cellIdFor(player, targetProgress);
        final ownHere = game
            .piecesAtCell(cell)
            .where((e) => e.playerIndex == playerIndex)
            .length;
        if (ownHere == 1) score += 25;
      }
    }

    // Evita dejar una ficha sola al alcance de una rival cercana.
    if (move.pieceIds.isNotEmpty &&
        targetProgress >= 0 &&
        targetProgress < 55 &&
        targetProgress != 0) {
      final cell = game.cellIdFor(player, targetProgress);
      final ownHere = game
          .piecesAtCell(cell)
          .where((e) => e.playerIndex == playerIndex)
          .length;
      if (ownHere == 0) {
        for (var i = 0; i < game.players.length; i++) {
          if (i == playerIndex) continue;
          final rival = game.players[i];
          for (final rp in rival.pieces) {
            if (!rp.onCircuit) continue;
            final behind =
                (cell - game.cellIdFor(rival, rp.progress)) % circuitSize;
            if (behind > 0 && behind <= 6) score -= 15;
          }
        }
      }
    }

    if (score > bestScore) {
      bestScore = score;
      best = move;
    }
  }
  return best;
}
