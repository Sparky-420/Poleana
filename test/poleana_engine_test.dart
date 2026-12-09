// Tests del motor — Reglamento v3.3 de juegopoleana.com.
//
// Geometría usada en los tests (progreso -> casilla):
// Azul (J0): casilla (6 + p) % 60. Amarillo (J1): (21 + p) % 60.
// Rojo (J2): (36 + p) % 60. Verde (J3): (51 + p) % 60.
// Casillas 0: Azul 6, Amarillo 21, Rojo 36, Verde 51.
// Casillas 3 (policía): Azul 9, Amarillo 24, Rojo 39, Verde 54.
// Casilla 9 (recta): Azul 0, Amarillo 15, Rojo 30, Verde 45.
import 'package:flutter_test/flutter_test.dart';
import 'package:poleana/game/poleana_engine.dart';

PoleanaGame newGame({int players = 2, bool policeEnabled = false}) {
  final colors = [
    PlayerColor.blue,
    PlayerColor.yellow,
    PlayerColor.red,
    PlayerColor.green,
  ];
  return PoleanaGame.fromConfigs(
    List.generate(
      players,
      (i) => PlayerConfig(name: 'J$i', color: colors[i]),
    ),
    policeEnabled: policeEnabled,
  )..completeDrawForTest(0);
}

void main() {
  test('salir con suma 6 a la casilla 0', () {
    final g = newGame();
    g.setDiceForTest(5, 1);
    final moves = g.legalMoves();
    expect(
      moves.any(
          (m) => m.kind == MoveKind.exitStart && m.targetProgress == 0),
      isTrue,
    );
    final move = moves.firstWhere((m) => m.kind == MoveKind.exitStart);
    g.applyMove(move);
    expect(g.players[0].pieces[move.pieceIds.first].progress, 0);
  });

  test('salir con 6+3 directo a la casilla 3', () {
    final g = newGame();
    g.setDiceForTest(6, 3);
    final moves = g.legalMoves();
    expect(
      moves.any(
          (m) => m.kind == MoveKind.exitThree && m.targetProgress == 3),
      isTrue,
    );
    final move = moves.firstWhere((m) => m.kind == MoveKind.exitThree);
    g.applyMove(move);
    expect(g.players[0].pieces[move.pieceIds.first].progress, 3);
  });

  test('un 6 solo con otro dado NO saca ficha', () {
    final g = newGame();
    g.setDiceForTest(6, 2);
    // Sin fichas en el tablero, no hay jugada: el 6 solo no sale.
    expect(g.legalMoves(), isEmpty);
  });

  test('6+6: salen dos fichas, una por cada 6, y repite si juega todo', () {
    final g = newGame();
    g.setDiceForTest(6, 6);
    final moves = g.legalMoves();
    final exits =
        moves.where((m) => m.kind == MoveKind.exitStart).toList();
    // Una salida por cada ficha en la cárcel (el jugador elige cuál).
    expect(exits.length, 4);
    // Sale la primera ficha con un 6.
    g.applyMove(exits.first);
    expect(g.players[0].pieces[exits.first.pieceIds.first].progress, 0);
    expect(g.remainingDice, [6]);
    // El otro 6 mueve una ficha en el tablero (no sale otra).
    final move6 = g
        .legalMoves()
        .firstWhere((m) => m.steps == 6 && m.kind == MoveKind.move);
    g.applyMove(move6);
    expect(g.remainingDice, isEmpty);
    // Tirada completa con dobles: vuelve a tirar el mismo jugador.
    expect(g.currentPlayerIndex, 0);
    expect(g.canRoll, isTrue);
  });

  test('6+6 con una sola ficha en la cárcel: sale y el otro 6 mueve', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 1, 10);
    g.setPieceProgressForTest(0, 2, 20);
    g.setPieceProgressForTest(0, 3, 30);
    g.setDiceForTest(6, 6);
    final exits = g
        .legalMoves()
        .where((m) => m.kind == MoveKind.exitStart)
        .toList();
    expect(exits.length, 1);
    g.applyMove(exits.first);
    expect(g.remainingDice, [6]);
    expect(g.legalMoves().any((m) => m.kind == MoveKind.exitStart),
        isFalse);
  });

  test('salida obligatoria: si hay salida legal, solo salidas', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 10);
    g.setDiceForTest(5, 1); // suma 6, hay salida legal
    final moves = g.legalMoves();
    expect(moves, isNotEmpty);
    expect(moves.every((m) => m.kind == MoveKind.exitStart), isTrue);
  });

  test('salida bloqueada por tope rival en tu 0: no hay salida', () {
    final g = newGame();
    // Amarillo forma tope en la casilla 6 (el 0 de Azul):
    // progreso 45 -> (21+45)%60 = 6.
    g.setPieceProgressForTest(1, 0, 45);
    g.setPieceProgressForTest(1, 1, 45);
    g.setPieceProgressForTest(0, 0, 10);
    g.setDiceForTest(5, 1);
    final moves = g.legalMoves();
    expect(moves.any((m) => m.kind == MoveKind.exitStart), isFalse);
    // Pero sí puede mover la ficha que ya está en el tablero.
    expect(moves.any((m) => m.kind == MoveKind.move), isTrue);
  });

  test('en tu propia 0 se pueden juntar más de 2 fichas', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 0);
    g.setPieceProgressForTest(0, 1, 0);
    g.setDiceForTest(5, 1);
    final exits = g
        .legalMoves()
        .where((m) => m.kind == MoveKind.exitStart)
        .toList();
    expect(exits, isNotEmpty);
    g.applyMove(exits.first);
    final onZero = g.players[0].pieces
        .where((p) => p.progress == 0)
        .length;
    expect(onZero, 3);
  });

  test('comer exacto devuelve a la cárcel y da +10 con una ficha', () {
    final g = newGame();
    // Azul en progreso 30 (casilla 36), Amarillo en progreso 18
    // (casilla 39): Azul avanza 3 y cae exacto.
    g.setPieceProgressForTest(0, 0, 30);
    g.setPieceProgressForTest(1, 0, 18);
    g.setDiceForTest(1, 2); // mover 3 con una ficha
    final moves = g.legalMoves();
    final capture = moves.where((m) => m.isCapture).toList();
    expect(capture, isNotEmpty);
    g.applyMove(capture.first);
    expect(g.players[1].pieces[0].progress, -1);
    expect(g.pendingBonus, captureBonus);
    // El bonus solo ofrece jugadas de 10 con una ficha.
    final bonusMoves = g.legalMoves();
    expect(bonusMoves, isNotEmpty);
    expect(bonusMoves.every((m) => m.kind == MoveKind.bonus), isTrue);
    expect(bonusMoves.every((m) => m.steps == 10), isTrue);
    g.applyMove(bonusMoves.first);
    expect(g.players[0].pieces[0].progress, 43);
    expect(g.pendingBonus, 0);
  });

  test('captura obligatoria: si hay captura, solo capturas', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 30);
    g.setPieceProgressForTest(1, 0, 18);
    // Otra ficha de Azul que podría moverse sin comer.
    g.setPieceProgressForTest(0, 1, 40);
    g.setDiceForTest(1, 2);
    final moves = g.legalMoves();
    expect(moves, isNotEmpty);
    expect(moves.every((m) => m.isCapture), isTrue);
  });

  test('+10 solo se obtiene al capturar usando la suma de los dos dados', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 30);
    // La primera rival está a 8 pasos: se captura usando 3+5.
    g.setPieceProgressForTest(1, 0, 23);
    // La segunda rival queda a 10 pasos del punto de captura.
    g.setPieceProgressForTest(1, 1, 33);
    g.setDiceForTest(3, 5);

    final capture = g
        .legalMoves()
        .firstWhere((m) => m.isCapture && m.steps == 8);
    g.applyMove(capture);

    expect(g.pendingBonus, captureBonus);
    expect(g.remainingDice, isEmpty);

    // El +10 se juega como movimiento independiente, no se combina
    // con un dado individual ni conserva dados de la tirada original.
    final bonusCapture = g
        .legalMoves()
        .firstWhere((m) => m.kind == MoveKind.bonus && m.isCapture);
    expect(bonusCapture.steps, 10);
    g.applyMove(bonusCapture);

    expect(g.players[1].pieces[1].progress, -1);
    // Una captura hecha con el propio bonus no genera otro +10.
    expect(g.pendingBonus, 0);
  });

  test('el +10 se pierde si no se puede jugar', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 30);
    g.setPieceProgressForTest(1, 0, 18);
    // Tope de Amarillo en la casilla 49, justo donde caería el +10.
    g.setPieceProgressForTest(1, 1, 28);
    g.setPieceProgressForTest(1, 2, 28);
    g.setDiceForTest(1, 2);
    final capture = g.legalMoves().firstWhere((m) => m.isCapture);
    g.applyMove(capture);
    // El +10 no se puede jugar y no quedan dados: el turno pasa.
    expect(g.pendingBonus, 0);
    expect(g.currentPlayerIndex, 1);
  });

  test('tu propia casilla 0 protege: no se puede caer ahí', () {
    final g = newGame();
    // Amarillo en su casilla 0 (progreso 0 -> casilla 21).
    g.setPieceProgressForTest(1, 0, 0);
    // Azul en progreso 12 -> casilla 18; con 3 llegaría a 21.
    g.setPieceProgressForTest(0, 0, 12);
    g.setDiceForTest(1, 2);
    final moves = g.legalMoves();
    expect(moves.where((m) => m.targetProgress == 15), isEmpty);
    expect(moves.any((m) => m.isCapture), isFalse);
    // La ficha de Amarillo sigue ahí.
    expect(g.players[1].pieces[0].progress, 0);
  });

  test('la casilla 3 NO protege: ahí sí se come', () {
    final g = newGame();
    // Amarillo en su casilla 3 (progreso 3 -> casilla 24).
    g.setPieceProgressForTest(1, 0, 3);
    // Azul en progreso 14 -> casilla 20; con la suma 4 pasa por el 0
    // de Amarillo (se puede pasar, no terminar) y cae en la 3.
    g.setPieceProgressForTest(0, 0, 14);
    g.setDiceForTest(2, 2);
    final moves = g.legalMoves();
    final capture = moves.where((m) => m.isCapture).toList();
    expect(capture, isNotEmpty);
    expect(capture.first.steps, 4);
    g.applyMove(capture.first);
    expect(g.players[1].pieces[0].progress, -1);
  });

  test('tope rival bloquea el paso y no se puede comer', () {
    final g = newGame();
    // Amarillo forma tope en la casilla 8: progreso 47 -> (21+47)%60.
    g.setPieceProgressForTest(1, 0, 47);
    g.setPieceProgressForTest(1, 1, 47);
    // Azul en progreso 0 -> casilla 6; con 2 cae en el tope y con 3
    // lo cruzaría: ambas ilegales.
    g.setPieceProgressForTest(0, 0, 0);
    g.setDiceForTest(1, 2);
    final moves = g.legalMoves();
    expect(moves.where((m) => m.targetProgress == 2), isEmpty);
    expect(moves.where((m) => m.targetProgress == 3), isEmpty);
    expect(moves.any((m) => m.isCapture), isFalse);
  });

  test('tope propio bloquea a tus propias fichas (salvo en tu 0)', () {
    final g = newGame();
    // Azul forma tope en progreso 10 (casilla 16).
    g.setPieceProgressForTest(0, 0, 10);
    g.setPieceProgressForTest(0, 1, 10);
    // Otra ficha de Azul en progreso 7; con 3 llegaría al tope.
    g.setPieceProgressForTest(0, 2, 7);
    g.setDiceForTest(1, 2);
    final moves = g.legalMoves();
    expect(
      moves.where((m) => m.pieceIds.contains(2) && m.targetProgress == 10),
      isEmpty,
    );
  });

  test('desvío por inmunidad: opcional, más largo y seguro', () {
    final g = newGame();
    // Azul en progreso 13, justo antes de su 14.
    g.setPieceProgressForTest(0, 0, 13);
    g.setDiceForTest(1, 2);
    final moves = g.legalMoves();
    // Con 1 paso llega a su 14 (perímetro).
    expect(moves.any((m) => m.targetProgress == 14), isTrue);
    // Con 2 pasos, el perímetro (15) es el 0 de Amarillo: ilegal.
    // Solo queda el desvío (101).
    expect(moves.any((m) => m.targetProgress == 15), isFalse);
    expect(moves.any((m) => m.targetProgress == 101), isTrue);
    // Con 3 pasos, por el perímetro (16) o por el desvío (102).
    expect(moves.any((m) => m.targetProgress == 16), isTrue);
    expect(moves.any((m) => m.targetProgress == 102), isTrue);

    // La interfaz debe conservar la decisión exacta, no reconstruirla
    // después por el primer camino que coincida con el destino.
    final direct = moves.firstWhere((m) => m.targetProgress == 16);
    final safe = moves.firstWhere((m) => m.targetProgress == 102);
    expect(direct.routePath, [14, 15, 16]);
    expect(safe.routePath, [14, 101, 102]);
  });

  test('el desvío reingresa en tu casilla 4', () {
    final g = newGame();
    // Azul en el paso 7 del desvío 0 (progreso 107).
    g.setPieceProgressForTest(0, 0, 107);
    g.setDiceForTest(1, 2);
    final moves = g.legalMoves();
    // Un paso reingresa en el perímetro en progreso 19 (casilla 25).
    expect(moves.any((m) => m.targetProgress == 19), isTrue);
  });

  test('zona segura: una sola ficha por casilla, nadie rebasa', () {
    final g = newGame();
    // Azul en el paso 1 del desvío (101).
    g.setPieceProgressForTest(0, 0, 101);
    // Otra ficha de Azul en progreso 13: con 2 por el desvío
    // llegaría al 101, ocupado.
    g.setPieceProgressForTest(0, 1, 13);
    g.setDiceForTest(1, 2);
    final moves = g.legalMoves();
    expect(
      moves.where((m) => m.pieceIds.contains(1) && m.targetProgress == 101),
      isEmpty,
    );
  });

  test('zona segura bloquea el paso sobre una ficha individual', () {
    final g = newGame();
    // Una ficha azul ocupa el paso 2 del desvío (102).
    g.setPieceProgressForTest(0, 0, 102);
    // Otra ficha intenta recorrer 101 -> 102 -> 103: no puede brincar
    // la ficha que está en la ruta protegida, aunque sea individual.
    g.setPieceProgressForTest(0, 1, 101);
    g.setDiceForTest(1, 2);
    final moves = g.legalMoves();
    expect(
      moves.where((m) => m.pieceIds.contains(1) && m.targetProgress == 103),
      isEmpty,
    );
  });

  test('entrada a la recta final es obligatoria al llegar a tu 9', () {
    final g = newGame();
    // Azul en progreso 53, antes de su 9 (54).
    g.setPieceProgressForTest(0, 0, 53);
    g.setDiceForTest(1, 2);
    final moves = g.legalMoves();
    // Con 2 y 3 entra a la recta (55 y 56); no hay opción de
    // quedarse en el perímetro.
    expect(moves.any((m) => m.targetProgress == 55), isTrue);
    expect(moves.any((m) => m.targetProgress == 56), isTrue);
  });

  test('meta con número exacto, y con número de más no se puede', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 60); // en recta, falta 1
    g.setDiceForTest(1, 2);
    var moves = g.legalMoves();
    // Con 1 sí llega a 61; con 2 (62) y con 3 (63) no.
    expect(moves.any((m) => m.targetProgress == 61), isTrue);
    expect(moves.any((m) => m.targetProgress > 61), isFalse);

    final g2 = newGame();
    g2.setPieceProgressForTest(0, 0, 60);
    g2.setDiceForTest(2, 3); // ni 2, ni 3, ni 5 llegan exacto
    moves = g2.legalMoves();
    expect(moves.where((m) => m.pieceIds.contains(0)), isEmpty);
  });

  test('dobles: turno extra solo si se jugó la tirada completa', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 10);
    // Las demás fichas ya están en el tablero: con (3,3) la suma es 6
    // y si hubiera fichas en la cárcel la salida sería obligatoria.
    g.setPieceProgressForTest(0, 1, 20);
    g.setPieceProgressForTest(0, 2, 30);
    g.setPieceProgressForTest(0, 3, 40);
    g.setDiceForTest(3, 3);
    final move = g.legalMoves().firstWhere((m) => m.steps == 3);
    g.applyMove(move);
    // Quedaba un 3: aún es turno del mismo jugador.
    expect(g.currentPlayerIndex, 0);
    expect(g.remainingDice, [3]);
    final move2 = g.legalMoves().firstWhere((m) => m.steps == 3);
    g.applyMove(move2);
    // Tirada completa con dobles: vuelve a tirar.
    expect(g.currentPlayerIndex, 0);
    expect(g.canRoll, isTrue);
  });

  test('dobles: si solo se pudo jugar un dado, no hay tiro extra', () {
    final g = newGame();
    // Ficha en recta, a 3 de la meta: solo el primer 3 entra.
    g.setPieceProgressForTest(0, 0, 58);
    // Tope de Amarillo en la casilla 25 (progreso 4): bloquea el
    // segundo 3 de las demás fichas de Azul (16, 17 y 18).
    g.setPieceProgressForTest(1, 0, 4);
    g.setPieceProgressForTest(1, 1, 4);
    g.setPieceProgressForTest(0, 1, 16);
    g.setPieceProgressForTest(0, 2, 17);
    g.setPieceProgressForTest(0, 3, 18);
    g.setDiceForTest(3, 3);
    final move = g.legalMoves().firstWhere((m) => m.steps == 3);
    g.applyMove(move);
    expect(g.players[0].pieces[0].progress, 61);
    // El segundo 3 no se pudo jugar (tope): el turno pasa.
    expect(g.currentPlayerIndex, 1);
  });

  test('victoria con 4 fichas en la meta', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 61);
    g.setPieceProgressForTest(0, 1, 61);
    g.setPieceProgressForTest(0, 2, 61);
    g.setPieceProgressForTest(0, 3, 60);
    g.setDiceForTest(1, 2);
    final move = g.legalMoves().firstWhere(
      (m) => m.targetProgress == 61,
    );
    g.applyMove(move);
    expect(g.isGameOver, isTrue);
    expect(g.winnerIndex, 0);
  });

  test('sin jugada legal el turno pasa sin error', () {
    final g = newGame();
    // Ficha en 60, dados 2 y 3: ningún movimiento exacto.
    g.setPieceProgressForTest(0, 0, 60);
    g.setDiceForTest(2, 3);
    expect(g.legalMoves(), isEmpty);
    g.passTurn();
    expect(g.currentPlayerIndex, 1);
    expect(g.players[0].errors, 0);
  });

  test('pasar teniendo jugada es un error, sin devolver ficha', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 10);
    g.setDiceForTest(1, 2);
    expect(g.legalMoves(), isNotEmpty);
    g.passTurn();
    expect(g.players[0].errors, 1);
    expect(g.players[0].pieces[0].progress, 10);
    expect(g.currentPlayerIndex, 1);
  });

  test('5 errores descalifican y gana el que queda', () {
    final g = newGame();
    g.players[0].errors = 4;
    g.setPieceProgressForTest(0, 0, 10);
    g.setDiceForTest(1, 2);
    g.passTurn();
    expect(g.players[0].errors, 5);
    expect(g.players[0].disqualified, isTrue);
    expect(g.winnerIndex, 1);
    expect(g.isGameOver, isTrue);
  });

  test('reloj: al vencer, error y la ficha más adelantada a la cárcel', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 30);
    g.setPieceProgressForTest(0, 1, 10);
    g.setDiceForTest(1, 2);
    g.clockDeadline = DateTime.now().subtract(const Duration(seconds: 1));
    expect(g.clockExpired, isTrue);
    g.expireClock();
    expect(g.players[0].pieces[0].progress, -1);
    expect(g.players[0].pieces[1].progress, 10);
    expect(g.players[0].errors, 1);
    expect(g.currentPlayerIndex, 1);
  });

  test('reloj: en empate vuelve la última de las más adelantadas', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 30);
    g.setPieceProgressForTest(0, 1, 30);
    g.setDiceForTest(1, 2);
    g.expireClock();
    expect(g.players[0].pieces[0].progress, 30);
    expect(g.players[0].pieces[1].progress, -1);
  });

  test('reloj: sin ficha activa solo se registra el error', () {
    final g = newGame();
    g.setDiceForTest(1, 2);
    g.expireClock();
    expect(g.players[0].errors, 1);
    expect(g.players[0].pieces.every((p) => p.inJail), isTrue);
  });

  test('policías apagadas por defecto: no hay jugada de policía', () {
    final g = newGame();
    // Amarillo en progreso 50 -> casilla 11, a 2 de la casilla 3
    // de Azul (casilla 9).
    g.setPieceProgressForTest(1, 0, 50);
    g.setPieceProgressForTest(0, 0, 10);
    g.setDiceForTest(1, 2);
    expect(
      g.legalMoves().any((m) => m.kind == MoveKind.police),
      isFalse,
    );
  });

  test('policía: tumba con un dado, sin +10 y sin tiro extra', () {
    final g = newGame(policeEnabled: true);
    g.setPieceProgressForTest(1, 0, 50);
    g.setPieceProgressForTest(0, 0, 10);
    g.setDiceForTest(1, 2);
    final policeMoves = g
        .legalMoves()
        .where((m) => m.kind == MoveKind.police)
        .toList();
    expect(policeMoves, isNotEmpty);
    expect(policeMoves.first.steps, 2);
    expect(policeMoves.first.capturedPlayerIndex, 1);
    g.applyMove(policeMoves.first);
    expect(g.players[1].pieces[0].progress, -1);
    expect(g.pendingBonus, 0);
    expect(g.remainingDice, [1]);
  });

  test('policía cuenta como captura obligatoria', () {
    final g = newGame(policeEnabled: true);
    g.setPieceProgressForTest(1, 0, 50);
    g.setPieceProgressForTest(0, 0, 10);
    g.setDiceForTest(1, 2);
    final moves = g.legalMoves();
    // Solo la policía (captura); los movimientos sin captura no salen.
    expect(moves.every((m) => m.isCapture), isTrue);
    expect(moves.any((m) => m.kind == MoveKind.police), isTrue);
  });

  test('policía no tumba un tope', () {
    final g = newGame(policeEnabled: true);
    g.setPieceProgressForTest(1, 0, 50);
    g.setPieceProgressForTest(1, 1, 50);
    g.setPieceProgressForTest(0, 0, 10);
    g.setDiceForTest(1, 2);
    expect(
      g.legalMoves().any((m) => m.kind == MoveKind.police),
      isFalse,
    );
  });

  test('sorteo inicial: el mayor total empieza', () {
    final g = PoleanaGame.fromConfigs([
      const PlayerConfig(name: 'J0', color: PlayerColor.blue),
      const PlayerConfig(name: 'J1', color: PlayerColor.yellow),
    ]);
    expect(g.drawPending, isTrue);
    expect(g.canRoll, isFalse);
    expect(g.legalMoves(), isEmpty);
    g.rollDraw(d1: 6, d2: 6);
    g.rollDraw(d1: 1, d2: 1);
    expect(g.drawPending, isFalse);
    expect(g.drawWinnerIndex, 0);
    expect(g.currentPlayerIndex, 0);
    expect(g.canRoll, isTrue);
  });

  test('sorteo inicial: el empate repite solo entre los empatados', () {
    final g = PoleanaGame.fromConfigs([
      const PlayerConfig(name: 'J0', color: PlayerColor.blue),
      const PlayerConfig(name: 'J1', color: PlayerColor.yellow),
      const PlayerConfig(name: 'J2', color: PlayerColor.red),
    ]);
    g.rollDraw(d1: 3, d2: 3); // J0: 6
    g.rollDraw(d1: 3, d2: 3); // J1: 6
    g.rollDraw(d1: 1, d2: 1); // J2: 2
    expect(g.drawPending, isTrue);
    expect(g.drawContenders, {0, 1});
    expect(g.drawRounds.length, 2);
    g.rollDraw(d1: 6, d2: 6); // J0: 12
    g.rollDraw(d1: 1, d2: 1); // J1: 2
    expect(g.drawPending, isFalse);
    expect(g.drawWinnerIndex, 0);
  });

  test('sorteo completo con performFullDraw', () {
    final g = PoleanaGame.fromConfigs([
      const PlayerConfig(name: 'J0', color: PlayerColor.blue),
      const PlayerConfig(name: 'J1', color: PlayerColor.yellow),
    ]);
    g.performFullDraw();
    expect(g.drawPending, isFalse);
    expect(g.drawWinnerIndex, isNotNull);
    expect(g.currentPlayerIndex, g.drawWinnerIndex);
    expect(g.canRoll, isTrue);
  });
}
