// Pantalla de partida local / contra CPU — Reglamento v3.3.
// Chrome del sistema UI Poleana (Canva): chips de turno/dados en
// vidrio sobre el tablero, hoja inferior para elegir movimiento,
// diálogo de captura, diálogo de victoria y pausa con opciones.
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../game/cpu_ai.dart';
import '../game/poleana_engine.dart';
import '../widgets/board_widget.dart';
import '../widgets/dice_widget.dart';
import '../widgets/piece_cards.dart';
import '../widgets/player_colors.dart';
import '../widgets/poleana_theme.dart';
import '../widgets/poleana_ui.dart';
import 'home_screen.dart';
import 'results_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.configs});

  final List<PlayerConfig> configs;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late PoleanaGame game;
  final _random = Random();
  final List<String> _log = [];
  String? _selectedKey;
  bool _rolling = false;
  int _displayDie1 = 1;
  int _displayDie2 = 1;
  bool _cpuBusy = false;
  bool _winnerShown = false;
  bool _drawShown = false;
  String _hint = 'Toca "Lanzar dados" para empezar.';
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    game = _newGame();
    game.performFullDraw();
    _addLog('Sorteo: empieza ${game.currentPlayer.name}.');
    _clockTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _onClockTick(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showDrawResult();
      _runCpuTurn();
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  PoleanaGame _newGame() {
    return PoleanaGame.fromConfigs(widget.configs);
  }

  void _addLog(String text) {
    _log.insert(0, text);
    if (_log.length > 6) _log.removeRange(6, _log.length);
  }

  List<Move> get _legalMoves =>
      game.canRoll ? [] : game.legalMoves();

  List<Move> get _policeMoves =>
      _legalMoves.where((m) => m.kind == MoveKind.police).toList();

  List<Move> get _bonusMoves =>
      _legalMoves.where((m) => m.kind == MoveKind.bonus).toList();

  Set<String> get _legalPieceKeys {
    final keys = <String>{};
    for (final m in _legalMoves) {
      for (final id in m.pieceIds) {
        keys.add('${game.currentPlayerIndex}-$id');
      }
    }
    return keys;
  }

  void _showDrawResult() {
    if (_drawShown || !mounted) return;
    _drawShown = true;
    final lastRound = game.drawRounds.last;
    final lines = <String>[];
    for (var i = 0; i < game.players.length; i++) {
      final dice = lastRound[i];
      if (dice == null) continue;
      lines.add(
        '${game.players[i].color.label}: ${dice[0]} + ${dice[1]} = ${dice[0] + dice[1]}',
      );
    }
    if (game.drawRounds.length > 1) {
      lines.add('Hubo empate: se repitió el sorteo.');
    }
    showPoleanaDialog<void>(
      context: context,
      title: 'Sorteo inicial',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...lines.map((l) => Text('• $l')),
          const SizedBox(height: 8),
          Text(
            'Empieza ${game.currentPlayer.name}.',
            style: const TextStyle(
              color: PoleanaColors.cream,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
      actions: [
        PoleanaButton(
          label: 'Jugar',
          height: 60,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }

  /// Reloj v3.3: cada segundo revisa si venció el plazo.
  void _onClockTick() {
    if (!mounted || game.isGameOver) return;
    if (game.currentPlayer.isCpu) return;
    if (game.clockDeadline == null) return;
    if (!game.clockExpired) {
      // Solo refrescar el contador.
      setState(() {});
      return;
    }
    if (game.clockIsPass) {
      _addLog('Se acabó el tiempo para pasar: pasa el turno.');
      game.passTurn();
    } else {
      final before = game.currentPlayer.errors;
      game.expireClock();
      _addLog(
        'Se acabó el tiempo: ${game.players[game.currentPlayerIndex].name} '
        'pierde el turno (error ${before + 1}).',
      );
    }
    _refresh();
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _selectedKey = null;
      if (game.isGameOver) {
        _hint = '¡${game.players[game.winnerIndex!].name} ganó!';
      } else if (game.pendingBonus > 0) {
        _hint = '¡Comiste! +10 para UNA sola pieza.';
      } else if (game.canRoll) {
        _hint = 'Turno de ${game.currentPlayer.name}: tira los dados.';
      } else if (_legalMoves.isEmpty) {
        _hint = 'Sin jugada legal: termina el turno.';
      } else {
        _hint = 'Toca una pieza con borde blanco y elige el movimiento.';
      }
    });
    _maybeShowWinner();
    _runCpuTurn();
  }

  void _maybeShowWinner() {
    if (!game.isGameOver || _winnerShown) return;
    _winnerShown = true;
    final winner = game.players[game.winnerIndex!];
    final screenContext = context;
    Future.microtask(() {
      if (!mounted) return;
      showPoleanaDialog<void>(
        // ignore: use_build_context_synchronously
        context: screenContext,
        title: '¡VICTORIA!',
        barrierDismissible: false,
        content: Text(
          '${winner.name} sacó sus 4 fichas de la cárcel y las llevó a la meta.',
          textAlign: TextAlign.center,
        ),
        actions: [
          PoleanaButton(
            label: 'Jugar de nuevo',
            variant: PoleanaButtonVariant.success,
            height: 60,
            onPressed: () {
              Navigator.pop(screenContext);
              _restart();
            },
          ),
          PoleanaButton(
            label: 'Ver resultados',
            variant: PoleanaButtonVariant.primary,
            height: 60,
            onPressed: () async {
              Navigator.pop(screenContext);
              final again = await Navigator.push<bool>(
                screenContext,
                MaterialPageRoute(
                  builder: (_) => ResultsScreen(
                    winnerName: winner.name,
                    entries: game.players
                        .map((p) => ResultEntry(
                              name: p.name,
                              color: p.color,
                              freeCount: p.freeCount,
                            ))
                        .toList(),
                  ),
                ),
              );
              if (again == true && mounted) _restart();
            },
          ),
          PoleanaButton(
            label: 'Volver al menú',
            variant: PoleanaButtonVariant.navy,
            height: 60,
            onPressed: () {
              Navigator.pop(screenContext);
              Navigator.pop(screenContext);
            },
          ),
        ],
      );
    });
  }

  void _restart() {
    setState(() {
      game = _newGame();
      game.performFullDraw();
      _log.clear();
      _selectedKey = null;
      _winnerShown = false;
      _drawShown = false;
      _displayDie1 = 1;
      _displayDie2 = 1;
      _addLog('Nueva partida. Empieza ${game.currentPlayer.name}.');
    });
    _showDrawResult();
    _refresh();
  }

  Future<void> _humanRoll() async {
    if (_rolling || game.currentPlayer.isCpu) return;
    if (!game.canRoll) return;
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
    _addLog(
      '${game.currentPlayer.name} tiró $_displayDie1 y $_displayDie2'
      '${game.lastRollWasDouble ? ' (dobles: tira de nuevo si juegas todo)' : ''}.',
    );
    setState(() => _rolling = false);
    // Sin jugada legal tras tirar: reloj de 20 s para pasar.
    if (!game.isGameOver && game.legalMoves().isEmpty) {
      game.startPassClock();
      _addLog('Sin jugada legal: 20 s para terminar el turno.');
    }
    _refresh();
  }

  Future<void> _runCpuTurn() async {
    if (_cpuBusy) return;
    if (game.isGameOver || !game.currentPlayer.isCpu) return;
    _cpuBusy = true;
    try {
      while (mounted &&
          !game.isGameOver &&
          game.currentPlayer.isCpu) {
        await Future.delayed(const Duration(milliseconds: 700));
        if (!mounted || game.isGameOver || !game.currentPlayer.isCpu) {
          break;
        }
        if (game.canRoll) {
          setState(() => _rolling = true);
          for (var i = 0; i < 4; i++) {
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
          _addLog(
            '${game.currentPlayer.name} tiró $_displayDie1 y $_displayDie2.',
          );
          setState(() => _rolling = false);
          _refresh();
          if (game.legalMoves().isEmpty && !game.canRoll) {
            _addLog('La CPU no tiene jugada, el turno pasa.');
            await Future.delayed(const Duration(milliseconds: 900));
            if (!mounted || game.isGameOver) break;
            game.passTurn();
            _refresh();
          }
        } else {
          final move = chooseCpuMove(game);
          if (move == null) {
            game.passTurn();
            _refresh();
            continue;
          }
          await Future.delayed(const Duration(milliseconds: 500));
          if (!mounted || game.isGameOver) break;
          _applyMove(move, byCpu: true);
        }
      }
    } finally {
      _cpuBusy = false;
    }
  }

  void _applyMove(Move move, {bool byCpu = false}) {
    final player = game.currentPlayer;
    final wasCapture = move.isCapture;
    game.applyMove(move);
    var text = '${player.name}: ${move.label}';
    if (move.kind == MoveKind.move || move.kind == MoveKind.bonus) {
      text += ' (${move.steps})';
    }
    if (wasCapture) text += ' ¡Comió una pieza! +10.';
    _addLog(text);
    _refresh();
    if (wasCapture && !byCpu && mounted && !game.isGameOver) {
      _showCaptureDialog();
    }
  }

  void _showCaptureDialog() {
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

  Future<void> _onPieceTap(int playerIndex, int pieceId) async {
    if (game.isGameOver || game.currentPlayer.isCpu) return;
    if (playerIndex != game.currentPlayerIndex) return;
    if (game.canRoll) {
      setState(() => _hint = 'Primero toca "Lanzar dados".');
      return;
    }
    final key = '$playerIndex-$pieceId';
    final movesForPiece =
        _legalMoves.where((m) => m.pieceIds.contains(pieceId)).toList();
    if (movesForPiece.isEmpty) {
      setState(() => _hint = 'Esa pieza no se puede mover ahora.');
      return;
    }
    // Elegir una ficha con opción legal reinicia el reloj (v3.3).
    game.resetActionClock();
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
    final moves = _bonusMoves;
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

  void _showPause() {
    showPoleanaDialog<void>(
      context: context,
      title: 'Pausa',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PoleanaButton(
            label: 'Reanudar',
            variant: PoleanaButtonVariant.primary,
            height: 60,
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(height: 10),
          PoleanaButton(
            label: 'Opciones',
            variant: PoleanaButtonVariant.ghost,
            height: 60,
            onPressed: () {
              Navigator.pop(context);
              showPoleanaOptionsSheet(context);
            },
          ),
          const SizedBox(height: 16),
          const SoundPrefsSliders(),
        ],
      ),
      actions: [
        PoleanaButton(
          label: 'Salir',
          variant: PoleanaButtonVariant.danger,
          height: 60,
          onPressed: () {
            Navigator.pop(context);
            Navigator.pop(context);
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = game.currentPlayer;
    final clockLeft = game.clockSecondsLeft;
    final canRoll = game.canRoll &&
        !game.currentPlayer.isCpu &&
        !_rolling &&
        !game.isGameOver;
    final noLegalMoves = !game.canRoll &&
        _legalMoves.isEmpty &&
        !game.currentPlayer.isCpu &&
        !game.isGameOver;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Poleana'),
        actions: [
          IconButton(
            icon: const Icon(Icons.pause),
            tooltip: 'Pausa',
            onPressed: _showPause,
          ),
          IconButton(
            icon: const Icon(Icons.help_outline),
            tooltip: 'Cómo se juega',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RulesScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reiniciar',
            onPressed: _restart,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _playersRow(),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TurnChip(
                    playerName: current.name,
                    color: current.color,
                  ),
                ),
                const SizedBox(width: 8),
                DiceChip(die1: game.die1, die2: game.die2),
              ],
            ),
            const SizedBox(height: 10),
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
            if (clockLeft != null && !game.currentPlayer.isCpu) ...[
              const SizedBox(height: 8),
              Text(
                '⏱ $clockLeft s',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: PoleanaColors.muted,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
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
                      border: Border.all(color: PoleanaColors.green),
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
              variant: PoleanaButtonVariant.primary,
              icon: Icons.casino,
              onPressed: canRoll ? _humanRoll : null,
            ),
            if (game.pendingBonus > 0 &&
                !game.currentPlayer.isCpu &&
                !game.isGameOver) ...[
              const SizedBox(height: 12),
              PoleanaButton(
                label: 'Mover +10 casillas',
                variant: PoleanaButtonVariant.warning,
                icon: Icons.add_circle,
                onPressed: _bonusMoves.isEmpty ? null : _showBonusSheet,
              ),
              const SizedBox(height: 8),
              const Text(
                'Captura especial: elige una ficha para jugar el +10.',
                textAlign: TextAlign.center,
                style: TextStyle(color: PoleanaColors.muted),
              ),
            ],
            if (_policeMoves.isNotEmpty &&
                !game.currentPlayer.isCpu &&
                !game.isGameOver) ...[
              const SizedBox(height: 12),
              PoleanaButton(
                label: 'Policía (casilla 3)',
                variant: PoleanaButtonVariant.navy,
                icon: Icons.local_police,
                height: 60,
                onPressed: _showPoliceSheet,
              ),
            ],
            if (noLegalMoves) ...[
              const SizedBox(height: 12),
              PoleanaButton(
                label: 'Terminar turno',
                variant: PoleanaButtonVariant.ghost,
                onPressed: () {
                  game.passTurn();
                  _addLog('Turno de ${game.currentPlayer.name}.');
                  _refresh();
                },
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
                children: _log.isEmpty
                    ? [
                        const Text(
                          'Sin jugadas todavía.',
                          style: TextStyle(color: PoleanaColors.muted),
                        )
                      ]
                    : _log
                        .map((e) => Padding(
                              padding:
                                  const EdgeInsets.only(bottom: 4),
                              child: Text(
                                '• $e',
                                style: const TextStyle(
                                    color: PoleanaColors.creamAlt),
                              ),
                            ))
                        .toList(),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Pista: la salida y la captura son obligatorias. '
              'Las piezas con borde blanco se pueden mover.',
              textAlign: TextAlign.center,
              style: TextStyle(color: PoleanaColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _playersRow() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: game.players.map((p) {
        final isCurrent =
            game.players.indexOf(p) == game.currentPlayerIndex;
        final freeCount = p.pieces.where((pc) => pc.isFree).length;
        final color = playerColorValue(p.color);
        return Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                '${p.name}  •  meta $freeCount/4'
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
