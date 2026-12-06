import 'package:flutter_test/flutter_test.dart';
import 'package:poleana/game/poleana_engine.dart';

PoleanaGame newGame({int players = 2}) {
  final colors = [
    PlayerColor.red,
    PlayerColor.blue,
    PlayerColor.green,
    PlayerColor.yellow,
  ];
  final game = PoleanaGame(
    configs: List.generate(
      players,
      (i) => PlayerConfig(name: 'J$i', color: colors[i]),
    ),
  );
  // Ordinary movement scenarios start with three pieces already on the
  // circuit; piece 0 remains jailed for tests that exercise jail exits.
  game.setPieceProgressForTest(0, 1, 20);
  game.setPieceProgressForTest(0, 2, 30);
  game.setPieceProgressForTest(0, 3, 40);
  return game;
}

void main() {
  test('salir con suma 6 a la casilla 0', () {
    final g = newGame();
    g.setDiceForTest(5, 1);
    final moves = g.legalMoves();
    expect(
      moves.any((m) =>
          m.kind == MoveKind.exitStart && m.targetProgress == 0),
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
      moves.any((m) =>
          m.kind == MoveKind.exitThree && m.targetProgress == 3),
      isTrue,
    );
    final move = moves.firstWhere((m) => m.kind == MoveKind.exitThree);
    g.applyMove(move);
    expect(g.players[0].pieces[move.pieceIds.first].progress, 3);
  });

  test('doble 6: una ficha a la 6 o dos en torre a la 0', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 1, -1);
    g.setDiceForTest(6, 6);
    final moves = g.legalMoves();
    expect(
      moves.any((m) =>
          m.kind == MoveKind.exitSix && m.targetProgress == 6),
      isTrue,
    );
    expect(
      moves.any((m) =>
          m.kind == MoveKind.exitTower && m.pieceIds.length == 2),
      isTrue,
    );
    final tower = moves.firstWhere((m) => m.kind == MoveKind.exitTower);
    g.applyMove(tower);
    expect(g.players[0].pieces[0].progress, 0);
    expect(g.players[0].pieces[1].progress, 0);
    // Torre formada: 2 fichas en la misma casilla.
    expect(g.isTower(g.players[0].pieces[0]), isTrue);
  });

  test('comer exacto devuelve a la cárcel y da +10 con una ficha', () {
    final g = newGame();
    // Rojo en progreso 5 (circuito 5), Azul en progreso 53
    // (circuito (15+53)%60 = 8): Rojo avanza 3 y cae exacto.
    g.setPieceProgressForTest(0, 0, 5);
    g.setPieceProgressForTest(1, 0, 53);
    g.setDiceForTest(1, 2); // mover 3 con una ficha
    final moves = g.legalMoves();
    final capture = moves.where((m) => m.isCapture).toList();
    expect(capture, isNotEmpty);
    g.applyMove(capture.first);
    expect(g.players[1].pieces[0].progress, -1);
    expect(g.pendingBonus, PoleanaGame.captureBonus);
    // El bonus solo ofrece jugadas de 10 con una ficha.
    final bonusMoves = g.legalMoves();
    expect(bonusMoves, isNotEmpty);
    expect(bonusMoves.every((m) => m.kind == MoveKind.bonus), isTrue);
    expect(bonusMoves.every((m) => m.steps == 10), isTrue);
  });

  test('doble seis: salir directo al 6 y golpear consume ambos dados y da +10', () {
    final g = newGame();
    // El rojo sale de cárcel directo al 6; el azul está en ese circuito.
    g.setPieceProgressForTest(1, 0, 51);
    g.setDiceForTest(6, 6);
    final exitAndCapture = g.legalMoves().singleWhere(
      (m) => m.kind == MoveKind.exitSix && m.isCapture,
    );
    g.applyMove(exitAndCapture);
    expect(g.players[0].pieces[0].progress, 6);
    expect(g.players[1].pieces[0].progress, -1);
    expect(g.remainingDice, isEmpty);
    expect(g.pendingBonus, PoleanaGame.captureBonus);
  });

  test('el bonus de una salida seis que captura se conserva aunque quede otra ficha en cárcel', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 1, -1); // Otra ficha sigue en cárcel.
    g.setPieceProgressForTest(1, 0, 51); // Circuito 6: captura al salir.
    g.setDiceForTest(6, 6);

    final exitCapture = g.legalMoves().singleWhere(
      (m) => m.kind == MoveKind.exitSix && m.isCapture,
    );
    g.applyMove(exitCapture);

    expect(g.pendingBonus, PoleanaGame.captureBonus);
    final bonusMoves = g.legalMoves();
    expect(bonusMoves, isNotEmpty);
    expect(bonusMoves.every((m) => m.kind == MoveKind.bonus), isTrue);
    expect(bonusMoves.every((m) => m.steps == 10), isTrue);
  });

  test('capturar usando un solo dado no genera premio +10', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 5);
    // Azul: circuito 6 corresponde a progreso 51.
    g.setPieceProgressForTest(1, 0, 51);
    g.setDiceForTest(1, 2);
    final capture = g.legalMoves().firstWhere((m) => m.isCapture);
    expect(capture.steps, 1);
    g.applyMove(capture);
    expect(g.players[1].pieces[0].progress, -1);
    expect(g.pendingBonus, 0);
  });

  test('golpear tiene prioridad sobre movimientos normales', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 5);
    g.setPieceProgressForTest(1, 0, 51);
    g.setDiceForTest(1, 2);
    final moves = g.legalMoves();
    expect(moves, isNotEmpty);
    expect(moves.every((m) => m.isCapture), isTrue);
  });

  test('salir tiene prioridad sobre avanzar cuando no hay golpe', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 10);
    g.setPieceProgressForTest(0, 1, -1); // Otra ficha sigue en cárcel.
    g.setDiceForTest(5, 1); // suma 6: salida disponible.
    final moves = g.legalMoves();
    expect(moves.isNotEmpty, isTrue);
    expect(moves.every((m) => m.kind == MoveKind.exitStart), isTrue);
  });

  test('casilla segura protege: no se puede comer', () {
    final g = newGame();
    // Azul en su salida: progreso 0 -> circuito 15 (segura).
    g.setPieceProgressForTest(1, 0, 0);
    // Rojo en progreso 12 -> circuito 12; con 3 llega a 15.
    g.setPieceProgressForTest(0, 0, 12);
    g.setDiceForTest(1, 2);
    final moves = g.legalMoves();
    final toSafe = moves.where((m) => m.targetProgress == 15).toList();
    expect(toSafe, isNotEmpty);
    expect(toSafe.every((m) => !m.isCapture), isTrue);
    g.applyMove(toSafe.first);
    // La ficha azul sigue ahí: convivir en segura está permitido.
    expect(g.players[1].pieces[0].progress, 0);
  });

  test('un apilamiento ilegal de tres fichas nunca se mueve como torre', () {
    final g = newGame(players: 3);
    g.setCurrentPlayerForTest(2);
    // Simula un estado heredado/corrupto con tres verdes en la misma casilla.
    g.setPieceProgressForTest(2, 0, 20);
    g.setPieceProgressForTest(2, 1, 20);
    g.setPieceProgressForTest(2, 2, 20);
    // Evita que la prioridad de salida desde cárcel bloquee el escenario.
    g.setPieceProgressForTest(2, 3, 30);
    g.setDiceForTest(1, 2);

    final moves = g.legalMoves();
    expect(moves, isNotEmpty);
    expect(moves.every((m) => m.pieceIds.length == 1), isTrue);

    // Separar una ficha deja una torre válida de dos, nunca mueve las tres.
    g.applyMove(moves.first);
    final atOrigin = g.players[2].pieces.where((p) => p.progress == 20).toList();
    expect(atOrigin, hasLength(2));
    expect(g.isTower(atOrigin.first), isTrue);
  });

  test('torre bloquea el paso de un rival', () {
    final g = newGame();
    // Azul forma torre en progreso 50 -> circuito (15+50)%60 = 5.
    g.setPieceProgressForTest(1, 0, 50);
    g.setPieceProgressForTest(1, 1, 50);
    // Rojo en progreso 2 -> circuito 2; con 3 llegaría a 5
    // (la torre) y con 4 la cruzaría: ambas ilegales.
    g.setPieceProgressForTest(0, 0, 2);
    g.setDiceForTest(1, 3);
    final moves = g.legalMoves();
    expect(moves.where((m) => m.targetProgress == 5), isEmpty);
    expect(moves.where((m) => m.targetProgress == 6), isEmpty);
  });

  test('torre no se puede comer', () {
    final g = newGame();
    g.setPieceProgressForTest(1, 0, 50);
    g.setPieceProgressForTest(1, 1, 50);
    g.setPieceProgressForTest(0, 0, 2);
    g.setDiceForTest(1, 2);
    final moves = g.legalMoves();
    expect(moves.any((m) => m.isCapture), isFalse);
  });

  test('meta con número exacto, y con número de más no se puede', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 68); // en escalera, falta 1
    g.setDiceForTest(1, 2);
    var moves = g.legalMoves();
    // Con 1 sí llega a 69; con 2 (68+2=70) y con 3 no.
    expect(moves.any((m) => m.targetProgress == 69), isTrue);
    expect(moves.any((m) => m.targetProgress > 69), isFalse);

    final g2 = newGame();
    g2.setPieceProgressForTest(0, 0, 68);
    g2.setDiceForTest(2, 3); // ni 2, ni 3, ni 5 llegan exacto
    moves = g2.legalMoves();
    expect(moves.where((m) => m.pieceIds.contains(0)), isEmpty);
  });

  test('dobles dan turno extra', () {
    final g = newGame();
    // Las otras fichas ya están fuera: no hay una salida prioritaria.
    g.setPieceProgressForTest(0, 1, 20);
    g.setPieceProgressForTest(0, 2, 30);
    g.setPieceProgressForTest(0, 3, 40);
    g.setPieceProgressForTest(0, 0, 10);
    g.setDiceForTest(3, 3);
    final move = g.legalMoves().firstWhere((m) => m.steps == 3);
    g.applyMove(move);
    // Quedaba un 3: aún es turno del mismo jugador.
    expect(g.currentPlayerIndex, 0);
    expect(g.remainingDice, [3]);
  });

  test('victoria con 4 fichas libres', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 69);
    g.setPieceProgressForTest(0, 1, 69);
    g.setPieceProgressForTest(0, 2, 69);
    g.setPieceProgressForTest(0, 3, 68);
    g.setDiceForTest(1, 2);
    final move = g.legalMoves().firstWhere(
      (m) => m.targetProgress == 69,
    );
    g.applyMove(move);
    expect(g.isGameOver, isTrue);
    expect(g.winnerIndex, 0);
  });

  test('si no hay salida de cárcel posible, puede capturar o mover fichas activas', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 5);
    g.setPieceProgressForTest(0, 1, -1); // Aún queda una ficha en cárcel.
    g.setPieceProgressForTest(1, 0, 53); // Rojo puede capturar en la 8.
    g.setDiceForTest(1, 2); // No permite salida de cárcel.
    final moves = g.legalMoves();
    expect(moves, isNotEmpty);
    expect(moves.every((m) => m.isCapture), isTrue);
    expect(moves.every((m) => m.pieceIds.every((id) => id != 1)), isTrue);
  });

  test('una tirada sin salida de cárcel permite mover fichas que ya están fuera', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 10);
    g.setPieceProgressForTest(0, 1, -1);
    g.setDiceForTest(5, 4); // No es una combinación de salida.
    final moves = g.legalMoves();
    expect(moves, isNotEmpty);
    expect(moves.every((m) => m.kind == MoveKind.move), isTrue);
    expect(moves.any((m) => m.pieceIds.contains(0)), isTrue);
  });

  test('el segundo dado sigue disponible aunque quede una ficha en cárcel', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 10);
    g.setPieceProgressForTest(0, 1, -1);
    g.setDiceForTest(1, 2);
    final firstMove = g.legalMoves().firstWhere(
      (m) => m.pieceIds.contains(0) && m.steps == 1,
    );
    g.applyMove(firstMove);
    expect(g.currentPlayerIndex, 0);
    expect(g.remainingDice, [2]);
    expect(g.legalMoves(), isNotEmpty);
    expect(g.legalMoves().every((m) => m.kind == MoveKind.move), isTrue);
  });

  test('si la salida de cárcel es posible tiene prioridad sobre comer', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 5);
    g.setPieceProgressForTest(0, 1, -1); // Aún queda una ficha en cárcel.
    g.setPieceProgressForTest(1, 0, 51); // Rojo podría comer en la 6.
    g.setDiceForTest(5, 1);
    final moves = g.legalMoves();
    expect(moves, hasLength(1));
    expect(moves.single.kind, MoveKind.exitStart);
  });

  test('una torre de dos puede moverse junta o desacoplar una ficha', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 10);
    g.setPieceProgressForTest(0, 1, 10);
    g.setPieceProgressForTest(0, 2, 30);
    g.setPieceProgressForTest(0, 3, 40);
    g.setDiceForTest(2, 3);
    final moves = g.legalMoves();
    expect(moves.any((m) => m.pieceIds.length == 2), isTrue);
    expect(moves.any((m) => m.pieceIds.length == 1 && m.pieceIds.single == 0), isTrue);
    expect(moves.any((m) => m.pieceIds.length == 1 && m.pieceIds.single == 1), isTrue);

    final split = moves.firstWhere(
      (m) => m.pieceIds.length == 1 && m.pieceIds.single == 0,
    );
    g.applyMove(split);
    expect(g.players[0].pieces[0].progress, isNot(10));
    expect(g.players[0].pieces[1].progress, 10);
  });

  test('una torre no puede aterrizar sobre una ficha propia y formar tres', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 10);
    g.setPieceProgressForTest(0, 1, 10);
    g.setPieceProgressForTest(0, 2, 13);
    g.setPieceProgressForTest(0, 3, 30);
    g.setDiceForTest(1, 2);
    final moves = g.legalMoves();
    expect(
      moves.where((m) => m.pieceIds.length == 2 && m.targetProgress == 13),
      isEmpty,
    );
  });

  test('salida en torre no crea tres fichas en la casilla cero', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 2, 0);
    g.setDiceForTest(6, 6);
    expect(g.legalMoves().any((m) => m.kind == MoveKind.exitTower), isFalse);
  });

  test('sin jugada legal el turno pasa', () {
    final g = newGame();
    // Ficha en 68, dados 2 y 3: ningún movimiento exacto.
    g.setPieceProgressForTest(0, 0, 68);
    g.setPieceProgressForTest(0, 1, -1);
    g.setPieceProgressForTest(0, 2, -1);
    g.setPieceProgressForTest(0, 3, -1);
    g.setDiceForTest(2, 3);
    expect(g.legalMoves(), isEmpty);
    g.passTurn();
    expect(g.currentPlayerIndex, 1);
  });
}
