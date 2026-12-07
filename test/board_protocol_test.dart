import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:poleana/board3d/board_protocol.dart';
import 'package:poleana/game/poleana_engine.dart';

PoleanaGame newGame([int count = 4]) => PoleanaGame.fromConfigs([
  for (var i = 0; i < count; i++)
    PlayerConfig(name: 'J$i', color: PlayerColor.values[i], isCpu: i > 0),
]);

void main() {
  test('setup transmite colores, jugadores y seguimiento de cámara', () {
    final game = newGame(3);
    final setup = encodeSetup(game,
        viewer: PlayerColor.blue, followTurn: true, sound: false);
    expect(setup['type'], 'setup');
    expect((setup['players'] as List), hasLength(3));
    expect(setup['viewerColor'], 'blue');
    expect(setup['followTurn'], isTrue);
    expect(setup['sound'], isFalse);
  });

  test('adaptador conserva los puntos del circuito de los cuatro colores', () {
    final game = newGame();
    for (final player in game.players) {
      // La ruta 3D invierte el sentido del perímetro y alinea cada
      // color con su lado físico: todos salen del índice visual 3.
      expect(boardPositionFor(player, 0).progress, 3);
      expect(boardPositionFor(player, 54).progress, 9);
    }
  });

  test('adaptador conserva rectas, metas y desvíos en la base correcta', () {
    final game = newGame();
    for (final player in game.players) {
      expect(boardPositionFor(player, 55).progress, 55);
      expect(boardPositionFor(player, 60).progress, 60);
      expect(boardPositionFor(player, 61).progress, 69);
    }
    final blue = game.players.firstWhere((p) => p.color == PlayerColor.blue);
    expect(boardPositionFor(blue, 101).progress, 62);
    expect(boardPositionFor(blue, 101).routeColor, 'green');
    expect(boardPositionFor(blue, 111).progress, 62);
    expect(boardPositionFor(blue, 111).routeColor, 'blue');
  });

  test('state manda posiciones 3D convertidas y destinos legales', () {
    final game = newGame();
    game.setPieceProgressForTest(0, 0, 5);
    game.setPieceProgressForTest(0, 1, 20);
    game.setPieceProgressForTest(0, 2, 30);
    game.setPieceProgressForTest(0, 3, 40);
    game.setDiceForTest(1, 2);
    final moves = game.legalMoves();
    final state = encodeState(
      game, moves: moves, interactive: true, selectedKey: '0-0');
    final pieces = state['pieces'] as List;
    expect(pieces, hasLength(16));
    expect(pieces.firstWhere((p) => p['p'] == 0 && p['id'] == 0)['progress'],
        58);
    expect(pieces.firstWhere((p) => p['p'] == 0 && p['id'] == 0)['routeColor'],
        'green');
    final targets = (state['targets'] as List);
    expect(targets, isNotEmpty);
    for (final target in targets) {
      final move = moves[target['move'] as int];
      final mapped = boardPositionFor(game.currentPlayer, move.targetProgress);
      expect(target['progress'], mapped.progress);
      expect(target['color'], mapped.routeColor);
    }
  });

  test('animación codifica la ruta legal completa antes de aplicar', () {
    final game = newGame(2);
    game.setPieceProgressForTest(0, 0, 5);
    game.setPieceProgressForTest(0, 1, 20);
    game.setPieceProgressForTest(0, 2, 30);
    game.setPieceProgressForTest(0, 3, 40);
    game.setDiceForTest(1, 2);
    final move = game.legalMoves().firstWhere(
      (m) => m.pieceIds.contains(0) && m.steps == 3);
    final payload = encodeMove(9, game, move);
    expect(payload['type'], 'move');
    expect(payload['id'], 9);
    expect(payload['path'], hasLength(3));
    expect(payload['to'], boardPositionFor(
      game.currentPlayer, move.targetProgress).progress);
    expect(payload['reachesGoal'], isFalse);
  });

  test('eventos del tablero decodifican tap, movimiento y animación', () {
    expect(decodeBoardEvent('{"type":"ready"}'), isA<BoardReady>());
    final tap = decodeBoardEvent('{"type":"pieceTap","p":1,"id":3}');
    expect(tap, isA<BoardPieceTap>());
    expect((tap as BoardPieceTap).pieceId, 3);
    expect(decodeBoardEvent('{"type":"chooseMove","move":2}'),
        isA<BoardChooseMove>());
    expect(decodeBoardEvent('{"type":"animDone","id":4}'),
        isA<BoardAnimDone>());
    expect(decodeBoardEvent('not-json'), isA<BoardUnknown>());
  });

  test('la llamada JavaScript serializa el mensaje sin romper comillas', () {
    final js = jsCallFor({'type': 'state', 'name': "O'Neil \"x\""});
    final inner = js.substring(js.indexOf('(') + 1, js.lastIndexOf(')'));
    final decoded = jsonDecode(jsonDecode(inner) as String) as Map;
    expect(decoded['name'], "O'Neil \"x\"");
  });
}
