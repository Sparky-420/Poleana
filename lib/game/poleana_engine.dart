// Motor de Poleana — Reglamento v3.3 de juegopoleana.com.
//
// Modelo de posición (Reglamento v3.3):
//   - Perímetro: 60 casillas (15 por lado, numeradas 9...14, 0...8).
//     La ficha lleva su progreso 0..54 por el perímetro.
//   - Desvíos por inmunidad: 61..88 (7 por base, se toman en tu 14 y se
//     reincorporan en tu 4). Progreso interno: 100 + b*10 + s, donde b
//     es el desvío (0..2) y s el paso dentro (1..7).
//   - Rectas finales: 89..116 (Azul 89..95, Amarillo 96..102,
//     Rojo 103..109, Verde 110..116). Progreso interno 55..60.
//   - Metas: 95/102/109/116. Progreso interno 61.
//   - Zona segura = 61..116 (inmunidad + rectas + metas).
//   - Cárcel: progreso -1.
//
// Reglas implementadas (v3.3): salida obligatoria, captura obligatoria,
// jugar ambos dados, dobles que repiten solo con la tirada completa,
// +10 (solo o sumado a un dado, en cadena), topes, casilla segura
// (solo tu propia 0), zona segura bloqueada, meta exacta, errores y
// descalificación (5), sorteo inicial con dados, policías (O1,
// opcional, apagado por defecto) y soporte de reloj en el flujo.

import 'dart:math';

/// Circuito del perímetro (v3.3).
const int circuitSize = 60;

/// Progreso necesario para llegar a la meta (recta 55..60, meta 61).
const int finishProgress = 61;

/// Puntos que avanzas por tumbar una ficha (+10).
const int captureBonus = 10;

/// Número de errores que descalifican a un jugador.
const int maxErrors = 5;

/// Segundos de inactividad con una acción pendiente (reloj v3.3).
const int actionClockSeconds = 40;

/// Segundos para pasar cuando tras tirar no hay jugada legal (reloj v3.3).
const int passClockSeconds = 20;

/// Los cuatro colores de la página, en orden de turno.
enum PlayerColor { blue, yellow, red, green }

extension PlayerColorInfo on PlayerColor {
  /// Etiqueta del color, como en la página.
  String get label {
    switch (this) {
      case PlayerColor.blue:
        return 'Azul';
      case PlayerColor.yellow:
        return 'Amarillo';
      case PlayerColor.red:
        return 'Rojo';
      case PlayerColor.green:
        return 'Verde';
    }
  }

  /// Casilla 0 de salida en el perímetro (celda 0..59).
  int get startCell {
    switch (this) {
      case PlayerColor.blue:
        return 6;
      case PlayerColor.yellow:
        return 21;
      case PlayerColor.red:
        return 36;
      case PlayerColor.green:
        return 51;
    }
  }

  /// Casilla de policía (celda 3) en el perímetro.
  int get policeCell => (startCell + 3) % circuitSize;

  /// Primera casilla de su recta final (celda global 0-based: 89 = 88).
  int get straightBase {
    switch (this) {
      case PlayerColor.blue:
        return 88;
      case PlayerColor.yellow:
        return 95;
      case PlayerColor.red:
        return 102;
      case PlayerColor.green:
        return 109;
    }
  }

  /// Casilla de meta (celda global 0-based: 95 = 94).
  int get goalCell => straightBase + 6;

  /// Base de su desvío por inmunidad (celda global 0-based: 61 = 60).
  int get immunityBase {
    switch (this) {
      case PlayerColor.blue:
        return 60;
      case PlayerColor.yellow:
        return 67;
      case PlayerColor.red:
        return 74;
      case PlayerColor.green:
        return 81;
    }
  }
}

/// Una ficha de Poleana.
///
/// [progress] es el recorrido de la ficha:
/// - -1: en la cárcel.
/// - 0..54: perímetro (0 = tu casilla 0, 54 = tu casilla 9).
/// - 55..60: tu recta final (61 = meta).
/// - 100 + b*10 + s: desvío por inmunidad (b = 0..2, s = 1..7).
class Piece {
  Piece({required this.id, this.progress = -1});

  final int id;
  int progress;

  bool get inJail => progress == -1;
  bool get isFree => progress == finishProgress;
  bool get onCircuit => progress >= 0 && progress < 55;
  bool get inStraight => progress >= 55 && progress < finishProgress;
  bool get inDetour => progress >= 100;
  bool get inSafeZone => inStraight || inDetour;
}

/// Configuración de un jugador para crear una partida.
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

/// Un jugador de la partida.
class Player {
  Player({required this.name, required this.color, this.isCpu = false})
      : pieces = List.generate(4, (i) => Piece(id: i));

  final String name;
  final PlayerColor color;
  final bool isCpu;
  final List<Piece> pieces;

  /// Índice del jugador en la partida (lo asigna el motor).
  int playerIndex = 0;

  /// Errores acumulados (límite [maxErrors] = descalificación).
  int errors = 0;

  /// Jugador descalificado por 5 errores.
  bool disqualified = false;

  bool get hasWon => pieces.every((p) => p.isFree);

  /// Fichas que ya llegaron a la meta.
  int get freeCount => pieces.where((p) => p.isFree).length;
}

/// Tipos de jugada.
enum MoveKind {
  /// Salir de la cárcel a tu casilla 0 (suma 6, o un 6 de 6+6).
  exitStart,

  /// Salir de la cárcel directo a tu casilla 3 (6+3).
  exitThree,

  /// Mover una ficha con uno o dos dados.
  move,

  /// Jugar el +10 (solo o sumado a un dado).
  bonus,

  /// Policía: tumbar una rival sola con el valor de un dado (O1).
  police,
}

extension MoveKindLabel on MoveKind {
  String get label {
    switch (this) {
      case MoveKind.exitStart:
        return 'Salir a la casilla 0';
      case MoveKind.exitThree:
        return 'Salir directo a la casilla 3';
      case MoveKind.move:
        return 'Mover';
      case MoveKind.bonus:
        return 'Bonus +10';
      case MoveKind.police:
        return 'Policía';
    }
  }
}

/// Una jugada legal.
class Move {
  const Move({
    required this.pieceIds,
    required this.kind,
    required this.steps,
    required this.targetProgress,
    this.capturedPlayerIndex,
    this.capturedPieceId,
    this.routePath,
  });

  /// Fichas propias que se mueven (vacío en jugadas de policía).
  final List<int> pieceIds;

  final MoveKind kind;

  /// Pasos que avanza la ficha (o valor del dado en policía;
  /// 10 o 10 + dado en bonus).
  final int steps;

  /// Progreso destino de la ficha. En policía, la casilla global
  /// (1..116) de la rival tumbada.
  final int targetProgress;

  /// Rival tumbada por la jugada (si hay captura).
  final int? capturedPlayerIndex;
  final int? capturedPieceId;

  /// Recorrido exacto elegido, paso a paso; conserva la rama del desvío.
  final List<int>? routePath;

  bool get isCapture =>
      capturedPlayerIndex != null && capturedPieceId != null;

  String get label {
    switch (kind) {
      case MoveKind.exitStart:
        return 'Salir a la casilla 0';
      case MoveKind.exitThree:
        return 'Salir directo a la casilla 3';
      case MoveKind.move:
        return 'Mover $steps';
      case MoveKind.bonus:
        return steps > captureBonus
            ? 'Bonus +10 y dado ${steps - captureBonus}'
            : 'Bonus +10';
      case MoveKind.police:
        return 'Policía: tumbar con dado $steps';
    }
  }

  @override
  bool operator ==(Object other) {
    if (other is! Move) return false;
    if (kind != other.kind ||
        steps != other.steps ||
        targetProgress != other.targetProgress ||
        pieceIds.length != other.pieceIds.length ||
        capturedPlayerIndex != other.capturedPlayerIndex ||
        capturedPieceId != other.capturedPieceId ||
        (routePath?.length ?? 0) != (other.routePath?.length ?? 0)) {
      return false;
    }
    for (var i = 0; i < pieceIds.length; i++) {
      if (pieceIds[i] != other.pieceIds[i]) return false;
    }
    for (var i = 0; i < (routePath?.length ?? 0); i++) {
      if (routePath![i] != other.routePath![i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
        kind,
        steps,
        targetProgress,
        capturedPlayerIndex,
        capturedPieceId,
        Object.hashAll(pieceIds),
        Object.hashAll(routePath ?? const <int>[]),
      );
}

/// Resultado de caminar una ruta: los progresos visitados, uno por paso.
typedef WalkResult = List<int>;

/// Motor de la partida, Reglamento v3.3 de juegopoleana.com.
class PoleanaGame {
  PoleanaGame({
    required this.players,
    this.startPlayerIndex = 0,
    this.policeEnabled = false,
    this.rng,
  })  : currentPlayerIndex = startPlayerIndex,
        drawPending = true,
        drawContenders = players.asMap().keys.toSet() {
    if (players.isEmpty || players.length > 4) {
      throw ArgumentError('La partida necesita de 1 a 4 jugadores.');
    }
    for (var i = 0; i < players.length; i++) {
      players[i].playerIndex = i;
    }
  }

  /// Crea una partida desde una lista de configuraciones de jugador.
  factory PoleanaGame.fromConfigs(
    List<PlayerConfig> configs, {
    bool policeEnabled = false,
    Random? rng,
  }) {
    return PoleanaGame(
      players: configs
          .map((c) => Player(name: c.name, color: c.color, isCpu: c.isCpu))
          .toList(),
      policeEnabled: policeEnabled,
      rng: rng,
    );
  }

  /// Crea una partida desde un estado serializado (online).
  factory PoleanaGame.fromState({
    required List<Player> players,
    required int currentPlayerIndex,
    required List<int> remainingDice,
    required int pendingBonus,
    required int? winnerIndex,
    int? lastDie1,
    int? lastDie2,
    bool lastRollWasDouble = false,
    bool policeEnabled = false,
    List<int> errorCounts = const [],
    List<bool> disqualified = const [],
    bool drawPending = false,
    List<Map<int, List<int>>> drawRounds = const [],
    Set<int> drawContenders = const {},
    int? drawWinnerIndex,
  }) {
    final game = PoleanaGame(
      players: players,
      policeEnabled: policeEnabled,
    );
    game.currentPlayerIndex = currentPlayerIndex;
    game.remainingDice = List<int>.from(remainingDice);
    game.pendingBonus = pendingBonus;
    game.winnerIndex = winnerIndex;
    game.lastDie1 = lastDie1;
    game.lastDie2 = lastDie2;
    game._rollWasDouble = lastRollWasDouble;
    for (var i = 0; i < players.length; i++) {
      if (i < errorCounts.length) players[i].errors = errorCounts[i];
      if (i < disqualified.length) {
        players[i].disqualified = disqualified[i];
      }
    }
    game.drawPending = drawPending;
    game.drawRounds = drawRounds
        .map((r) => Map<int, List<int>>.from(r))
        .toList(growable: true);
    game.drawContenders = Set<int>.from(drawContenders);
    game.drawWinnerIndex = drawWinnerIndex;
    return game;
  }

  final List<Player> players;
  final int startPlayerIndex;

  /// Policías (O1): apagados por defecto, se encienden por sala después.
  final bool policeEnabled;
  final Random? rng;

  int currentPlayerIndex;
  List<int> remainingDice = [];
  int pendingBonus = 0;
  int? winnerIndex;

  /// Dados de la última tirada (para mostrarlos y serializarlos).
  /// Se limpian al terminar el turno.
  int? lastDie1;
  int? lastDie2;

  /// Sorteo inicial con dados (v3.3): true hasta que alguien lo gana.
  bool drawPending;

  /// Rondas del sorteo: cada ronda es jugador -> [dado1, dado2].
  List<Map<int, List<int>>> drawRounds = [];

  /// Jugadores que siguen empatados en el sorteo.
  Set<int> drawContenders;

  /// Ganador del sorteo (null hasta que termina).
  int? drawWinnerIndex;

  /// Reloj (v3.3): límite de la acción pendiente, o null sin reloj.
  DateTime? clockDeadline;

  /// True si el reloj activo es el de 20 s para pasar (sin jugada).
  bool clockIsPass = false;

  Player get currentPlayer => players[currentPlayerIndex];

  bool get isGameOver => winnerIndex != null;

  bool get isDrawComplete => !drawPending;

  int? get die1 => lastDie1;
  int? get die2 => lastDie2;

  bool get canRoll =>
      !isGameOver &&
      !drawPending &&
      remainingDice.isEmpty &&
      pendingBonus == 0;

  bool get canMove => legalMoves().isNotEmpty;

  /// True si hay un +10 pendiente por jugar.
  bool get needsBonusMove => pendingBonus > 0;

  /// Casilla global (0-based, 1..116) de una ficha, o -1 en la cárcel.
  int cellIdFor(Player player, int progress) {
    if (progress < 0) return -1;
    if (progress == finishProgress) return player.color.goalCell;
    if (progress >= 100) {
      // Desvío por inmunidad (antes que la recta: 100+ también es >= 55).
      final b = (progress - 100) ~/ 10;
      final s = (progress - 100) % 10;
      final baseColorIndex =
          (player.color.index + 1 + b) % PlayerColor.values.length;
      final baseColor = PlayerColor.values[baseColorIndex];
      return baseColor.immunityBase + (s - 1);
    }
    if (progress >= 55) {
      return player.color.straightBase + (progress - 55);
    }
    return (player.color.startCell + progress) % circuitSize;
  }

  /// Color de la base a la que pertenece un desvío por inmunidad.
  PlayerColor detourBaseColor(Player player, int progress) {
    final b = (progress - 100) ~/ 10;
    final baseColorIndex =
        (player.color.index + 1 + b) % PlayerColor.values.length;
    return PlayerColor.values[baseColorIndex];
  }

  /// Paso (1..7) dentro del desvío por inmunidad.
  int detourStep(int progress) => (progress - 100) % 10;

  /// Casilla 0 del jugador en el perímetro (celda 0..59).
  int ownZeroCell(Player player) => player.color.startCell;

  /// Progreso del perímetro en el que está tu casilla 14.
  static int detourEntryProgress(int detourIndex) => 14 + 15 * detourIndex;

  /// Progreso del perímetro en el que reingresa un desvío (tu casilla 4).
  static int detourRejoinProgress(int detourIndex) => 19 + 15 * detourIndex;

  /// Progreso de tu casilla 9 (entrada a tu recta final).
  static const int ownNineProgress = 54;

  // ------------------------------------------------------------------
  // Sorteo inicial (v3.3): tira el mayor total y empieza; los empates
  // repiten la tirada solo entre los empatados.
  // ------------------------------------------------------------------

  /// Tira los dados del sorteo para el siguiente contendiente.
  /// Devuelve [d1, d2]. Si la ronda se completa, resuelve el ganador.
  List<int> rollDraw({int? d1, int? d2}) {
    if (!drawPending) {
      throw StateError('El sorteo ya terminó.');
    }
    final random = rng ?? Random();
    final rolled = [
      d1 ?? random.nextInt(6) + 1,
      d2 ?? random.nextInt(6) + 1,
    ];
    if (drawRounds.isEmpty) drawRounds.add({});
    var round = drawRounds.last;
    // El siguiente contendiente que aún no tiró en esta ronda.
    final next = drawContenders.firstWhere((i) => !round.containsKey(i));
    round[next] = rolled;
    if (round.length == drawContenders.length) {
      _resolveDrawRound();
    }
    return rolled;
  }

  void _resolveDrawRound() {
    final round = drawRounds.last;
    var best = -1;
    final tied = <int>[];
    for (final entry in round.entries) {
      final total = entry.value[0] + entry.value[1];
      if (total > best) {
        best = total;
        tied
          ..clear()
          ..add(entry.key);
      } else if (total == best) {
        tied.add(entry.key);
      }
    }
    if (tied.length == 1) {
      drawPending = false;
      drawWinnerIndex = tied.first;
      drawContenders = {tied.first};
      currentPlayerIndex = tied.first;
    } else {
      drawContenders = tied.toSet();
      drawRounds.add({});
    }
  }

  /// Completa el sorteo tirando hasta que haya un ganador.
  void performFullDraw() {
    while (drawPending) {
      rollDraw();
    }
  }

  /// Atajo para tests: completa el sorteo con [winnerIndex] ganador.
  void completeDrawForTest([int winnerIndex = 0]) {
    drawRounds = [
      {
        for (var i = 0; i < players.length; i++)
          i: [1, 1],
      },
    ];
    drawRounds[0][winnerIndex] = [6, 6];
    drawPending = false;
    drawWinnerIndex = winnerIndex;
    drawContenders = {winnerIndex};
    currentPlayerIndex = winnerIndex;
  }

  // ------------------------------------------------------------------
  // Dados y turnos.
  // ------------------------------------------------------------------

  bool _rollWasDouble = false;
  bool _fullRollPlayed = false;

  List<int> rollDice({int? d1, int? d2}) {
    if (!canRoll) {
      throw StateError(
          'No se puede tirar ahora (sorteo pendiente, dados en mano o bonus pendiente).');
    }
    final random = rng ?? Random();
    remainingDice = [
      d1 ?? random.nextInt(6) + 1,
      d2 ?? random.nextInt(6) + 1,
    ];
    lastDie1 = remainingDice[0];
    lastDie2 = remainingDice[1];
    _rollWasDouble = remainingDice[0] == remainingDice[1];
    _fullRollPlayed = false;
    startActionClock();
    return List<int>.from(remainingDice);
  }

  /// Fuerza los dados (tests / sincronización online).
  void setDiceForTest(int d1, int d2) {
    remainingDice = [d1, d2];
    lastDie1 = d1;
    lastDie2 = d2;
    _rollWasDouble = d1 == d2;
    _fullRollPlayed = false;
  }

  void setRemainingDiceForTest(List<int> dice) {
    remainingDice = List<int>.from(dice);
    lastDie1 = dice.length > 1 ? dice[0] : null;
    lastDie2 = dice.length > 1 ? dice[1] : null;
    _rollWasDouble =
        remainingDice.length == 2 && remainingDice[0] == remainingDice[1];
    _fullRollPlayed = false;
  }

  void setPieceProgressForTest(int playerIndex, int pieceId, int progress) {
    players[playerIndex].pieces[pieceId].progress = progress;
  }

  /// True si la tirada en curso fue par (para el tiro extra).
  bool get lastRollWasDouble => _rollWasDouble;

  // ------------------------------------------------------------------
  // Ocupación y topes.
  // ------------------------------------------------------------------

  /// Todas las fichas en la casilla global [cell] (0-based, 1..116).
  List<({int playerIndex, Piece piece})> piecesAtCell(int cell) {
    final out = <({int playerIndex, Piece piece})>[];
    for (var pi = 0; pi < players.length; pi++) {
      for (final piece in players[pi].pieces) {
        if (cellIdFor(players[pi], piece.progress) == cell) {
          out.add((playerIndex: pi, piece: piece));
        }
      }
    }
    return out;
  }

  /// True si hay un tope en la casilla global [cell] (2+ fichas del
  /// mismo color en el perímetro; en tu propia 0 se admiten 2 o más).
  bool isTopeAtCell(int cell) {
    if (cell < 0 || cell >= circuitSize) return false;
    final counts = <int, int>{};
    for (final entry in piecesAtCell(cell)) {
      counts[entry.playerIndex] = (counts[entry.playerIndex] ?? 0) + 1;
    }
    return counts.values.any((c) => c >= 2);
  }

  /// True si el progreso [progress] del jugador es su propia casilla 0.
  bool isOwnZeroProgress(Player player, int progress) => progress == 0;

  // ------------------------------------------------------------------
  // Caminar la ruta (perímetro -> recta -> meta, con un desvío opcional).
  // ------------------------------------------------------------------

  /// Camina [steps] pasos desde [from] por la ruta del jugador.
  /// [branchAt] es el progreso 14/29/44 en el que se toma el desvío por
  /// inmunidad (o el progreso inicial si la ficha ya está en un 14).
  /// Devuelve los progresos visitados, uno por paso, o null si el camino
  /// se pasa de la meta.
  WalkResult? walkPath(
    Player player,
    int from,
    int steps, {
    int? branchAt,
  }) {
    var pos = from;
    final visited = <int>[];
    for (var step = 0; step < steps; step++) {
      if (pos == finishProgress) return null;
      int next;
      if (pos >= 100) {
        // Dentro del desvío: avanzar, o reingresar en tu casilla 4.
        final b = (pos - 100) ~/ 10;
        final s = (pos - 100) % 10;
        next = s < 7 ? 100 + b * 10 + (s + 1) : detourRejoinProgress(b);
      } else if (pos >= 55) {
        // Recta final: avanzar hacia la meta.
        next = pos + 1;
      } else {
        // Perímetro.
        if (branchAt != null && pos == branchAt) {
          // Tomar el desvío por inmunidad.
          final b = (branchAt - 14) ~/ 15;
          next = 100 + b * 10 + 1;
        } else if (pos == ownNineProgress) {
          // Entrada obligatoria a tu recta final.
          next = 55;
        } else {
          next = pos + 1;
        }
      }
      if (next > finishProgress && next < 100) return null;
      pos = next;
      visited.add(pos);
    }
    return visited;
  }

  /// Distancia recorrida de una ficha (para el reloj: la más adelantada).
  int routeDistance(Player player, Piece piece) {
    if (piece.progress >= 100) {
      final b = (piece.progress - 100) ~/ 10;
      final s = (piece.progress - 100) % 10;
      return detourEntryProgress(b) + s;
    }
    return piece.progress;
  }

  /// Revisa si un camino es transitable: sin tope en el perímetro ni
  /// ficha en la zona segura en las casillas intermedias.
  bool _pathIsClear(Player player, WalkResult visited) {
    for (var i = 0; i < visited.length - 1; i++) {
      final cell = cellIdFor(player, visited[i]);
      if (cell < 0) return false;
      if (cell < circuitSize) {
        if (isTopeAtCell(cell)) return false;
      } else {
        // Zona segura: nadie te rebasa.
        if (piecesAtCell(cell).isNotEmpty) return false;
      }
    }
    return true;
  }

  /// Evalúa la casilla destino de un camino.
  /// Devuelve (capturedPlayerIndex, capturedPieceId) si tumba a una rival,
  /// null si el destino es libre, o lanza [StateError] si es ilegal.
  (int, int)? _destinationCapture(
    Player player,
    int playerIndex,
    WalkResult visited,
  ) {
    final dest = visited.last;
    final cell = cellIdFor(player, dest);
    if (dest == finishProgress) return null;
    if (dest >= 55 || dest >= 100) {
      // Recta o desvío: una sola ficha por casilla.
      if (piecesAtCell(cell).isNotEmpty) {
        throw StateError('Casilla de zona segura ocupada.');
      }
      return null;
    }
    // Perímetro.
    // Nadie puede TERMINAR en la casilla 0 de una rival, ni siquiera
    // vacía (pasar por ahí sí se puede).
    for (final p in players) {
      if (p != player && cell == ownZeroCell(p)) {
        throw StateError('No se puede terminar en la casilla 0 de una rival.');
      }
    }
    final occupants = piecesAtCell(cell);
    if (occupants.isEmpty) return null;
    final ownHere =
        occupants.where((e) => e.playerIndex == playerIndex).toList();
    final rivals =
        occupants.where((e) => e.playerIndex != playerIndex).toList();
    if (rivals.isNotEmpty) {
      // Una rival sola en tu propia casilla 0 no se puede tumbar: esa
      // casilla no admite rivales (y no debería haber ninguna ahí).
      final rival = rivals.first;
      final rivalPlayer = players[rival.playerIndex];
      if (cell == ownZeroCell(rivalPlayer)) {
        throw StateError('No se puede caer en la casilla 0 de una rival.');
      }
      if (rivals.length > 1 || ownHere.isNotEmpty) {
        throw StateError('Tope rival: no se puede caer ahí.');
      }
      return (rival.playerIndex, rival.piece.id);
    }
    // Solo fichas propias.
    if (ownHere.length >= 2 && cell != ownZeroCell(player)) {
      throw StateError('Tope propio: no se puede caer ahí.');
    }
    return null;
  }

  /// Genera las jugadas de movimiento para una ficha con [steps] pasos.
  List<Move> _movesForSteps(
    Player player,
    int playerIndex,
    Piece piece,
    int steps,
  ) {
    final moves = <Move>[];
    if (piece.inJail || piece.isFree) return moves;
    // Opciones de desvío: cada 14 del camino (o el 14 inicial).
    final detourOptions = <int?>{null};
    final plain = walkPath(player, piece.progress, steps);
    if (plain == null) return moves;
    for (var i = 0; i < plain.length - 1; i++) {
      final p = plain[i];
      if (p == 14 || p == 29 || p == 44) detourOptions.add(p);
    }
    if (piece.progress == 14 || piece.progress == 29 || piece.progress == 44) {
      detourOptions.add(piece.progress);
    }
    for (final branch in detourOptions) {
      final visited = walkPath(
        player,
        piece.progress,
        steps,
        branchAt: branch,
      );
      if (visited == null) continue;
      if (!_pathIsClear(player, visited)) continue;
      (int, int)? capture;
      try {
        capture = _destinationCapture(player, playerIndex, visited);
      } on StateError {
        continue;
      }
      moves.add(Move(
        pieceIds: [piece.id],
        kind: MoveKind.move,
        steps: steps,
        targetProgress: visited.last,
        capturedPlayerIndex: capture?.$1,
        capturedPieceId: capture?.$2,
        routePath: List<int>.unmodifiable(visited),
      ));
    }
    return moves;
  }

  // ------------------------------------------------------------------
  // Jugadas legales.
  // ------------------------------------------------------------------

  /// Jugadas de salida de la cárcel (suma 6, 6+3, 6+6).
  List<Move> _exitMoves(Player player, int playerIndex) {
    final moves = <Move>[];
    if (remainingDice.length != 2) return moves;
    final jailPieces =
        player.pieces.where((p) => p.inJail).toList(growable: false);
    if (jailPieces.isEmpty) return moves;
    final d1 = remainingDice[0];
    final d2 = remainingDice[1];
    final sum = d1 + d2;

    Move? exitTo(int targetProgress, MoveKind kind, int steps) {
      final visited = [targetProgress];
      if (!_pathIsClear(player, visited)) return null;
      (int, int)? capture;
      try {
        capture = _destinationCapture(player, playerIndex, visited);
      } on StateError {
        return null;
      }
      return Move(
        pieceIds: [jailPieces.first.id],
        kind: kind,
        steps: steps,
        targetProgress: targetProgress,
        capturedPlayerIndex: capture?.$1,
        capturedPieceId: capture?.$2,
      );
    }

    if (d1 == 6 && d2 == 6) {
      // 6+6: hasta 2 fichas a tu 0 (una por 6).
      for (final piece in jailPieces) {
        final visited = [0];
        if (!_pathIsClear(player, visited)) break;
        (int, int)? capture;
        try {
          capture = _destinationCapture(player, playerIndex, visited);
        } on StateError {
          break;
        }
        moves.add(Move(
          pieceIds: [piece.id],
          kind: MoveKind.exitStart,
          steps: 6,
          targetProgress: 0,
          capturedPlayerIndex: capture?.$1,
          capturedPieceId: capture?.$2,
        ));
      }
      return moves;
    }
    if ((d1 == 6 && d2 == 3) || (d1 == 3 && d2 == 6)) {
      // 6+3: una ficha directo a tu casilla 3.
      final move = exitTo(3, MoveKind.exitThree, sum);
      if (move != null) moves.add(move);
      return moves;
    }
    if (sum == 6) {
      // Suma 6: una ficha a tu casilla 0.
      final move = exitTo(0, MoveKind.exitStart, sum);
      if (move != null) moves.add(move);
      return moves;
    }
    return moves;
  }

  /// Jugadas del +10 (solo o sumado a un dado).
  List<Move> _bonusMoves(Player player, int playerIndex) {
    final moves = <Move>[];
    if (pendingBonus <= 0) return moves;
    // El policía ordena exactamente diez casillas; no se combina
    // este avance con un dado restante.
    const stepOptions = <int>{captureBonus};
    for (final piece in player.pieces) {
      if (piece.inJail || piece.isFree) continue;
      for (final steps in stepOptions) {
        moves.addAll(_movesForSteps(player, playerIndex, piece, steps)
            .map((m) => Move(
                  pieceIds: m.pieceIds,
                  kind: MoveKind.bonus,
                  steps: m.steps,
                  targetProgress: m.targetProgress,
                  capturedPlayerIndex: m.capturedPlayerIndex,
                  capturedPieceId: m.capturedPieceId,
                  routePath: m.routePath,
                )));
      }
    }
    return moves;
  }

  /// Jugadas de policía (O1): gastar un dado para tumbar una rival sola
  /// a esa distancia de tu casilla 3, hacia adelante o atrás.
  List<Move> _policeMoves(Player player, int playerIndex) {
    final moves = <Move>[];
    if (!policeEnabled) return moves;
    final policeCell = player.color.policeCell;
    final dieValues = remainingDice.toSet();
    for (final die in dieValues) {
      for (final direction in [1, -1]) {
        final targetCell = (policeCell + direction * die) % circuitSize;
        final occupants = piecesAtCell(targetCell);
        if (occupants.isEmpty) continue;
        // Solo se tumba a una rival sola.
        if (occupants.length != 1) continue;
        final target = occupants.first;
        if (target.playerIndex == playerIndex) continue;
        final rivalPlayer = players[target.playerIndex];
        // No se tumba en su propia casilla 0 ni en topes.
        if (targetCell == ownZeroCell(rivalPlayer)) continue;
        if (isTopeAtCell(targetCell)) continue;
        moves.add(Move(
          pieceIds: const [],
          kind: MoveKind.police,
          steps: die,
          targetProgress: targetCell + 1,
          capturedPlayerIndex: target.playerIndex,
          capturedPieceId: target.piece.id,
        ));
      }
    }
    return moves;
  }

  /// Todas las jugadas legales del jugador en turno.
  List<Move> legalMoves() {
    if (isGameOver || drawPending) return const [];
    final player = currentPlayer;
    final playerIndex = currentPlayerIndex;

    // 1) El +10 pendiente se juega antes que los dados.
    if (pendingBonus > 0) {
      final bonusMoves = _bonusMoves(player, playerIndex);
      if (bonusMoves.isEmpty) {
        pendingBonus = 0;
      } else {
        // Captura obligatoria también con el +10.
        final captures =
            bonusMoves.where((m) => m.isCapture).toList(growable: false);
        return captures.isNotEmpty ? captures : bonusMoves;
      }
    }

    if (remainingDice.isEmpty) return const [];

    // 2) Salida obligatoria: si hay salida legal, solo salidas.
    final exits = _exitMoves(player, playerIndex);
    if (exits.isNotEmpty) return exits;

    // 3) Movimientos con los dados (cada dado, o la suma en una ficha).
    final moves = <Move>[];
    final stepOptions = <int>{};
    for (final die in remainingDice) {
      stepOptions.add(die);
    }
    if (remainingDice.length == 2) {
      stepOptions.add(remainingDice[0] + remainingDice[1]);
    }
    for (final piece in player.pieces) {
      for (final steps in stepOptions) {
        moves.addAll(_movesForSteps(player, playerIndex, piece, steps));
      }
    }

    // 4) Policías (O1), si están habilitadas.
    moves.addAll(_policeMoves(player, playerIndex));

    if (moves.isEmpty) return const [];

    // 5) Captura obligatoria: si hay captura legal, solo capturas.
    final captures =
        moves.where((m) => m.isCapture).toList(growable: false);
    return captures.isNotEmpty ? captures : moves;
  }

  // ------------------------------------------------------------------
  // Aplicar jugadas, errores y turnos.
  // ------------------------------------------------------------------

  /// Aplica una jugada legal. Lanza [StateError] si no es legal.
  void applyMove(Move move) {
    final legal = legalMoves();
    if (!legal.any((m) => m == move)) {
      throw StateError('La jugada no es legal en este momento.');
    }
    final player = currentPlayer;
    final playerIndex = currentPlayerIndex;
    final wasDouble = _rollWasDouble;

    if (move.kind == MoveKind.police) {
      // Policía: tumba a la rival, sin +10 y sin mover ficha propia.
      final rival = players[move.capturedPlayerIndex!];
      rival.pieces[move.capturedPieceId!].progress = -1;
      remainingDice.remove(move.steps);
      _fullRollPlayed = remainingDice.isEmpty;
    } else {
      final piece = player.pieces[move.pieceIds.first];
      final wasBonus = move.kind == MoveKind.bonus;
      // El bono +10 solo nace cuando la captura se hace usando la suma
      // de los dos dados, no cuando se usa un dado individual.
      final captureWithDiceSum = move.isCapture &&
          move.kind == MoveKind.move &&
          remainingDice.length == 2 &&
          move.steps == remainingDice[0] + remainingDice[1];
      piece.progress = move.targetProgress;
      if (move.isCapture) {
        final rival = players[move.capturedPlayerIndex!];
        rival.pieces[move.capturedPieceId!].progress = -1;
        pendingBonus = captureWithDiceSum ? captureBonus : 0;
      } else if (wasBonus) {
        pendingBonus = 0;
      }
      // Consumir los dados.
      switch (move.kind) {
        case MoveKind.exitThree:
          remainingDice = [];
          _fullRollPlayed = true;
        case MoveKind.exitStart:
          if (remainingDice.length == 2 &&
              remainingDice[0] == 6 &&
              remainingDice[1] == 6) {
            remainingDice.remove(6);
            _fullRollPlayed = false;
          } else {
            remainingDice = [];
            _fullRollPlayed = true;
          }
        case MoveKind.bonus:
          if (move.steps > captureBonus) {
            remainingDice.remove(move.steps - captureBonus);
          }
          _fullRollPlayed = remainingDice.isEmpty;
        case MoveKind.move:
          if (remainingDice.length == 2 &&
              move.steps == remainingDice[0] + remainingDice[1]) {
            remainingDice = [];
            _fullRollPlayed = true;
          } else {
            remainingDice.remove(move.steps);
            _fullRollPlayed = remainingDice.isEmpty;
          }
        case MoveKind.police:
          break;
      }
    }

    // Reiniciar el reloj: hay una acción pendiente nueva.
    if (pendingBonus > 0 || remainingDice.isNotEmpty) {
      startActionClock();
    }

    // Victoria.
    if (player.hasWon) {
      winnerIndex = playerIndex;
      remainingDice = [];
      pendingBonus = 0;
      lastDie1 = null;
      lastDie2 = null;
      clockDeadline = null;
      return;
    }

    // Si el +10 no se puede jugar, se pierde.
    if (pendingBonus > 0 && legalMoves().isEmpty) {
      pendingBonus = 0;
    }

    // Si no quedan dados ni bonus, termina el turno.
    if (remainingDice.isEmpty && pendingBonus == 0) {
      _endTurn(wasDouble: wasDouble);
      return;
    }

    // Si quedan dados pero no hay jugada, se descartan y pasa el turno.
    if (pendingBonus == 0 && legalMoves().isEmpty) {
      remainingDice = [];
      _fullRollPlayed = false;
      _endTurn(wasDouble: wasDouble);
    }
  }

  /// Registra un error del jugador [playerIndex]. Devuelve true si el
  /// error descalifica al jugador (5.º error).
  bool registerError(int playerIndex, {int? pieceId}) {
    final player = players[playerIndex];
    player.errors += 1;
    if (pieceId != null) {
      player.pieces[pieceId].progress = -1;
    }
    if (player.errors >= maxErrors) {
      player.disqualified = true;
      // Si solo queda un jugador sin descalificar, gana.
      final remaining = [
        for (var i = 0; i < players.length; i++)
          if (!players[i].disqualified) i,
      ];
      if (remaining.length == 1) {
        winnerIndex = remaining.first;
      }
      return true;
    }
    return false;
  }

  /// Pasar el turno. Si hay jugada legal, pasar es un error (la ficha
  /// culpable no se devuelve porque no hay ficha involucrada).
  void passTurn() {
    if (isGameOver) return;
    if (legalMoves().isNotEmpty) {
      registerError(currentPlayerIndex);
    }
    remainingDice = [];
    pendingBonus = 0;
    _fullRollPlayed = false;
    _endTurn(wasDouble: false);
  }

  void _endTurn({required bool wasDouble}) {
    if (isGameOver) return;
    clockDeadline = null;
    lastDie1 = null;
    lastDie2 = null;
    if (wasDouble && _fullRollPlayed) {
      // Dobles con tirada completa: vuelve a tirar el mismo jugador.
      _fullRollPlayed = false;
      return;
    }
    _rollWasDouble = false;
    // Avanzar al siguiente jugador sin descalificar.
    var next = currentPlayerIndex;
    for (var i = 0; i < players.length; i++) {
      next = (next + 1) % players.length;
      if (!players[next].disqualified) break;
    }
    currentPlayerIndex = next;
  }

  // ------------------------------------------------------------------
  // Reloj (v3.3).
  // ------------------------------------------------------------------

  /// Inicia el reloj de 40 s para la acción pendiente.
  void startActionClock() {
    clockIsPass = false;
    clockDeadline =
        DateTime.now().add(const Duration(seconds: actionClockSeconds));
  }

  /// Inicia el reloj de 20 s para pasar cuando no hay jugada legal.
  void startPassClock() {
    clockIsPass = true;
    clockDeadline =
        DateTime.now().add(const Duration(seconds: passClockSeconds));
  }

  /// Reinicia el plazo de 40 s (elegir ficha con opción legal o acción
  /// válida). No reinicia el reloj de 20 s para pasar.
  void resetActionClock() {
    if (clockIsPass) return;
    startActionClock();
  }

  /// Segundos restantes del reloj, o null si no hay reloj activo.
  int? get clockSecondsLeft {
    final deadline = clockDeadline;
    if (deadline == null) return null;
    final left = deadline.difference(DateTime.now()).inSeconds;
    return left < 0 ? 0 : left;
  }

  bool get clockExpired =>
      clockDeadline != null &&
      DateTime.now().isAfter(clockDeadline!);

  /// Vencen los 40 s: pierdes el turno, consumes un error y tu ficha
  /// activa más adelantada vuelve a la cárcel (empate: la última de
  /// esas en el orden del jugador; en meta y en cárcel no participan).
  /// Si no hay ficha activa, solo se registra el error.
  void expireClock() {
    if (isGameOver) return;
    final player = currentPlayer;
    Piece? furthest;
    var furthestDistance = -1;
    for (final piece in player.pieces) {
      if (piece.inJail || piece.isFree) continue;
      final distance = routeDistance(player, piece);
      if (distance >= furthestDistance) {
        furthestDistance = distance;
        furthest = piece;
      }
    }
    remainingDice = [];
    pendingBonus = 0;
    _fullRollPlayed = false;
    registerError(currentPlayerIndex, pieceId: furthest?.id);
    _endTurn(wasDouble: false);
  }
}
