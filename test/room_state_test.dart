import 'package:flutter_test/flutter_test.dart';
import 'package:poleana/game/poleana_engine.dart';
import 'package:poleana/online/room_state.dart';

const _configs = [
  PlayerConfig(name: 'Ana', color: PlayerColor.red),
  PlayerConfig(name: 'Beto', color: PlayerColor.blue),
];

/// Partida con el sorteo inicial ya resuelto (gana el jugador 0).
PoleanaGame _startedGame() =>
    PoleanaGame.fromConfigs(_configs)..completeDrawForTest(0);

RoomPlayer _player(String uid, PlayerColor color, {bool isHost = false}) =>
    RoomPlayer(uid: uid, name: uid, color: color, isHost: isHost);

RoomState _waitingRoom({int version = 1}) => RoomState(
      code: 'ABC123',
      status: RoomStatus.waiting,
      hostUid: 'u1',
      maxPlayers: 4,
      players: [
        _player('u1', PlayerColor.red, isHost: true),
        _player('u2', PlayerColor.blue),
      ],
      version: version,
      updatedAtMillis: 1000,
    );

RoomState _playingRoom(PoleanaGame game,
    {int version = 2, GameAction? lastAction, List<String> log = const []}) {
  return _waitingRoom(version: version).copyWith(
    status: RoomStatus.playing,
    game: GameStateData.fromGame(game),
    lastAction: lastAction,
    log: log,
  );
}

void main() {
  test('GameStateData: serializar y restaurar reproduce el mismo motor',
      () {
    final game = _startedGame();
    game.setPieceProgressForTest(0, 0, 5);
    game.setPieceProgressForTest(0, 1, 12);
    game.setPieceProgressForTest(1, 0, 50);
    game.setDiceForTest(1, 2);

    final data = GameStateData.fromGame(game);
    final restored = GameStateData.fromMap(data.toMap());
    expect(restored, data);

    final rebuilt = restored.restoreGame(_configs);
    expect(rebuilt.currentPlayerIndex, game.currentPlayerIndex);
    expect(rebuilt.die1, 1);
    expect(rebuilt.die2, 2);
    expect(rebuilt.remainingDice, [1, 2]);
    expect(rebuilt.players[0].pieces[0].progress, 5);
    expect(rebuilt.players[0].pieces[1].progress, 12);
    expect(rebuilt.players[1].pieces[0].progress, 50);
    // Las mismas jugadas legales: el motor restaurado es idéntico.
    expect(rebuilt.legalMoves().length, game.legalMoves().length);
  });

  test('GameStateData: el estado inicial es todo en la cárcel', () {
    final data =
        GameStateData.fromGame(PoleanaGame.fromConfigs(_configs));
    expect(data.pieces, [
      [-1, -1, -1, -1],
      [-1, -1, -1, -1],
    ]);
    expect(data.currentPlayerIndex, 0);
    expect(data.winnerIndex, isNull);
    expect(data.drawPending, isTrue);
  });

  test('RoomState: serializar y leer conserva jugadores, log y versión',
      () {
    final game = _startedGame();
    final room = _playingRoom(
      game,
      version: 7,
      lastAction: const GameAction(type: GameActionType.start, playerIndex: 0),
      log: ['¡Empezó la partida!'],
    );
    final copy = RoomState.fromMap(room.code, room.toMap());
    expect(copy.code, 'ABC123');
    expect(copy.status, RoomStatus.playing);
    expect(copy.hostUid, 'u1');
    expect(copy.maxPlayers, 4);
    expect(copy.players.length, 2);
    expect(copy.players[0].isHost, isTrue);
    expect(copy.players[1].color, PlayerColor.blue);
    expect(copy.game, isNotNull);
    expect(copy.game, GameStateData.fromGame(game));
    expect(copy.log, ['¡Empezó la partida!']);
    expect(copy.version, 7);
    expect(copy.playerIndexFor('u2'), 1);
    expect(copy.playerIndexFor('nadie'), isNull);
    expect(copy.isFull, isFalse);
  });

  test('RoomPlayer: color desconocido cae a Rojo', () {
    final p = RoomPlayer.fromMap({
      'uid': 'u9',
      'name': 'X',
      'color': 'morado',
    });
    expect(p.color, PlayerColor.red);
    expect(p.name, 'X');
  });

  test('validateTransition: empezar partida es válido', () {
    final prev = _waitingRoom(version: 1);
    final game = _startedGame();
    final next = prev.copyWith(
      status: RoomStatus.playing,
      game: GameStateData.fromGame(game),
      lastAction: const GameAction(
        type: GameActionType.start,
        playerIndex: 0,
      ),
      version: 2,
    );
    expect(validateTransition(prev, next), isTrue);
  });

  test('validateTransition: empezar sin sorteo es inválido', () {
    final prev = _waitingRoom(version: 1);
    final game = PoleanaGame.fromConfigs(_configs);
    // Sorteo sin resolver: no es un inicio válido.
    final next = prev.copyWith(
      status: RoomStatus.playing,
      game: GameStateData.fromGame(game),
      lastAction: const GameAction(
        type: GameActionType.start,
        playerIndex: 0,
      ),
      version: 2,
    );
    expect(validateTransition(prev, next), isFalse);
  });

  test('validateTransition: empezar con fichas movidas es inválido', () {
    final prev = _waitingRoom(version: 1);
    final game = _startedGame();
    game.setPieceProgressForTest(0, 0, 5); // no es un inicio limpio
    final next = prev.copyWith(
      status: RoomStatus.playing,
      game: GameStateData.fromGame(game),
      lastAction: const GameAction(
        type: GameActionType.start,
        playerIndex: 0,
      ),
      version: 2,
    );
    expect(validateTransition(prev, next), isFalse);
  });

  test('validateTransition: tirar los dados es válido', () {
    final before = _startedGame();
    final prev = _playingRoom(before, version: 2);
    final after = _startedGame();
    after.rollDice(d1: 3, d2: 4);
    final next = _playingRoom(
      after,
      version: 3,
      lastAction: const GameAction(
        type: GameActionType.roll,
        playerIndex: 0,
        die1: 3,
        die2: 4,
      ),
    );
    expect(validateTransition(prev, next), isTrue);
  });

  test('validateTransition: una jugada legal es válida', () {
    final before = _startedGame();
    before.setDiceForTest(5, 1);
    final prev = _playingRoom(before, version: 2);
    final after = _startedGame();
    after.setDiceForTest(5, 1);
    final move = after
        .legalMoves()
        .firstWhere((m) => m.kind == MoveKind.exitStart);
    after.applyMove(move);
    final next = _playingRoom(
      after,
      version: 3,
      lastAction: GameAction(
        type: GameActionType.move,
        playerIndex: 0,
        moveKind: move.kind,
        pieceIds: move.pieceIds,
        steps: move.steps,
        targetProgress: move.targetProgress,
      ),
    );
    expect(validateTransition(prev, next), isTrue);
  });

  test('validateTransition: estado alterado (ficha movida a mano) es inválido',
      () {
    final before = _startedGame();
    final prev = _playingRoom(before, version: 2);
    final after = _startedGame();
    after.rollDice(d1: 3, d2: 4);
    // Alguien alteró el estado: una ficha aparece en la casilla 5.
    final tamperedMap = GameStateData.fromGame(after).toMap();
    tamperedMap['pieces'] = [
      [5, -1, -1, -1],
      [-1, -1, -1, -1],
    ];
    final tampered = GameStateData.fromMap(tamperedMap);
    final next = _playingRoom(
      after,
      version: 3,
      lastAction: const GameAction(
        type: GameActionType.roll,
        playerIndex: 0,
        die1: 3,
        die2: 4,
      ),
    ).copyWith(game: tampered);
    expect(validateTransition(prev, next), isFalse);
  });

  test('validateTransition: una jugada ilegal es inválida', () {
    final before = _startedGame();
    before.setDiceForTest(1, 2);
    final prev = _playingRoom(before, version: 2);
    // El estado "después" no importa: la acción misma es ilegal
    // (mover 5 a la casilla 99 no existe en las jugadas legales).
    final next = _playingRoom(
      before,
      version: 3,
      lastAction: const GameAction(
        type: GameActionType.move,
        playerIndex: 0,
        moveKind: MoveKind.move,
        pieceIds: [0],
        steps: 5,
        targetProgress: 99,
      ),
    );
    expect(validateTransition(prev, next), isFalse);
  });

  test('validateTransition: la jugada debe ser del jugador en turno', () {
    final before = _startedGame();
    final prev = _playingRoom(before, version: 2);
    final after = _startedGame();
    after.rollDice(d1: 3, d2: 4);
    final next = _playingRoom(
      after,
      version: 3,
      lastAction: const GameAction(
        type: GameActionType.roll,
        playerIndex: 1, // no es su turno, es el del 0
        die1: 3,
        die2: 4,
      ),
    );
    expect(validateTransition(prev, next), isFalse);
  });

  test('validateTransition: salto de versión no se valida', () {
    final before = _startedGame();
    final prev = _playingRoom(before, version: 2);
    final after = _startedGame();
    after.rollDice(d1: 3, d2: 4);
    final next = _playingRoom(
      after,
      version: 4, // salta la 3
      lastAction: const GameAction(
        type: GameActionType.roll,
        playerIndex: 0,
        die1: 3,
        die2: 4,
      ),
    );
    expect(validateTransition(prev, next), isFalse);
  });

  test('validateTransition: pasar el turno es válido', () {
    final before = _startedGame();
    before.setDiceForTest(2, 3);
    final prev = _playingRoom(before, version: 2);
    final after = _startedGame();
    after.setDiceForTest(2, 3);
    after.passTurn();
    final next = _playingRoom(
      after,
      version: 3,
      lastAction: const GameAction(
        type: GameActionType.pass,
        playerIndex: 0,
      ),
    );
    expect(validateTransition(prev, next), isTrue);
  });

  test('validateTransition: jugada de policía es válida', () {
    // Ana (Rojo, 0=36, 3=39) con policía; Beto (Azul, 0=6) en
    // progreso 35 -> casilla 41, a 2 de la casilla 3 de Ana.
    final before = PoleanaGame.fromConfigs(_configs, policeEnabled: true)
      ..completeDrawForTest(0);
    before.setPieceProgressForTest(0, 0, 10);
    before.setPieceProgressForTest(1, 0, 35);
    before.setDiceForTest(1, 2);
    final prev = _playingRoom(before, version: 2);
    final after = PoleanaGame.fromConfigs(_configs, policeEnabled: true)
      ..completeDrawForTest(0);
    after.setPieceProgressForTest(0, 0, 10);
    after.setPieceProgressForTest(1, 0, 35);
    after.setDiceForTest(1, 2);
    final move = after
        .legalMoves()
        .firstWhere((m) => m.kind == MoveKind.police);
    after.applyMove(move);
    final next = _playingRoom(
      after,
      version: 3,
      lastAction: GameAction(
        type: GameActionType.move,
        playerIndex: 0,
        moveKind: move.kind,
        pieceIds: move.pieceIds,
        steps: move.steps,
        targetProgress: move.targetProgress,
        capturedPlayerIndex: move.capturedPlayerIndex,
        capturedPieceId: move.capturedPieceId,
      ),
    );
    expect(validateTransition(prev, next), isTrue);
  });
}
