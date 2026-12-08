// IA sencilla pero sensata para la CPU.
//
// Prioridad: comer (+10) > salir de la cárcel > mover la ficha
// más adelantada. Prefiere casillas seguras y formar torre,
// y evita dejar fichas solas al alcance si hay alternativa clara.
import 'poleana_engine.dart';

Move? chooseCpuMove(PoleanaGame game) {
  final moves = game.legalMoves();
  if (moves.isEmpty) return null;
  final player = game.currentPlayer;

  int score(Move m) {
    var s = 0;
    if (m.isCapture) s += 100;
    switch (m.kind) {
      case MoveKind.exitTower:
        s += 80;
      case MoveKind.exitThree:
        s += 70;
      case MoveKind.exitStart:
        s += 60;
      case MoveKind.exitSix:
        s += 50;
      case MoveKind.bonus:
        s += 40;
      case MoveKind.move:
        break;
    }
    // Llegar a meta / avanzar mucho.
    if (m.targetProgress == PoleanaGame.finishProgress) s += 90;
    s += m.targetProgress;
    // Casilla segura al llegar.
    if (m.targetProgress >= 0 &&
        m.targetProgress <= PoleanaGame.lastCircuitProgress &&
        game.isSafeProgress(player, m.targetProgress)) {
      s += 30;
    }
    // Formar torre.
    if (m.targetProgress >= 0 && m.targetProgress < PoleanaGame.finishProgress) {
      final ownThere = game.piecesAt(player, m.targetProgress).length;
      if (ownThere == 1) s += 25;
    }
    // Evitar dejar una ficha sola en casilla no segura al
    // alcance de un rival (1..6 casillas por detrás).
    if (m.targetProgress >= 0 &&
        m.targetProgress <= PoleanaGame.lastCircuitProgress &&
        !game.isSafeProgress(player, m.targetProgress)) {
      final myCircuit = game.circuitIndexFor(player, m.targetProgress);
      for (final rival in game.players) {
        if (rival.playerIndex == player.playerIndex) continue;
        for (final rp in rival.pieces) {
          if (!rp.onCircuit) continue;
          final rivalCircuit = game.circuitIndexFor(rival, rp.progress);
          final behind = (myCircuit - rivalCircuit) %
              PoleanaGame.circuitSize;
          if (behind >= 1 && behind <= 6) s -= 15;
        }
      }
    }
    return s;
  }

  moves.sort((a, b) => score(b).compareTo(score(a)));
  return moves.first;
}
