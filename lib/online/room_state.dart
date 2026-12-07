// Estado de una sala privada y de la partida, serializable a Firestore.
//
// Este archivo es Dart puro: no importa nada de Firebase, así se
// puede probar sin red. La partida en línea se sincroniza guardando
// el estado completo del juego (progreso de cada ficha, dados,
// turno, bonus) después de cada acción. Cada cliente reconstruye
// su motor local desde ese estado, así todas las jugadas pasan
// por las mismas reglas (Reglamento v3.3, ver validateTransition).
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
    this.policeEnabled = false,
    this.errorCounts = const [],
    this.disqualified = const [],
    this.drawPending = false,
    this.drawRounds = const [],
    this.drawContenders = const [],
    this.drawWinnerIndex,
  });

  /// Progreso de cada ficha: pieces[jugador][ficha] (-1 cárcel,
  /// 0..54 perímetro, 55..60 recta final, 61 meta, 100+ desvío
  /// por inmunidad).
  final List<List<int>> pieces;
  final int currentPlayerIndex;
  final int? die1;
  final int? die2;
  final List<int> remainingDice;
  final int pendingBonus;
  final bool lastRollWasDouble;
  final int? winnerIndex;

  /// Policías (O1) habilitadas en la partida.
  final bool policeEnabled;

  /// Errores acumulados por jugador (5 = descalificación).
  final List<int> errorCounts;

  /// Jugadores descalificados por 5 errores.
  final List<bool> disqualified;

  /// Sorteo inicial (v3.3): true hasta que alguien lo gana.
  final bool drawPending;

  /// Rondas del sorteo: cada ronda es jugador -> [dado1, dado2].
  final List<Map<int, List<int>>> drawRounds;

  /// Jugadores que siguen empatados en el sorteo.
  final List<int> drawContenders;

  /// Ganador del sorteo (null hasta que termina).
  final int? drawWinnerIndex;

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
      policeEnabled: game.policeEnabled,
      errorCounts: [for (final p in game.players) p.errors],
      disqualified: [for (final p in game.players) p.disqualified],
      drawPending: game.drawPending,
      drawRounds: [
        for (final round in game.drawRounds) Map<int, List<int>>.from(round),
      ],
      drawContenders: game.drawContenders.toList()..sort(),
      drawWinnerIndex: game.drawWinnerIndex,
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
        'policeEnabled': policeEnabled,
        'errorCounts': errorCounts,
        'disqualified': disqualified,
        'drawPending': drawPending,
        'drawRounds': [
          for (final round in drawRounds)
            {for (final e in round.entries) e.key.toString(): e.value},
        ],
        'drawContenders': drawContenders,
        'drawWinnerIndex': drawWinnerIndex,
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
      policeEnabled: map['policeEnabled'] as bool? ?? false,
      errorCounts: [
        for (final v in (map['errorCounts'] as List? ?? []))
          (v as num).toInt(),
      ],
      disqualified: [
        for (final v in (map['disqualified'] as List? ?? [])) v as bool,
      ],
      drawPending: map['drawPending'] as bool? ?? false,
      drawRounds: [
        for (final rawRound in (map['drawRounds'] as List? ?? []))
          {
            for (final e in (rawRound as Map).entries)
              int.parse(e.key as String):
                  (e.value as List).map((v) => (v as num).toInt()).toList(),
          },
      ],
      drawContenders: [
        for (final v in (map['drawContenders'] as List? ?? []))
          (v as num).toInt(),
      ],
      drawWinnerIndex: (map['drawWinnerIndex'] as num?)?.toInt(),
    );
  }

  /// Reconstruye un motor desde este estado, sin cambiar reglas:
  /// solo se copian los campos públicos del motor.
  PoleanaGame restoreGame(List<PlayerConfig> configs) {
    final players = [
      for (final c in configs)
        Player(name: c.name, color: c.color, isCpu: c.isCpu),
    ];
    final game = PoleanaGame.fromState(
      players: players,
      currentPlayerIndex: currentPlayerIndex,
      remainingDice: remainingDice,
      pendingBonus: pendingBonus,
      winnerIndex: winnerIndex,
      lastDie1: die1,
      lastDie2: die2,
      lastRollWasDouble: lastRollWasDouble,
      policeEnabled: policeEnabled,
      errorCounts: errorCounts,
      disqualified: disqualified,
      drawPending: drawPending,
      drawRounds: drawRounds,
      drawContenders: drawContenders.toSet(),
      drawWinnerIndex: drawWinnerIndex,
    );
    for (var i = 0; i < pieces.length && i < game.players.length; i++) {
      for (var j = 0;
          j < pieces[i].length && j < game.players[i].pieces.length;
          j++) {
        game.players[i].pieces[j].progress = pieces[i][j];
      }
    }
    return game;
  }

  /// True si este estado es un inicio de partida válido tras el sorteo
  /// (v3.3): todas las fichas en la cárcel, sin dados ni bonus, y con
  /// un sorteo completo y coherente cuyo ganador lleva el turno.
  bool isValidFreshPostDraw(int playerCount) {
    if (drawPending) return false;
    if (drawWinnerIndex == null) return false;
    if (currentPlayerIndex != drawWinnerIndex) return false;
    if (drawRounds.isEmpty) return false;
    if (die1 != null || die2 != null || remainingDice.isNotEmpty) {
      return false;
    }
    if (pendingBonus != 0 || winnerIndex != null) return false;
    if (errorCounts.any((e) => e != 0) ||
        disqualified.any((d) => d)) {
      return false;
    }
    if (drawContenders.length != 1 ||
        drawContenders.first != drawWinnerIndex) {
      return false;
    }
    for (final row in pieces) {
      if (row.any((p) => p != -1)) return false;
    }
    var contenders = {for (var i = 0; i < playerCount; i++) i};
    for (var r = 0; r < drawRounds.length; r++) {
      final round = drawRounds[r];
      if (round.length != contenders.length) return false;
      for (final i in contenders) {
        final dice = round[i];
        if (dice == null || dice.length != 2) return false;
        if (dice[0] < 1 || dice[0] > 6 || dice[1] < 1 || dice[1] > 6) {
          return false;
        }
      }
      var best = -1;
      final tied = <int>{};
      for (final e in round.entries) {
        final total = e.value[0] + e.value[1];
        if (total > best) {
          best = total;
          tied
            ..clear()
            ..add(e.key);
        } else if (total == best) {
          tied.add(e.key);
        }
      }
      if (r == drawRounds.length - 1) {
        if (tied.length != 1 || tied.first != drawWinnerIndex) {
          return false;
        }
      } else {
        if (tied.length < 2) return false;
        contenders = tied;
      }
    }
    return true;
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
        policeEnabled != other.policeEnabled ||
        drawPending != other.drawPending ||
        drawWinnerIndex != other.drawWinnerIndex ||
        remainingDice.length != other.remainingDice.length ||
        pieces.length != other.pieces.length ||
        errorCounts.length != other.errorCounts.length ||
        disqualified.length != other.disqualified.length ||
        drawRounds.length != other.drawRounds.length ||
        drawContenders.length != other.drawContenders.length) {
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
    for (var i = 0; i < errorCounts.length; i++) {
      if (errorCounts[i] != other.errorCounts[i]) return false;
    }
    for (var i = 0; i < disqualified.length; i++) {
      if (disqualified[i] != other.disqualified[i]) return false;
    }
    for (var i = 0; i < drawContenders.length; i++) {
      if (drawContenders[i] != other.drawContenders[i]) return false;
    }
    for (var r = 0; r < drawRounds.length; r++) {
      final a = drawRounds[r];
      final b = other.drawRounds[r];
      if (a.length != b.length) return false;
      for (final e in a.entries) {
        final otherDice = b[e.key];
        if (otherDice == null ||
            otherDice.length != e.value.length ||
            otherDice[0] != e.value[0] ||
            otherDice[1] != e.value[1]) {
          return false;
        }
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
        policeEnabled,
        drawPending,
        drawWinnerIndex,
        Object.hashAll(remainingDice),
        Object.hashAll(pieces.map(Object.hashAll)),
        Object.hashAll(errorCounts),
        Object.hashAll(disqualified),
        Object.hashAll(drawContenders),
        Object.hashAll(drawRounds.map(
            (r) => Object.hashAll(r.entries.map((e) => Object.hash(
                e.key, e.value[0], e.value[1]))))),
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
/// acción guardada en [next], usando el motor con el Reglamento v3.3.
/// Una jugada remota que no sea legal (o un estado alterado)
/// devuelve false. Requiere que [next] sea justo la siguiente
/// versión (sin saltos).
bool validateTransition(RoomState prev, RoomState next) {
  if (prev.code != next.code) return false;
  if (next.version != prev.version + 1) return false;
  if (next.lastAction == null) return false;
  final action = next.lastAction!;

  // Inicio de partida: el estado debe ser un inicio válido tras el
  // sorteo (v3.3): fichas en la cárcel y sorteo completo y coherente.
  if (prev.status == RoomStatus.waiting &&
      action.type == GameActionType.start) {
    if (next.status != RoomStatus.playing || next.game == null) {
      return false;
    }
    return next.game!.isValidFreshPostDraw(next.players.length);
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
