import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:poleana/board3d/board_protocol.dart';
import 'package:poleana/game/poleana_engine.dart';

PoleanaGame newGame([int count = 4]) => PoleanaGame.fromConfigs([
  for (var i = 0; i < count; i++)
    PlayerConfig(name: 'J$i', color: PlayerColor.values[i], isCpu: i > 0),
])..drawPending = false;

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

  test('cada color recorre su propio lado físico del perímetro', () {
    final game = newGame();
    const circuitRoutes = {
      PlayerColor.blue: 'green',
      PlayerColor.red: 'yellow',
      PlayerColor.yellow: 'red',
      PlayerColor.green: 'blue',
    };
    for (final player in game.players) {
      expect(boardPositionFor(player, 0).progress, 3);
      expect(boardPositionFor(player, 54).progress, 9);
      expect(boardPositionFor(player, 0).routeColor,
          circuitRoutes[player.color]);
      expect(boardPositionFor(player, 54).routeColor,
          circuitRoutes[player.color]);
    }
  });

  test('cada color conserva su recta, escalera, meta y desvío', () {
    final game = newGame();
    const homeRoutes = {
      PlayerColor.blue: 'blue',
      PlayerColor.red: 'green',
      PlayerColor.yellow: 'yellow',
      PlayerColor.green: 'red',
    };
    for (final player in game.players) {
      expect(boardPositionFor(player, 55).progress, 55);
      expect(boardPositionFor(player, 60).progress, 60);
      expect(boardPositionFor(player, 61).progress, 69);
      expect(boardPositionFor(player, 55).routeColor,
          homeRoutes[player.color]);
      expect(boardPositionFor(player, 61).routeColor,
          homeRoutes[player.color]);
    }
    final blue = game.players.firstWhere((p) => p.color == PlayerColor.blue);
    expect(boardPositionFor(blue, 101).progress, 62);
    expect(boardPositionFor(blue, 101).routeColor, 'yellow');
    expect(boardPositionFor(blue, 111).progress, 62);
    expect(boardPositionFor(blue, 111).routeColor, 'green');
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
    final move = game.legalMoves().first;
    final payload = encodeMove(9, game, move);
    expect(payload['type'], 'move');
    expect(payload['id'], 9);
    expect(payload['path'], hasLength(move.steps));
    expect(payload['to'], boardPositionFor(
      game.currentPlayer, move.targetProgress).progress);
    expect(payload['reachesGoal'], isFalse);
  });

  test('animación conserva la rama exacta elegida por el jugador', () {
    final game = newGame(2);
    game.setPieceProgressForTest(0, 0, 13);
    game.setDiceForTest(1, 2);
    final moves = game.legalMoves();
    final direct = moves.firstWhere((m) => m.targetProgress == 16);
    final safe = moves.firstWhere((m) => m.targetProgress == 102);

    final directPayload = encodeMove(10, game, direct);
    final safePayload = encodeMove(11, game, safe);
    final expected = (Move move) => move.routePath!.map((progress) {
      final p = boardPositionFor(game.currentPlayer, progress);
      return {'progress': p.progress, 'color': p.routeColor};
    }).toList();

    expect(directPayload['path'], expected(direct));
    expect(safePayload['path'], expected(safe));
    expect(directPayload['path'], isNot(safePayload['path']));
    expect(moveChipLabel(game, direct), contains('por abajo, con riesgo'));
    expect(moveChipLabel(game, safe), contains('por arriba, seguro'));
  });

  test('policía se serializa como derribo de la ficha rival', () {
    final game = PoleanaGame.fromConfigs([
      const PlayerConfig(name: 'Azul', color: PlayerColor.blue),
      const PlayerConfig(name: 'Amarillo', color: PlayerColor.yellow),
    ], policeEnabled: true)..drawPending = false;
    game.setPieceProgressForTest(1, 0, 50);
    game.setPieceProgressForTest(0, 0, 10);
    game.setDiceForTest(1, 2);
    final move = game.legalMoves().firstWhere(
      (m) => m.kind == MoveKind.police,
    );

    final payload = encodeMove(12, game, move);
    expect(payload['kind'], 'police');
    expect(payload['pieceIds'], isEmpty);
    expect(payload['captured']['p'], 1);
    expect(payload['captured']['id'], 0);
    expect(payload['captured']['routeColor'], isNotEmpty);
    expect(moveChipLabel(game, move), contains('Policía'));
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
