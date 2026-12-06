// Motor puro de Poleana (sin Flutter).
//
// Reglas de la casa v1 — ver pantalla "Cómo se juega" en la app.
// Resumen:
// * 4 fichas por jugador, 2 dados, 2 a 4 jugadores.
// * Tablero real: circuito de 60 casillas (15 por lado: 9, 10-14,
//   salida, 1-3, 4-8). Salidas: Rojo 0 (abajo), Azul 15 (derecha),
//   Verde 30 (arriba), Amarillo 45 (izquierda), en sentido antihorario.
//   Tras la vuelta (esquina 9 propia = progreso 54) se sube la escalera
//   en zigzag de 7 y la zona segura blanca de 7 hasta la meta (hueco
//   central) con número exacto.
// * Progreso: -1 cárcel, 0 casilla de salida, 1..54 circuito,
//   55..61 escalera, 62..68 zona segura, 69 meta (libre).
// * Salir: suma 6 -> casilla 0; 6 y 3 -> casilla 3; doble 6 ->
//   1 ficha a casilla 6 o 2 fichas en torre a casilla 0.
// * Dobles: turno extra. Mover: una ficha la suma o dos fichas
//   un dado cada una. Comer exacto en casilla no segura devuelve
//   la ficha rival a la cárcel y da +10 con una sola ficha.
// * Seguras: casilla 0 (salida) y 3 de cada jugador y las 4
//   esquinas 9 del circuito (9, 24, 39, 54).
// * Torre (2 fichas del mismo jugador en la misma casilla):
//   no se puede comer y ningún rival puede pasar por ella.
// * Gana quien saca primero sus 4 fichas.
// * Simplificaciones v1: sin policías en partidas de 2-3
//   jugadores y sin puente.
import 'dart:math';

enum PlayerColor { red, blue, green, yellow }

extension PlayerColorInfo on PlayerColor {
  String get label {
    switch (this) {
      case PlayerColor.red:
        return 'Rojo';
      case PlayerColor.blue:
        return 'Azul';
      case PlayerColor.green:
        return 'Verde';
      case PlayerColor.yellow:
        return 'Amarillo';
    }
  }

  int get startOffset {
    switch (this) {
      case PlayerColor.red:
        return 0;
      case PlayerColor.blue:
        return 15;
      case PlayerColor.green:
        return 30;
      case PlayerColor.yellow:
        return 45;
    }
  }
}

class Piece {
  Piece({required this.id, required this.playerIndex, this.progress = -1});

  final int id;
  final int playerIndex;

  /// -1 cárcel, 0..54 circuito, 55..68 escalera y zona segura, 69 libre.
  int progress;

  bool get inJail => progress == -1;
  bool get isFree => progress == PoleanaGame.finishProgress;
  bool get inLadder =>
      progress >= PoleanaGame.homeStart && progress < PoleanaGame.finishProgress;
  bool get onCircuit =>
      progress >= 0 && progress <= PoleanaGame.lastCircuitProgress;
}

class Player {
  Player({
    required this.name,
    required this.color,
    required this.isCpu,
    required this.playerIndex,
  }) : pieces = List.generate(
          4,
          (i) => Piece(id: i, playerIndex: playerIndex),
        );

  final String name;
  final PlayerColor color;
  final bool isCpu;
  final int playerIndex;
  final List<Piece> pieces;

  bool get hasWon => pieces.every((p) => p.isFree);
  int get freeCount => pieces.where((p) => p.isFree).length;
  int get jailCount => pieces.where((p) => p.inJail).length;
}

class PlayerConfig {
  const PlayerConfig({
    required this.name,
    required this.color,
    this.isCpu = false,
  });

  final String name;
  final PlayerColor color;
  final bool isCpu;
}

enum MoveKind { exitStart, exitThree, exitSix, exitTower, move, bonus }

class Move {
  const Move({
    required this.pieceIds,
    required this.kind,
    required this.steps,
    required this.targetProgress,
    this.capturedPlayerIndex,
    this.capturedPieceId,
    this.captureConsumesBothDice = false,
  });

  /// 1 ficha, o 2 en torre / salida en torre.
  final List<int> pieceIds;
  final MoveKind kind;
  final int steps;
  final int targetProgress;
  final int? capturedPlayerIndex;
  final int? capturedPieceId;
  /// El golpe solo genera premio si la captura consumió ambos dados.
  final bool captureConsumesBothDice;

  bool get isCapture => capturedPieceId != null;

  String get label {
    switch (kind) {
      case MoveKind.exitStart:
        return 'Salir a la casilla 0';
      case MoveKind.exitThree:
        return 'Salir directo a la casilla 3';
      case MoveKind.exitSix:
        return 'Salir a la casilla 6';
      case MoveKind.exitTower:
        return 'Salir 2 fichas en torre a la casilla 0';
      case MoveKind.bonus:
        return 'Bonus +10';
      case MoveKind.move:
        return 'Mover $steps';
    }
  }

  @override
  bool operator ==(Object other) =>
      other is Move &&
      kind == other.kind &&
      steps == other.steps &&
      targetProgress == other.targetProgress &&
      pieceIds.length == other.pieceIds.length &&
      pieceIds.every((id) => other.pieceIds.contains(id)) &&
      captureConsumesBothDice == other.captureConsumesBothDice;

  @override
  int get hashCode => Object.hash(kind, steps, targetProgress, pieceIds, captureConsumesBothDice);
}

class PoleanaGame {
  PoleanaGame({required List<PlayerConfig> configs, Random? random})
      : assert(configs.length >= 2 && configs.length <= 4),
        random = random ?? Random(),
        players = [
          for (var i = 0; i < configs.length; i++)
            Player(
              name: configs[i].name,
              color: configs[i].color,
              isCpu: configs[i].isCpu,
              playerIndex: i,
            ),
        ];

  static const int circuitSize = 60;
  static const int lastCircuitProgress = 54;
  static const int homeStart = 55;
  static const int stairsSize = 7;
  static const int safeRowSize = 7;
  static const int finishProgress = 69;
  static const int captureBonus = 10;

  /// Casillas seguras del circuito (índices 0..55).
  static const Set<int> safeCircuitCells = {
    0, 3, 9, 15, 18, 24, 30, 33, 39, 45, 48, 54,
  };

  final Random random;
  final List<Player> players;

  int currentPlayerIndex = 0;
  int? die1;
  int? die2;
  List<int> remainingDice = [];
  int pendingBonus = 0;
  bool lastRollWasDouble = false;
  int? winnerIndex;

  Player get currentPlayer => players[currentPlayerIndex];
  bool get isGameOver => winnerIndex != null;
  bool get canRoll =>
      !isGameOver && remainingDice.isEmpty && pendingBonus == 0;
  bool get needsBonusMove => pendingBonus > 0;

  int circuitIndexFor(Player player, int progress) {
    assert(progress >= 0 && progress <= lastCircuitProgress);
    return (player.color.startOffset + progress) % circuitSize;
  }

  bool isSafeCircuit(int circuitIndex) =>
      safeCircuitCells.contains(circuitIndex);

  bool isSafeProgress(Player player, int progress) {
    if (progress < 0 || progress > lastCircuitProgress) return false;
    return isSafeCircuit(circuitIndexFor(player, progress));
  }

  /// Fichas de [player] con ese progreso (1 o 2 si hay torre).
  List<Piece> piecesAt(Player player, int progress) =>
      player.pieces.where((p) => p.progress == progress).toList();

  /// Grupo (ficha sola o torre) al que pertenece [piece].
  List<Piece> groupOf(Piece piece) {
    if (piece.inJail || piece.isFree) return [piece];
    final group = piecesAt(players[piece.playerIndex], piece.progress);
    // Una torre válida contiene exactamente dos fichas. Si una partida
    // antigua o un estado corrupto dejó 3+ juntas, jamás moverlas como
    // una sola unidad: cada ficha queda seleccionable individualmente
    // para poder deshacer el apilamiento ilegal.
    if (group.length > 2) return [piece];
    return group;
  }

  bool isTower(Piece piece) => groupOf(piece).length == 2;

  List<Piece> _rivalsAtCircuit(int circuitIndex) {
    final out = <Piece>[];
    for (final p in players) {
      if (p.playerIndex == currentPlayerIndex) continue;
      for (final piece in p.pieces) {
        if (piece.onCircuit &&
            circuitIndexFor(p, piece.progress) == circuitIndex) {
          out.add(piece);
        }
      }
    }
    return out;
  }

  /// ¿Hay una torre rival en esa casilla del circuito?
  bool _rivalTowerAtCircuit(int circuitIndex) {
    final rivals = _rivalsAtCircuit(circuitIndex);
    final byPlayer = <int, int>{};
    for (final r in rivals) {
      byPlayer[r.playerIndex] = (byPlayer[r.playerIndex] ?? 0) + 1;
    }
    return byPlayer.values.any((n) => n >= 2);
  }

  /// ¿El camino de [from] avanzando [steps] cruza una torre rival?
  bool _pathBlockedByTower(Player player, int from, int steps) {
    for (var i = 1; i < steps; i++) {
      final intermediate = from + i;
      if (intermediate >= 0 && intermediate <= lastCircuitProgress) {
        if (_rivalTowerAtCircuit(circuitIndexFor(player, intermediate))) {
          return true;
        }
      }
    }
    return false;
  }

  /// Devuelve la ficha rival que sería comida al caer en
  /// [targetProgress], o null si no hay captura.
  Piece? _captureAt(Player player, int targetProgress) {
    if (targetProgress < 0 || targetProgress > lastCircuitProgress) {
      return null;
    }
    if (isSafeProgress(player, targetProgress)) return null;
    final circuit = circuitIndexFor(player, targetProgress);
    final rivals = _rivalsAtCircuit(circuit);
    if (rivals.isEmpty) return null;
    // Una torre rival nunca se puede comer; si hay torre, el
    // movimiento ya es ilegal y no llega aquí.
    if (rivals.length >= 2) return null;
    return rivals.first;
  }

  bool _destinationOk(Player player, int targetProgress) {
    if (targetProgress > finishProgress) return false;
    if (targetProgress == finishProgress) return true; // Libres: caben las 4.
    if (targetProgress >= homeStart) {
      // Escalera / zona segura propia: no puede haber ya 2 fichas propias.
      return piecesAt(player, targetProgress).length < 2;
    }
    if (targetProgress < 0) return false;
    final circuit = circuitIndexFor(player, targetProgress);
    if (_rivalTowerAtCircuit(circuit)) return false;
    if (piecesAt(player, targetProgress).length >= 2) return false;
    return true;
  }

  /// Jugadas legales para el jugador en turno.
  List<Move> legalMoves() {
    if (isGameOver) return [];
    final player = currentPlayer;

    // Bonus +10 pendiente: se resuelve antes de aplicar la restricción
    // de salida de cárcel al lanzamiento original. El premio es una acción
    // independiente y puede jugarse aunque queden otras fichas encarceladas.
    if (pendingBonus > 0) {
      final bonus = _normalMoves(player, [pendingBonus], MoveKind.bonus);
      if (bonus.isNotEmpty) return bonus;
      // Sin jugada de bonus posible: se pierde el bonus.
      pendingBonus = 0;
    }

    // Prioridad: SACAR -> PEGAR -> MOVER.
    // Si la tirada completa permite una salida legal, esa salida va primero
    // y consume la combinación correspondiente. Si no hay salida posible,
    // las fichas que ya están en el tablero sí pueden usar los dados:
    // primero se buscarán capturas y después movimientos normales.
    final jailed = player.pieces.where((p) => p.inJail).toList();
    if (jailed.isNotEmpty && remainingDice.length == 2) {
      final d1 = remainingDice[0];
      final d2 = remainingDice[1];
      final exits = <Move>[];
      if (d1 + d2 == 6 && _destinationOk(player, 0)) {
        exits.add(Move(
          pieceIds: [jailed.first.id],
          kind: MoveKind.exitStart,
          steps: 0,
          targetProgress: 0,
        ));
      }
      if (((d1 == 6 && d2 == 3) || (d1 == 3 && d2 == 6)) &&
          _destinationOk(player, 3)) {
        exits.add(Move(
          pieceIds: [jailed.first.id],
          kind: MoveKind.exitThree,
          steps: 0,
          targetProgress: 3,
        ));
      }
      if (d1 == 6 && d2 == 6) {
        if (_destinationOk(player, 6)) {
          final captured = _captureAt(player, 6);
          exits.add(Move(
            pieceIds: [jailed.first.id],
            kind: MoveKind.exitSix,
            steps: 0,
            targetProgress: 6,
            capturedPlayerIndex: captured?.playerIndex,
            capturedPieceId: captured?.id,
            captureConsumesBothDice: captured != null,
          ));
        }
        // La salida en torre ocupa exactamente dos espacios: nunca
        // se permite añadir dos fichas sobre otra ficha en la casilla 0.
        if (jailed.length >= 2 && piecesAt(player, 0).isEmpty) {
          exits.add(Move(
            pieceIds: [jailed[0].id, jailed[1].id],
            kind: MoveKind.exitTower,
            steps: 0,
            targetProgress: 0,
          ));
        }
      }
      if (exits.isNotEmpty) return exits;
    }

    if (remainingDice.isEmpty) return [];

    final moves = <Move>[];

    // --- Salidas de la cárcel (consumen los dos dados) ---
    if (remainingDice.length == 2) {
      final d1 = remainingDice[0];
      final d2 = remainingDice[1];
      final jail = player.pieces.where((p) => p.inJail).toList();
      if (jail.isNotEmpty) {
        if (d1 + d2 == 6 && _destinationOk(player, 0)) {
          moves.add(Move(
            pieceIds: [jail.first.id],
            kind: MoveKind.exitStart,
            steps: 0,
            targetProgress: 0,
          ));
        }
        if ((d1 == 6 && d2 == 3 || d1 == 3 && d2 == 6) &&
            _destinationOk(player, 3)) {
          moves.add(Move(
            pieceIds: [jail.first.id],
            kind: MoveKind.exitThree,
            steps: 0,
            targetProgress: 3,
          ));
        }
        if (d1 == 6 && d2 == 6) {
          if (_destinationOk(player, 6)) {
            final captured = _captureAt(player, 6);
            moves.add(Move(
              pieceIds: [jail.first.id],
              kind: MoveKind.exitSix,
              steps: 0,
              targetProgress: 6,
              capturedPlayerIndex: captured?.playerIndex,
              capturedPieceId: captured?.id,
              captureConsumesBothDice: captured != null,
            ));
          }
          if (jail.length >= 2 && _destinationOk(player, 0)) {
            moves.add(Move(
              pieceIds: [jail[0].id, jail[1].id],
              kind: MoveKind.exitTower,
              steps: 0,
              targetProgress: 0,
            ));
          }
        }
      }
    }

    // --- Movimientos normales ---
    moves.addAll(_normalMoves(player, remainingDice, MoveKind.move));

    // Prioridad obligatoria: primero golpear, después salir y al final avanzar.
    final captures = moves.where((m) => m.isCapture).toList();
    if (captures.isNotEmpty) return captures;
    final exits = moves.where((m) =>
        m.kind == MoveKind.exitStart || m.kind == MoveKind.exitThree ||
        m.kind == MoveKind.exitSix || m.kind == MoveKind.exitTower).toList();
    if (exits.isNotEmpty) return exits;
    return moves.where((m) => m.kind == MoveKind.move).toList();
  }

  List<Move> _normalMoves(
      Player player, List<int> dice, MoveKind kind) {
    final moves = <Move>[];
    final seenGroups = <String>{};
    for (final piece in player.pieces) {
      if (piece.inJail || piece.isFree) continue;
      // Una torre se mueve junta: un solo grupo de jugadas.
      final group = groupOf(piece);
      // Una torre válida puede avanzar junta o desacoplarse moviendo
      // cualquiera de sus dos integrantes por separado.
      final candidateGroups = group.length == 2
          ? <List<Piece>>[group, [piece]]
          : <List<Piece>>[group];
      for (final candidate in candidateGroups) {
        final key = candidate.map((p) => p.id).toList()..sort();
        final keyText = key.join(',');
        if (!seenGroups.add(keyText)) continue;

        final stepsSet = <int>{...dice};
        if (kind == MoveKind.move && dice.length == 2) {
          stepsSet.add(dice[0] + dice[1]);
        }
        for (final steps in stepsSet.toList()..sort()) {
          final target = piece.progress + steps;
          if (target > finishProgress) continue;
          if (_pathBlockedByTower(player, piece.progress, steps)) continue;
          if (!_destinationOk(player, target)) continue;
          // Una torre de dos no puede aterrizar sobre otra ficha propia:
          // eso produciría una pila ilegal de tres.
          if (candidate.length == 2 &&
              target < finishProgress &&
              piecesAt(player, target).isNotEmpty) {
            continue;
          }
          final captured = _captureAt(player, target);
          moves.add(Move(
            pieceIds: candidate.map((p) => p.id).toList(),
            kind: kind,
            steps: steps,
            targetProgress: target,
            capturedPlayerIndex: captured?.playerIndex,
            capturedPieceId: captured?.id,
            captureConsumesBothDice: captured != null && kind == MoveKind.move &&
                dice.length == 2 && steps == dice[0] + dice[1],
          ));
        }
      }
    }
    return moves;
  }

  void rollDice({int? d1, int? d2}) {
    if (!canRoll) {
      throw StateError('No se puede tirar ahora');
    }
    die1 = d1 ?? random.nextInt(6) + 1;
    die2 = d2 ?? random.nextInt(6) + 1;
    remainingDice = [die1!, die2!];
    lastRollWasDouble = die1 == die2;
  }

  /// Aplica una jugada legal. Avanza el turno automáticamente
  /// cuando se agotan los dados y no queda bonus pendiente.
  void applyMove(Move move) {
    final legal = legalMoves();
    final match = legal.where((m) => m == move).toList();
    if (match.isEmpty) {
      throw StateError('Jugada no legal: ${move.label}');
    }
    final chosen = match.first;
    final player = currentPlayer;

    // Mover la ficha (o la torre completa).
    for (final id in chosen.pieceIds) {
      player.pieces[id].progress = chosen.targetProgress;
    }

    // Captura: la ficha rival vuelve a la cárcel y hay +10.
    if (chosen.isCapture) {
      final rival = players[chosen.capturedPlayerIndex!]
          .pieces[chosen.capturedPieceId!];
      rival.progress = -1;
      if (chosen.captureConsumesBothDice) pendingBonus = captureBonus;
    }

    // Consumir dados (el bonus no consume dados).
    if (chosen.kind == MoveKind.bonus) {
      pendingBonus = 0;
      // Una captura durante el avance de los 10 puntos no genera
      // otro premio: el bonus no consume los dados originales.
    } else if (chosen.kind == MoveKind.exitStart ||
        chosen.kind == MoveKind.exitThree ||
        chosen.kind == MoveKind.exitSix ||
        chosen.kind == MoveKind.exitTower) {
      remainingDice = [];
    } else {
      // Jugada normal: un dado, o la suma de los dos.
      if (remainingDice.length == 2 &&
          chosen.steps == remainingDice[0] + remainingDice[1]) {
        remainingDice = [];
      } else {
        remainingDice.remove(chosen.steps);
      }
    }

    // Victoria.
    if (player.hasWon) {
      winnerIndex = player.playerIndex;
      remainingDice = [];
      pendingBonus = 0;
      return;
    }

    // Si queda bonus pero no hay jugada de bonus, se pierde.
    if (pendingBonus > 0 && legalMoves().isEmpty) {
      pendingBonus = 0;
    }
    // Si no quedan jugadas con los dados restantes, pasa el turno.
    if (remainingDice.isEmpty && pendingBonus == 0) {
      _endTurn();
    } else if (pendingBonus == 0 && legalMoves().isEmpty) {
      remainingDice = [];
      _endTurn();
    }
  }

  /// Pasa el turno (cuando no hay jugada legal tras tirar).
  /// Con dobles, el mismo jugador vuelve a tirar.
  void passTurn() {
    if (isGameOver) return;
    remainingDice = [];
    pendingBonus = 0;
    _endTurn();
  }

  void _endTurn() {
    die1 = null;
    die2 = null;
    remainingDice = [];
    if (lastRollWasDouble) {
      // Turno extra: el mismo jugador vuelve a tirar.
      lastRollWasDouble = false;
      return;
    }
    currentPlayerIndex = (currentPlayerIndex + 1) % players.length;
  }

  // --- Utilidades para tests ---
  void setPieceProgressForTest(int playerIndex, int pieceId, int progress) {
    players[playerIndex].pieces[pieceId].progress = progress;
  }

  void setDiceForTest(int d1, int d2) {
    die1 = d1;
    die2 = d2;
    remainingDice = [d1, d2];
    lastRollWasDouble = d1 == d2;
  }

  void setCurrentPlayerForTest(int index) {
    currentPlayerIndex = index;
  }
}
