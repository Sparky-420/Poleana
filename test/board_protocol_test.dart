// Pruebas de la conexión Flutter <-> tablero 3D.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:poleana/board3d/board_protocol.dart';
import 'package:poleana/game/poleana_engine.dart';

PoleanaGame newGame([int n = 4]) {
  final game = PoleanaGame(configs: [
    for (var i = 0; i < n; i++)
      PlayerConfig(name: 'J$i', color: PlayerColor.values[i], isCpu: i > 0),
  ]);
  // Keep the active player's board populated so protocol tests exercise
  // movement rather than the mandatory jail-exit phase.
  game.setPieceProgressForTest(0, 1, 20);
  game.setPieceProgressForTest(0, 2, 30);
  game.setPieceProgressForTest(0, 3, 40);
  return game;
}

void main() {
  test('setup lleva jugadores, colores y lado de la cámara', () {
    final g = newGame(3);
    final m = encodeSetup(g,
        viewer: PlayerColor.blue, followTurn: true, sound: false);
    expect(m['type'], 'setup');
    expect((m['players'] as List).length, 3);
    expect((m['players'] as List)[1]['color'], 'blue');
    expect(m['viewerColor'], 'blue');
    expect(m['followTurn'], true);
    expect(m['sound'], false);
  });

  test('state incluye las 16 fichas con su progreso y los dados', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 20);
    g.setPieceProgressForTest(0, 1, 30);
    g.setPieceProgressForTest(0, 2, 10);
    g.setPieceProgressForTest(0, 3, 40);
    g.setDiceForTest(4, 2);
    final s = encodeState(g, moves: g.legalMoves(), interactive: true);
    final pieces = s['pieces'] as List;
    expect(pieces.length, 16);
    expect(pieces.firstWhere((p) => p['p'] == 0 && p['id'] == 2)['progress'],
        1);
    expect(s['dice'], [4, 2]);
    expect(s['current'], 0);
    expect(s['winner'], isNull);
    // Sin fichas en cárcel, la ficha del circuito conserva sus movimientos.
    expect(s['legalPieces'], contains('0-2'));
  });

  test('sin interacción (CPU o animando) no hay fichas ni destinos', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 5);
    g.setDiceForTest(1, 2);
    final s = encodeState(g,
        moves: g.legalMoves(), interactive: false, selectedKey: '0-0');
    expect(s['legalPieces'], isEmpty);
    expect(s['targets'], isEmpty);
    expect(s['selected'], isNull);
  });

  test('destinos de la ficha elegida apuntan a la lista de jugadas', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 5);
    g.setDiceForTest(1, 2);
    final moves = g.legalMoves();
    final s =
        encodeState(g, moves: moves, interactive: true, selectedKey: '0-0');
    final targets = (s['targets'] as List).cast<Map<String, dynamic>>();
    expect(targets.map((t) => t['progress']).toSet(), {57, 58, 59});
    for (final t in targets) {
      final move = moves[t['move'] as int];
      expect(move.pieceIds, contains(0));
      expect(boardPositionFor(g.currentPlayer, move.targetProgress).progress, t['progress']);
    }
  });

  test('chooseMove del tablero aplica la jugada correcta en el motor', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 5);
    g.setDiceForTest(1, 2);
    final moves = g.legalMoves();
    final s =
        encodeState(g, moves: moves, interactive: true, selectedKey: '0-0');
    final sum = (s['targets'] as List).firstWhere((t) => t['progress'] == 8);
    final event = decodeBoardEvent(
        jsonEncode({'type': 'chooseMove', 'move': sum['move']}));
    expect(event, isA<BoardChooseMove>());
    g.applyMove(moves[(event as BoardChooseMove).moveIndex]);
    expect(g.players[0].pieces[0].progress, 8);
  });

  test('move codifica salida, destino y ficha comida antes de aplicar', () {
    final g = newGame(2);
    // Azul en progreso 24; Amarillo (inicio 21) en progreso 12.
    g.setPieceProgressForTest(0, 0, 24);
    g.setPieceProgressForTest(1, 0, 12)
    g.setDiceForTest(1, 2);
    final cap = g.legalMoves().firstWhere((m) => m.isCapture);
    final msg = encodeMove(7, g, cap);
    expect(msg['type'], 'move');
    expect(msg['id'], 7);
    expect(msg['from'], 15);
    expect(msg['to'], 18);
    expect(msg['path'], hasLength(3));
    expect(msg['captured'], {'p': 1, 'id': 0, 'color': 'yellow'});
  });


  test('adaptador v3.3 conserva circuito, recta, meta y desvíos por base', () {
    final g = newGame(4);
    final expectedCircuit = {
      PlayerColor.blue: 51,
      PlayerColor.yellow: 36,
      PlayerColor.red: 36,
      PlayerColor.green: 21,
    };
    for (final player in g.players) {
      expect(boardPositionFor(player, 0).progress,
          expectedCircuit[player.color]);
      expect(boardPositionFor(player, 55).progress, 55);
      expect(boardPositionFor(player, 60).progress, 60);
      expect(boardPositionFor(player, 61).progress, 69);
    }

    final blue = g.players.firstWhere((p) => p.color == PlayerColor.blue);
    final detour = boardPositionFor(blue, 101);
    expect(detour.progress, 62);
    expect(detour.routeColor, 'yellow');
    final nextBase = boardPositionFor(blue, 111);
    expect(nextBase.progress, 62);
    expect(nextBase.routeColor, 'red');
  });

  test('eventos del tablero se decodifican y lo inválido no rompe', () {
    expect(decodeBoardEvent('{"type":"ready"}'), isA<BoardReady>());
    final tap = decodeBoardEvent('{"type":"pieceTap","p":1,"id":3}');
    expect(tap, isA<BoardPieceTap>());
    expect((tap as BoardPieceTap).pieceId, 3);
    expect(decodeBoardEvent('{"type":"animDone","id":4}'), isA<BoardAnimDone>());
    expect((decodeBoardEvent('{"type":"error","reason":"webgl"}') as BoardError)
        .reason, 'webgl');
    expect(decodeBoardEvent('no json'), isA<BoardUnknown>());
    expect(decodeBoardEvent('{"type":"pieceTap"}'), isA<BoardUnknown>());
  });

  test('textos de opciones: prioridad de salidas y movimientos', () {
    final g = newGame();
    g.setPieceProgressForTest(0, 0, 5);
    g.setPieceProgressForTest(0, 1, -1);
    g.setPieceProgressForTest(0, 2, -1);
    g.setDiceForTest(6, 6);
    final labels = g.legalMoves().map((m) => moveChipLabel(g, m)).toSet();
    expect(labels, contains('Salir a la casilla 6'));
    expect(labels, contains('Torre a la 0'));
    expect(labels, isNot(contains('Mover 6 · dado')));
    expect(labels, isNot(contains('Suma 12')));

    final g2 = newGame();
    g2.setPieceProgressForTest(0, 0, 5);
    g2.setPieceProgressForTest(0, 1, -1);
    g2.setDiceForTest(6, 3);
    final l2 = g2.legalMoves().map((m) => moveChipLabel(g2, m)).toSet();
    expect(l2, contains('Salir a la casilla 3'));
    expect(l2, isNot(contains('Suma 9')));

    final g3 = newGame();
    for (var id = 1; id < 4; id++) {
      g3.setPieceProgressForTest(0, id, 20 + id * 5);
    }
    g3.setPieceProgressForTest(0, 0, 5);
    g3.setDiceForTest(6, 3);
    final l3 = g3.legalMoves().map((m) => moveChipLabel(g3, m)).toSet();
    expect(l3, contains('Mover 6 · dado'));
    expect(l3, contains('Suma 9'));
  });

  test('la llamada JS es una cadena JSON segura', () {
    final js = jsCallFor({'type': 'state', 'name': "O'Neil \"x\""});
    expect(js, startsWith('window.Board3D&&window.Board3D.receive("'));
    final inner = js.substring(js.indexOf('(') + 1, js.lastIndexOf(')'));
    final decoded = jsonDecode(jsonDecode(inner) as String) as Map;
    expect(decoded['name'], "O'Neil \"x\"");
  });
}
