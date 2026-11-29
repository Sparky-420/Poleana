import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../game/cpu_ai.dart';
import '../game/poleana_engine.dart';
import '../widgets/board_widget.dart';
import '../widgets/dice_widget.dart';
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
  String _hint = 'Toca "Tirar" para empezar.';

  @override
  void initState() {
    super.initState();
    game = PoleanaGame(configs: widget.configs);
    _addLog('Empieza ${game.currentPlayer.name}.');
    WidgetsBinding.instance.addPostFrameCallback((_) => _runCpuTurn());
  }

  void _addLog(String text) {
    _log.insert(0, text);
    if (_log.length > 6) _log.removeRange(6, _log.length);
  }

  List<Move> get _legalMoves =>
      game.canRoll ? [] : game.legalMoves();

  Set<String> get _legalPieceKeys {
    final keys = <String>{};
    for (final m in _legalMoves) {
      for (final id in m.pieceIds) {
        keys.add('${game.currentPlayerIndex}-$id');
      }
    }
    return keys;
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _selectedKey = null;
      if (game.isGameOver) {
        _hint = '¡${game.players[game.winnerIndex!].name} ganó!';
      } else if (game.needsBonusMove) {
        _hint = '¡Comiste! +10 para UNA sola ficha.';
      } else if (game.canRoll) {
        _hint = 'Turno de ${game.currentPlayer.name}: tira los dados.';
      } else if (_legalMoves.isEmpty) {
        _hint = 'Sin jugada legal.';
      } else {
        _hint = 'Toca una ficha con borde dorado y elige el movimiento.';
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
      game = PoleanaGame(configs: widget.configs);
      _log.clear();
      _selectedKey = null;
      _winnerShown = false;
      _displayDie1 = 1;
      _displayDie2 = 1;
      _addLog('Nueva partida. Empieza ${game.currentPlayer.name}.');
    });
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
      '${game.lastRollWasDouble ? ' (dobles: tira de nuevo)' : ''}.',
    );
    setState(() => _rolling = false);
    _refresh();
    if (!game.isGameOver && !game.canRoll && _legalMoves.isEmpty) {
      _addLog('Sin jugada legal, el turno pasa.');
      _refresh();
      await Future.delayed(const Duration(milliseconds: 1100));
      if (!mounted || game.isGameOver || !game.canRoll) return;
      // Solo pasar si sigue sin jugada (no se ha movido nada).
      game.passTurn();
      _addLog('Turno de ${game.currentPlayer.name}.');
      _refresh();
    }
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
    if (wasCapture) text += ' ¡Comió una ficha! +10.';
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
      setState(() => _hint = 'Esa ficha no se puede mover ahora.');
      return;
    }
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
                color: colorFor(current.color).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colorFor(current.color)),
              ),
              child: Text(
                'Turno: ${current.name}  •  $_hint',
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
                    backgroundColor: Colors.green.shade700,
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
                  'Bonus +10 pendiente: muévelo con UNA ficha.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade800,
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
              'Pista: golpear (comer) > salir > avanzar. '
              'Las fichas con borde dorado se pueden mover.',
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
        final isCurrent = p.playerIndex == game.currentPlayerIndex;
        return Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isCurrent
                ? colorFor(p.color).withValues(alpha: 0.18)
                : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isCurrent ? colorFor(p.color) : Colors.grey.shade300,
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
                  color: colorFor(p.color),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${p.name}  •  libres ${p.freeCount}/4',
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
