// Estado de una sala privada y de la partida, serializable a Firestore.
//
// Este archivo es Dart puro: no importa nada de Firebase, así se
// puede probar sin red. La partida en línea se sincroniza guardando
// el estado completo del juego (progreso de cada ficha, dados,
// turno, bonus) después de cada acción. Cada cliente reconstruye
// su motor local desde ese estado, así todas las jugadas pasan
// por las mismas reglas de la casa del motor (ver validateTransition).
import '../game/poleana_engine.dart';

/// Estado de una sala.
enum RoomStatus { waiting, playing, finished }

String roomStatusName(RoomStatus status) {
  switch (status) {
    case RoomStatus.waiting:
      return 'waiting';
    case RoomStatus.playing:
      return 'playing';
    case RoomStatus.finished:
      return 'finished';
  }
}

RoomStatus roomStatusFromName(String name) {
  switch (name) {
    case 'playing':
      return RoomStatus.playing;
    case 'finished':
      return RoomStatus.finished;
    default:
      return RoomStatus.waiting;
  }
}

/// Un jugador dentro de una sala. Su lugar (color) queda guardado,
/// así puede salir y volver a entrar con el código.
class RoomPlayer {
  const RoomPlayer({
    required this.uid,
    required this.name,
    this.photoUrl,
    required this.color,
    this.isHost = false,
  });

  final String uid;
  final String name;
  final String? photoUrl;
  final PlayerColor color;
  final bool isHost;

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'photoUrl': photoUrl,
        'color': color.name,
        'isHost': isHost,
      };

  factory RoomPlayer.fromMap(Map<String, dynamic> map) {
    var color = PlayerColor.red;
    final rawColor = map['color'] as String?;
    if (rawColor != null) {
      for (final c in PlayerColor.values) {
        if (c.name == rawColor) color = c;
      }
    }
    return RoomPlayer(
      uid: map['uid'] as String,
      name: map['name'] as String? ?? 'Jugador',
      photoUrl: map['photoUrl'] as String?,
      color: color,
      isHost: map['isHost'] as bool? ?? false,
    );
  }
}

/// Estado completo de la partida, tal cual lo guarda el motor.
class GameStateData {
  const GameStateData({
    required this.currentPlayerIndex,
    required this.pieces,
    this.die1,
    this.die2,
    this.remainingDice = const [],
    this.pendingBonus = 0,
    this.lastRollWasDouble = false,
    this.winnerIndex,
  });

  /// Progreso de cada ficha: pieces[jugador][ficha] (-1 cárcel,
  /// 0..50 circuito, 51..57 escalera, 58 libre).
  final List<List<int>> pieces;
  final int currentPlayerIndex;
  final int? die1;
  final int? die2;
  final List<int> remainingDice;
  final int pendingBonus;
  final bool lastRollWasDouble;
  final int? winnerIndex;

  factory GameStateData.fromGame(PoleanaGame game) {
    return GameStateData(
      currentPlayerIndex: game.currentPlayerIndex,
      pieces: [
        for (final player in game.players)
          [for (final piece in player.pieces) piece.progress],
      ],
      die1: game.die1,
      die2: game.die2,
      remainingDice: List.of(game.remainingDice),
      pendingBonus: game.pendingBonus,
      lastRollWasDouble: game.lastRollWasDouble,
      winnerIndex: game.winnerIndex,
    );
  }

  Map<String, dynamic> toMap() => {
        'currentPlayerIndex': currentPlayerIndex,
        'pieces': pieces,
        'die1': die1,
        'die2': die2,
        'remainingDice': remainingDice,
        'pendingBonus': pendingBonus,
        'lastRollWasDouble': lastRollWasDouble,
        'winnerIndex': winnerIndex,
      };

  factory GameStateData.fromMap(Map<String, dynamic> map) {
    final rawPieces = map['pieces'] as List;
    return GameStateData(
      currentPlayerIndex: map['currentPlayerIndex'] as int? ?? 0,
      pieces: [
        for (final row in rawPieces)
          (row as List).map((v) => (v as num).toInt()).toList(),
      ],
      die1: (map['die1'] as num?)?.toInt(),
      die2: (map['die2'] as num?)?.toInt(),
      remainingDice: [
        for (final v in (map['remainingDice'] as List? ?? []))
          (v as num).toInt(),
      ],
      pendingBonus: (map['pendingBonus'] as num?)?.toInt() ?? 0,
      lastRollWasDouble: map['lastRollWasDouble'] as bool? ?? false,
      winnerIndex: (map['winnerIndex'] as num?)?.toInt(),
    );
  }

  /// Reconstruye un motor desde este estado, sin cambiar reglas:
  /// solo se copian los campos públicos del motor.
  PoleanaGame restoreGame(List<PlayerConfig> configs) {
    final game = PoleanaGame(configs: configs);
    game.currentPlayerIndex = currentPlayerIndex;
    game.die1 = die1;
    game.die2 = die2;
    game.remainingDice = List.of(remainingDice);
    game.pendingBonus = pendingBonus;
    game.lastRollWasDouble = lastRollWasDouble;
    game.winnerIndex = winnerIndex;
    for (var i = 0; i < pieces.length && i < game.players.length; i++) {
      for (var j = 0;
          j < pieces[i].length && j < game.players[i].pieces.length;
          j++) {
        game.players[i].pieces[j].progress = pieces[i][j];
      }
    }
    return game;
  }

  @override
  bool operator ==(Object other) {
    if (other is! GameStateData) return false;
    if (currentPlayerIndex != other.currentPlayerIndex ||
        die1 != other.die1 ||
        die2 != other.die2 ||
        pendingBonus != other.pendingBonus ||
        lastRollWasDouble != other.lastRollWasDouble ||
        winnerIndex != other.winnerIndex ||
        remainingDice.length != other.remainingDice.length ||
        pieces.length != other.pieces.length) {
      return false;
    }
    for (var i = 0; i < remainingDice.length; i++) {
      if (remainingDice[i] != other.remainingDice[i]) return false;
    }
    for (var i = 0; i < pieces.length; i++) {
      if (pieces[i].length != other.pieces[i].length) return false;
      for (var j = 0; j < pieces[i].length; j++) {
        if (pieces[i][j] != other.pieces[i][j]) return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
        currentPlayerIndex,
        die1,
        die2,
        pendingBonus,
        lastRollWasDouble,
        winnerIndex,
        Object.hashAll(remainingDice),
        Object.hashAll(pieces.map(Object.hashAll)),
      );
}

/// Tipo de acción que produjo un estado nuevo.
enum GameActionType { start, roll, move, pass }

String gameActionTypeName(GameActionType type) {
  switch (type) {
    case GameActionType.start:
      return 'start';
    case GameActionType.roll:
      return 'roll';
    case GameActionType.move:
      return 'move';
    case GameActionType.pass:
      return 'pass';
  }
}

GameActionType gameActionTypeFromName(String name) {
  switch (name) {
    case 'roll':
      return GameActionType.roll;
    case 'move':
      return GameActionType.move;
    case 'pass':
      return GameActionType.pass;
    default:
      return GameActionType.start;
  }
}

/// La acción que produjo el estado guardado. Sirve para validar
/// que la jugada remota es legal según las reglas de la casa.
class GameAction {
  const GameAction({
    required this.type,
    required this.playerIndex,
    this.die1,
    this.die2,
    this.moveKind,
    this.pieceIds = const [],
    this.steps = 0,
    this.targetProgress = -1,
    this.capturedPlayerIndex,
    this.capturedPieceId,
  });

  final GameActionType type;
  final int playerIndex;
  final int? die1;
  final int? die2;
  final MoveKind? moveKind;
  final List<int> pieceIds;
  final int steps;
  final int targetProgress;
  final int? capturedPlayerIndex;
  final int? capturedPieceId;

  Map<String, dynamic> toMap() => {
        'type': gameActionTypeName(type),
        'playerIndex': playerIndex,
        'die1': die1,
        'die2': die2,
        'moveKind': moveKind?.name,
        'pieceIds': pieceIds,
        'steps': steps,
        'targetProgress': targetProgress,
        'capturedPlayerIndex': capturedPlayerIndex,
        'capturedPieceId': capturedPieceId,
      };

  factory GameAction.fromMap(Map<String, dynamic> map) {
    MoveKind? kind;
    final rawKind = map['moveKind'] as String?;
    if (rawKind != null) {
      for (final k in MoveKind.values) {
        if (k.name == rawKind) kind = k;
      }
    }
    return GameAction(
      type: gameActionTypeFromName(map['type'] as String? ?? 'start'),
      playerIndex: (map['playerIndex'] as num?)?.toInt() ?? 0,
      die1: (map['die1'] as num?)?.toInt(),
      die2: (map['die2'] as num?)?.toInt(),
      moveKind: kind,
      pieceIds: [
        for (final v in (map['pieceIds'] as List? ?? []))
          (v as num).toInt(),
      ],
      steps: (map['steps'] as num?)?.toInt() ?? 0,
      targetProgress: (map['targetProgress'] as num?)?.toInt() ?? -1,
      capturedPlayerIndex:
          (map['capturedPlayerIndex'] as num?)?.toInt(),
      capturedPieceId: (map['capturedPieceId'] as num?)?.toInt(),
    );
  }
}

/// Estado completo de una sala privada.
class RoomState {
  const RoomState({
    required this.code,
    required this.status,
    required this.hostUid,
    required this.maxPlayers,
    required this.players,
    this.game,
    this.lastAction,
    this.log = const [],
    required this.version,
    required this.updatedAtMillis,
  });

  final String code;
  final RoomStatus status;
  final String hostUid;
  final int maxPlayers;
  final List<RoomPlayer> players;
  final GameStateData? game;
  final GameAction? lastAction;
  final List<String> log;

  /// Se incrementa en cada escritura: sirve para detectar
  /// escrituras con estado viejo (optimistic concurrency).
  final int version;
  final int updatedAtMillis;

  bool get isFull => players.length >= maxPlayers;

  /// Configs del motor, en el orden de los jugadores de la sala.
  List<PlayerConfig> get playerConfigs => [
        for (final p in players)
          PlayerConfig(name: p.name, color: p.color),
      ];

  int? playerIndexFor(String uid) {
    for (var i = 0; i < players.length; i++) {
      if (players[i].uid == uid) return i;
    }
    return null;
  }

  RoomState copyWith({
    RoomStatus? status,
    List<RoomPlayer>? players,
    GameStateData? game,
    GameAction? lastAction,
    List<String>? log,
    int? version,
    int? updatedAtMillis,
  }) {
    return RoomState(
      code: code,
      status: status ?? this.status,
      hostUid: hostUid,
      maxPlayers: maxPlayers,
      players: players ?? this.players,
      game: game ?? this.game,
      lastAction: lastAction ?? this.lastAction,
      log: log ?? this.log,
      version: version ?? this.version,
      updatedAtMillis: updatedAtMillis ?? this.updatedAtMillis,
    );
  }

  Map<String, dynamic> toMap() => {
        'code': code,
        'status': roomStatusName(status),
        'hostUid': hostUid,
        'maxPlayers': maxPlayers,
        'players': [for (final p in players) p.toMap()],
        'game': game?.toMap(),
        'lastAction': lastAction?.toMap(),
        'log': log,
        'version': version,
        'updatedAtMillis': updatedAtMillis,
      };

  factory RoomState.fromMap(String code, Map<String, dynamic> map) {
    return RoomState(
      code: code,
      status: roomStatusFromName(map['status'] as String? ?? 'waiting'),
      hostUid: map['hostUid'] as String? ?? '',
      maxPlayers: (map['maxPlayers'] as num?)?.toInt() ?? 4,
      players: [
        for (final p in (map['players'] as List? ?? []))
          RoomPlayer.fromMap(p as Map<String, dynamic>),
      ],
      game: map['game'] == null
          ? null
          : GameStateData.fromMap(map['game'] as Map<String, dynamic>),
      lastAction: map['lastAction'] == null
          ? null
          : GameAction.fromMap(map['lastAction'] as Map<String, dynamic>),
      log: [
        for (final e in (map['log'] as List? ?? [])) e as String,
      ],
      version: (map['version'] as num?)?.toInt() ?? 1,
      updatedAtMillis: (map['updatedAtMillis'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Valida que [next] se pueda obtener desde [prev] aplicando la
/// acción guardada en [next], usando el motor con las reglas de la
/// casa. Una jugada remota que no sea legal (o un estado alterado)
/// devuelve false. Requiere que [next] sea justo la siguiente
/// versión (sin saltos).
bool validateTransition(RoomState prev, RoomState next) {
  if (prev.code != next.code) return false;
  if (next.version != prev.version + 1) return false;
  if (next.lastAction == null) return false;
  final action = next.lastAction!;

  // Inicio de partida: el estado debe ser el de un juego nuevo.
  if (prev.status == RoomStatus.waiting &&
      action.type == GameActionType.start) {
    if (next.status != RoomStatus.playing || next.game == null) {
      return false;
    }
    final fresh = GameStateData.fromGame(
      PoleanaGame(configs: next.playerConfigs),
    );
    return fresh == next.game;
  }

  if (prev.game == null || next.game == null) return false;
  if (prev.status != RoomStatus.playing ||
      next.status == RoomStatus.waiting) {
    return false;
  }

  final game = prev.game!.restoreGame(prev.playerConfigs);
  if (game.currentPlayerIndex != action.playerIndex) return false;
  try {
    switch (action.type) {
      case GameActionType.roll:
        if (!game.canRoll) return false;
        if (action.die1 == null || action.die2 == null) return false;
        game.rollDice(d1: action.die1, d2: action.die2);
      case GameActionType.move:
        final move = Move(
          pieceIds: action.pieceIds,
          kind: action.moveKind ?? MoveKind.move,
          steps: action.steps,
          targetProgress: action.targetProgress,
          capturedPlayerIndex: action.capturedPlayerIndex,
          capturedPieceId: action.capturedPieceId,
        );
        // applyMove lanza StateError si la jugada no es legal.
        game.applyMove(move);
      case GameActionType.pass:
        game.passTurn();
      case GameActionType.start:
        return false;
    }
  } catch (_) {
    return false;
  }
  return GameStateData.fromGame(game) == next.game;
}
