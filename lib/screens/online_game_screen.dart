// Partida en línea de una sala privada.
//
// El estado de la partida vive en Firestore y llega por snapshots.
// Cada cliente mantiene un motor local (el Reglamento v3.3)
// reconstruido desde ese estado: las jugadas se validan con
// el motor antes de enviarse, y las jugadas remotas se validan
// al recibirlas (validateTransition). Si una jugada remota no
// fuera legal, se conserva el estado anterior y se avisa.
import 'dart:async';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../game/poleana_engine.dart';
import '../online/room_service.dart';
import '../online/room_state.dart';
import '../widgets/board_widget.dart';
import '../widgets/dice_widget.dart';
import '../widgets/piece_cards.dart';
import '../widgets/player_colors.dart';
import '../widgets/poleana_theme.dart';
import '../widgets/poleana_ui.dart';

class OnlineGameScreen extends StatefulWidget {
  const OnlineGameScreen({
    super.key,
    required this.code,
    required this.user,
    required this.roomService,
  });

  final String code;
  final User user;
  final RoomService roomService;

  @override
  State<OnlineGameScreen> createState() => _OnlineGameScreenState();
}

class _OnlineGameScreenState extends State<OnlineGameScreen> {
  StreamSubscription<RoomState>? _subscription;
  RoomState? _room;
  RoomState? _lastValidated;
  PoleanaGame? _game;
  String? _selectedKey;
  bool _rolling = false;
  int _displayDie1 = 1;
  int _displayDie2 = 1;
  bool _winnerShown = false;
  String? _validationWarning;
  final _random = Random();

  int get _myIndex => _room?.playerIndexFor(widget.user.uid) ?? -1;
  bool get _isMyTurn =>
      _game != null &&
      _myIndex >= 0 &&
      _game!.currentPlayerIndex == _myIndex &&
      !_game!.isGameOver;

  List<Move> get _legalMoves =>
      (_game != null && _isMyTurn && !_game!.canRoll)
          ? _game!.legalMoves()
          : [];

  Set<String> get _legalPieceKeys {
    final keys = <String>{};
    for (final m in _legalMoves) {
      for (final id in m.pieceIds) {
        keys.add('${_game!.currentPlayerIndex}-$id');
      }
    }
    return keys;
  }

  @override
  void initState() {
    super.initState();
    _subscription =
        widget.roomService.watchRoom(widget.code).listen(_onRoomUpdate,
            onError: (Object e) {
      if (!mounted) return;
      setState(() => _validationWarning = 'Sin conexión con la sala: $e');
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _onRoomUpdate(RoomState room) {
    if (!mounted) return;
    if (room.status == RoomStatus.waiting || room.game == null) return;
    final prev = _lastValidated;
    if (prev == null) {
      _accept(room);
      return;
    }
    if (room.version <= prev.version) return; // Viejo o repetido.
    if (room.version == prev.version + 1 && room.lastAction != null) {
      if (!validateTransition(prev, room)) {
        // Jugada remota no legal: se conserva el estado anterior.
        setState(() {
          _validationWarning =
              'Se recibió una jugada inválida, se mantuvo el estado anterior.';
        });
        return;
      }
    }
    // Salto de versión: no se puede revalidar, se acepta como está.
    _accept(room);
  }

  void _accept(RoomState room) {
    final game = room.game!.restoreGame(room.playerConfigs);
    setState(() {
      _room = room;
      _lastValidated = room;
      _game = game;
      _selectedKey = null;
      _displayDie1 = game.die1 ?? 1;
      _displayDie2 = game.die2 ?? 1;
      _validationWarning = null;
    });
    _maybeShowWinner();
  }

  void _maybeShowWinner() {
    if (_room == null || _game == null || _winnerShown) return;
    if (_room!.status != RoomStatus.finished ||
        _game!.winnerIndex == null) {
      return;
    }
    _winnerShown = true;
    final winner = _game!.players[_game!.winnerIndex!];
    Future.microtask(() {
      if (!mounted) return;
      showPoleanaDialog<void>(
        context: context,
        title: '¡VICTORIA!',
        barrierDismissible: false,
        content: Text(
          '${winner.name} sacó sus 4 piezas de la cárcel y las llevó a la meta.',
          textAlign: TextAlign.center,
        ),
        actions: [
          PoleanaButton(
            label: 'Volver',
            variant: PoleanaButtonVariant.navy,
            height: 60,
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
          ),
        ],
      );
    });
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// Descarta la mutación local y vuelve al último estado aceptado.
  void _rebuildFromLastAccepted() {
    final room = _lastValidated;
    if (room == null || room.game == null) return;
    setState(() {
      _game = room.game!.restoreGame(room.playerConfigs);
      _selectedKey = null;
      _displayDie1 = _game!.die1 ?? 1;
      _displayDie2 = _game!.die2 ?? 1;
    });
  }

  Future<void> _humanRoll() async {
    final game = _game;
    final room = _room;
    if (_rolling || game == null || room == null) return;
    if (!_isMyTurn || !game.canRoll) return;
    setState(() => _rolling = true);
    for (var i = 0; i < 5; i++) {
      if (!mounted) return;
      setState(() {
        _displayDie1 = _random.nextInt(6) + 1;
        _displayDie2 = _random.nextInt(6) + 1;
      });
      await Future.delayed(const Duration(milliseconds: 90));
    }
    if (!mounted) return;
    game.rollDice();
    _displayDie1 = game.die1!;
    _displayDie2 = game.die2!;
    setState(() => _rolling = false);
    try {
      await widget.roomService.submitGameAction(
        code: widget.code,
        uid: widget.user.uid,
        baseVersion: room.version,
        newGame: GameStateData.fromGame(game),
        action: GameAction(
          type: GameActionType.roll,
          playerIndex: _myIndex,
          die1: game.die1,
          die2: game.die2,
        ),
        logEntry:
            '${game.currentPlayer.name} tiró ${game.die1} y ${game.die2}'
            '${game.lastRollWasDouble ? ' (dobles: tira de nuevo)' : ''}.',
      );
    } on RoomException catch (e) {
      _rebuildFromLastAccepted();
      _showError(e.message);
      return;
    } catch (e) {
      _rebuildFromLastAccepted();
      _showError('No se pudo enviar la tirada: $e');
      return;
    }
    // Sin jugada legal tras tirar: el turno pasa solo.
    if (!mounted) return;
    if (!game.isGameOver && !game.canRoll && game.legalMoves().isEmpty) {
      await Future.delayed(const Duration(milliseconds: 1100));
      if (!mounted || _game == null) return;
      await _submitPass();
    }
  }

  Future<void> _submitPass() async {
    final game = _game;
    final room = _room;
    if (game == null || room == null) return;
    if (!_isMyTurn) return;
    game.passTurn();
    try {
      await widget.roomService.submitGameAction(
        code: widget.code,
        uid: widget.user.uid,
        baseVersion: room.version,
        newGame: GameStateData.fromGame(game),
        action: GameAction(
          type: GameActionType.pass,
          playerIndex: _myIndex,
        ),
        logEntry: '${game.players[_myIndex].name} no tiene jugada.',
      );
    } on RoomException catch (e) {
      _rebuildFromLastAccepted();
      _showError(e.message);
    } catch (e) {
      _rebuildFromLastAccepted();
      _showError('No se pudo pasar el turno: $e');
    }
  }

  void _onPieceTap(int playerIndex, int pieceId) async {
    final game = _game;
    if (game == null || game.isGameOver) return;
    if (!_isMyTurn || playerIndex != _myIndex) return;
    if (game.canRoll) {
      return; // Primero hay que tirar los dados.
    }
    final key = '$playerIndex-$pieceId';
    final movesForPiece =
        _legalMoves.where((m) => m.pieceIds.contains(pieceId)).toList();
    if (movesForPiece.isEmpty) return;
    setState(() => _selectedKey = key);
    final move = await showMovePickerSheet(
      context: context,
      game: game,
      pieceLetterLabel: pieceLetter(pieceId),
      moves: movesForPiece,
    );
    if (!mounted) return;
    setState(() => _selectedKey = null);
    if (move != null) _applyMove(move);
  }

  Future<void> _showBonusSheet() async {
    final game = _game;
    if (game == null) return;
    final moves =
        _legalMoves.where((m) => m.kind == MoveKind.bonus).toList();
    if (moves.isEmpty) return;
    final move = await showMovePickerSheet(
      context: context,
      game: game,
      pieceLetterLabel: 'bonus +10',
      moves: moves,
      title: 'Captura especial',
    );
    if (move != null && mounted) _applyMove(move);
  }

  Future<void> _showPoliceSheet() async {
    final game = _game;
    if (game == null) return;
    final moves = _policeMoves;
    if (moves.isEmpty) return;
    final move = await showMovePickerSheet(
      context: context,
      game: game,
      pieceLetterLabel: 'policía',
      moves: moves,
      title: 'Policía (casilla 3)',
    );
    if (move != null && mounted) _applyMove(move);
  }

  List<Move> get _policeMoves =>
      _legalMoves.where((m) => m.kind == MoveKind.police).toList();

  Future<void> _applyMove(Move move) async {
    final game = _game;
    final room = _room;
    if (game == null || room == null) return;
    if (!_isMyTurn) return;
    final player = game.currentPlayer;
    final wasCapture = move.isCapture;
    game.applyMove(move);
    var text = '${player.name}: ${move.label}';
    if (move.kind == MoveKind.move || move.kind == MoveKind.bonus) {
      text += ' (${move.steps})';
    }
    if (wasCapture) text += ' ¡Comió una pieza! +10.';
    try {
      await widget.roomService.submitGameAction(
        code: widget.code,
        uid: widget.user.uid,
        baseVersion: room.version,
        newGame: GameStateData.fromGame(game),
        action: GameAction(
          type: GameActionType.move,
          playerIndex: _myIndex,
          moveKind: move.kind,
          pieceIds: move.pieceIds,
          steps: move.steps,
          targetProgress: move.targetProgress,
          capturedPlayerIndex: move.capturedPlayerIndex,
          capturedPieceId: move.capturedPieceId,
        ),
        logEntry: text,
      );
    } on RoomException catch (e) {
      _rebuildFromLastAccepted();
      _showError(e.message);
    } catch (e) {
      _rebuildFromLastAccepted();
      _showError('No se pudo enviar la jugada: $e');
    }
    if (wasCapture && mounted && !game.isGameOver) {
      showPoleanaDialog<void>(
        context: context,
        title: '¡Capturado!',
        titleColor: PoleanaColors.red,
        content: const Text(
          'Comiste una ficha rival: vuelve a la cárcel y tienes +10 '
          'para una sola pieza.',
          textAlign: TextAlign.center,
        ),
        actions: [
          PoleanaButton(
            label: 'Continuar',
            variant: PoleanaButtonVariant.danger,
            height: 60,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      );
    }
  }

  String get _hint {
    final game = _game;
    if (game == null) return 'Cargando partida…';
    if (game.isGameOver) {
      return '¡${game.players[game.winnerIndex!].name} ganó!';
    }
    if (!_isMyTurn) return 'Turno de ${game.currentPlayer.name}…';
    if (game.needsBonusMove) return '¡Comiste! +10 para UNA sola pieza.';
    if (game.canRoll) return 'Tu turno: tira los dados.';
    if (_legalMoves.isEmpty) return 'Sin jugada legal.';
    return 'Toca una pieza con borde dorado y elige el movimiento.';
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    final room = _room;
    return Scaffold(
      appBar: AppBar(
        title: Text('Sala ${widget.code}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
            onPressed: () {
              // Forzar relectura: el stream ya está suscrito, pero
              // reconstruir desde el último estado aceptado descarta
              // cualquier mutación local pendiente.
              _rebuildFromLastAccepted();
            },
          ),
        ],
      ),
      body: game == null || room == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _playersRow(game),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TurnChip(
                          playerName: game.currentPlayer.name,
                          color: game.currentPlayer.color,
                        ),
                      ),
                      const SizedBox(width: 8),
                      DiceChip(die1: game.die1, die2: game.die2),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_validationWarning != null)
                    Container(
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: PoleanaColors.panel,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: PoleanaColors.yellow),
                      ),
                      child: Text(
                        _validationWarning!,
                        style: const TextStyle(
                            color: PoleanaColors.yellow),
                      ),
                    ),
                  PoleanaPanel(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      _hint,
                      style: const TextStyle(
                        color: PoleanaColors.cream,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  BoardWidget(
                    game: game,
                    legalPieceKeys: _legalPieceKeys,
                    selectedKey: _selectedKey,
                    onPieceTap: _onPieceTap,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      DiceWidget(value: _displayDie1),
                      const SizedBox(width: 12),
                      DiceWidget(value: _displayDie2),
                      if (game.die1 != null && game.die2 != null) ...[
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: PoleanaColors.panel,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: PoleanaColors.green),
                          ),
                          child: Text(
                            'Suma: ${game.die1! + game.die2!}',
                            style: const TextStyle(
                              color: PoleanaColors.cream,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  PoleanaButton(
                    label: _rolling ? 'Tirando…' : 'Lanzar dados',
                    icon: Icons.casino,
                    onPressed: _isMyTurn && game.canRoll && !_rolling
                        ? _humanRoll
                        : null,
                  ),
                  if (game.pendingBonus > 0 && _isMyTurn) ...[
                    const SizedBox(height: 12),
                    PoleanaButton(
                      label: 'Mover +10 casillas',
                      variant: PoleanaButtonVariant.warning,
                      icon: Icons.add_circle,
                      onPressed: _showBonusSheet,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Captura especial: elige una ficha para jugar el +10.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: PoleanaColors.muted),
                    ),
                  ],
                  if (_policeMoves.isNotEmpty && _isMyTurn) ...[
                    const SizedBox(height: 12),
                    PoleanaButton(
                      label: 'Policía (casilla 3)',
                      variant: PoleanaButtonVariant.navy,
                      icon: Icons.local_police,
                      height: 60,
                      onPressed: _showPoliceSheet,
                    ),
                  ],
                  if (_isMyTurn &&
                      !game.canRoll &&
                      _legalMoves.isEmpty &&
                      !game.isGameOver) ...[
                    const SizedBox(height: 12),
                    PoleanaButton(
                      label: 'Terminar turno',
                      variant: PoleanaButtonVariant.ghost,
                      onPressed: _submitPass,
                    ),
                  ],
                  const SizedBox(height: 16),
                  const Text(
                    'Fichas',
                    style: TextStyle(
                      color: PoleanaColors.cream,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  PieceCards(game: game),
                  const SizedBox(height: 12),
                  const Text(
                    'Registro',
                    style: TextStyle(
                      color: PoleanaColors.cream,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  PoleanaPanel(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: room.log.isEmpty
                          ? [
                              const Text(
                                'Sin jugadas todavía.',
                                style: TextStyle(
                                    color: PoleanaColors.muted),
                              )
                            ]
                          : room.log.reversed
                              .take(6)
                              .map((e) => Padding(
                                    padding: const EdgeInsets.only(
                                        bottom: 4),
                                    child: Text(
                                      '• $e',
                                      style: const TextStyle(
                                          color:
                                              PoleanaColors.creamAlt),
                                    ),
                                  ))
                              .toList(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Si sales de la partida, tu lugar queda guardado: '
                    'vuelve a entrar con el código de la sala.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: PoleanaColors.muted),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _playersRow(PoleanaGame game) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: game.players.map((p) {
        final isCurrent = p.playerIndex == game.currentPlayerIndex;
        final isMe = p.playerIndex == _myIndex;
        final color = playerColorValue(p.color);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isCurrent
                ? color.withValues(alpha: 0.25)
                : PoleanaColors.panel,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isCurrent ? color : PoleanaColors.border,
              width: isCurrent ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PlayerDot(color: p.color, size: 14),
              const SizedBox(width: 6),
              Text(
                '${p.name}${isMe ? ' (tú)' : ''}  •  meta ${p.freeCount}/4'
                '${p.errors > 0 ? '  •  errores ${p.errors}' : ''}',
                style: TextStyle(
                  color: PoleanaColors.cream,
                  fontWeight:
                      isCurrent ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
