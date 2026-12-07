// Pantalla de partida local / contra CPU — Reglamento v3.3.
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../game/cpu_ai.dart';
import '../game/poleana_engine.dart';
import '../widgets/board_widget.dart';
import '../widgets/chess_theme.dart';
import '../widgets/dice_widget.dart';
import '../widgets/piece_cards.dart';
import '../widgets/player_colors.dart';
import 'home_screen.dart';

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
  String _hint = 'Toca "Tirar" para empezar.';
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
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => AlertDialog(
        title: const Text('Sorteo inicial'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ...lines.map((l) => Text('• $l')),
            const SizedBox(height: 8),
            Text(
              'Empieza ${game.currentPlayer.name}.',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Jugar'),
          ),
        ],
      ),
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
        _hint = 'Sin jugada legal: pasa el turno.';
      } else {
        _hint = 'Toca una pieza con borde dorado y elige el movimiento.';
      }
    });
    _maybeShowWinner();
    _runCpuTurn();
  }

  void _maybeShowWinner() {
    if (!game.isGameOver || _winnerShown) return;
    _winnerShown = true;
    final winner = game.players[game.winnerIndex!];
    Future.microtask(() {
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          title: Text('¡${winner.name} ganó!'),
          content: Text(
            '${winner.name} sacó sus 4 fichas de la cárcel y las llevó a la meta.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: const Text('Volver al inicio'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _restart();
              },
              child: const Text('Jugar de nuevo'),
            ),
          ],
        ),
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
      _addLog('Sin jugada legal: 20 s para pasar.');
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
  }

  void _onPieceTap(int playerIndex, int pieceId) {
    if (game.isGameOver || game.currentPlayer.isCpu) return;
    if (playerIndex != game.currentPlayerIndex) return;
    if (game.canRoll) {
      setState(() => _hint = 'Primero toca "Tirar".');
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
    setState(() {
      _selectedKey = _selectedKey == key ? null : key;
    });
  }

  List<Move> get _selectedMoves {
    if (_selectedKey == null) return [];
    final parts = _selectedKey!.split('-');
    final pieceId = int.parse(parts[1]);
    return _legalMoves.where((m) => m.pieceIds.contains(pieceId)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final current = game.currentPlayer;
    final clockLeft = game.clockSecondsLeft;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Poleana'),
        actions: [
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
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: WoodPalette.cell,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: WoodPalette.frame, width: 2),
              ),
              child: Text(
                'Turno: ${current.name}  •  $_hint'
                '${clockLeft != null && !game.currentPlayer.isCpu ? '  ⏱ $clockLeft s' : ''}',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 10),
            BoardWidget(
              game: game,
              legalPieceKeys: _legalPieceKeys,
              selectedKey: _selectedKey,
              onPieceTap: _onPieceTap,
            ),
            const SizedBox(height: 12),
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
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.green.shade100,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.green),
                    ),
                    child: Text(
                      'Suma: ${game.die1! + game.die2!}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: game.canRoll &&
                          !game.currentPlayer.isCpu &&
                          !_rolling
                      ? _humanRoll
                      : null,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 28, vertical: 16),
                    backgroundColor: WoodPalette.frame,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(_rolling ? 'Tirando…' : 'Tirar',
                      style: const TextStyle(fontSize: 20)),
                ),
              ],
            ),
            if (game.pendingBonus > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Bonus +10 pendiente: muévelo con UNA pieza.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: WoodPalette.frame,
                  ),
                ),
              ),
            if (_selectedMoves.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Elige el movimiento:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _selectedMoves.map((m) {
                  var label = m.label;
                  if (m.kind == MoveKind.move) {
                    label = 'Mover ${m.steps}'
                        '${m.steps == (game.die1 ?? 0) + (game.die2 ?? 0) ? ' (suma)' : ''}';
                  }
                  if (m.kind == MoveKind.bonus) label = 'Bonus +10';
                  if (m.isCapture) label += ' ¡come!';
                  return ElevatedButton(
                    onPressed: () => _applyMove(m),
                    child: Text(label),
                  );
                }).toList(),
              ),
            ],
            if (_policeMoves.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Policía (casilla 3):',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _policeMoves.map((m) {
                  return ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo.shade700,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => _applyMove(m),
                    child: Text(m.label),
                  );
                }).toList(),
              ),
            ],
            if (!game.canRoll &&
                _legalMoves.isEmpty &&
                !game.currentPlayer.isCpu &&
                !game.isGameOver) ...[
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  game.passTurn();
                  _addLog('Turno de ${game.currentPlayer.name}.');
                  _refresh();
                },
                child: const Text('Pasar turno'),
              ),
            ],
            const SizedBox(height: 12),
            const Text('Fichas',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            PieceCards(game: game),
            const SizedBox(height: 12),
            const Text('Registro',
                style: TextStyle(fontWeight: FontWeight.bold)),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _log.isEmpty
                      ? [const Text('Sin jugadas todavía.')]
                      : _log.map((e) => Text('• $e')).toList(),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Pista: la salida y la captura son obligatorias. '
              'Las piezas con borde dorado se pueden mover.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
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
                ? color.withValues(alpha: 0.18)
                : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isCurrent ? color : Colors.grey.shade300,
              width: isCurrent ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.black45),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${p.name}  •  meta $freeCount/4'
                '${p.errors > 0 ? '  •  errores ${p.errors}' : ''}',
                style: TextStyle(
                    fontWeight:
                        isCurrent ? FontWeight.bold : FontWeight.normal),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
