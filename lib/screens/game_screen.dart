import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../board3d/board3d_view.dart';
import '../board3d/board_protocol.dart';
import '../game/cpu_ai.dart';
import '../game/poleana_engine.dart';
import '../game/local_stats.dart';
import '../theme/wood_theme.dart';
import '../widgets/board_widget.dart';
import '../widgets/dice_widget.dart';
import 'home_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.configs, this.allow3d = true, this.sound = true, this.haptics = true});

  final List<PlayerConfig> configs;

  /// Si es false se usa siempre el tablero 2D (tests y respaldo).
  final bool allow3d;
  final bool sound;
  final bool haptics;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late PoleanaGame game;
  final _random = Random();
  final _board = Board3DController();
  final List<String> _log = [];
  String? _selectedKey;
  List<Move> _sentMoves = [];
  bool _busy = false;
  bool _cpuBusy = false;
  bool _winnerShown = false;
  late bool _sound;
  late bool _haptics;
  int _gameEpoch = 0;

  bool _isCurrentOperation(int epoch) => mounted && epoch == _gameEpoch;
  late bool _use3d;
  late bool _followTurn;
  int _displayDie1 = 1;
  int _displayDie2 = 1;
  String _hint = 'Toca "Tirar los dados" para empezar.';

  PlayerColor get _viewer => game.players
      .firstWhere((p) => !p.isCpu, orElse: () => game.players.first)
      .color;

  bool get _board3dActive => _use3d && _board.ready;

  @override
  void initState() {
    super.initState();
    game = PoleanaGame(configs: widget.configs);
    _use3d = widget.allow3d && board3dSupported;
    _followTurn = true;
    _sound = widget.sound;
    _haptics = widget.haptics;
    _addLog('Empieza ${game.currentPlayer.name}.');
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  void _addLog(String text) {
    _log.insert(0, text);
    if (_log.length > 40) _log.removeRange(40, _log.length);
  }

  List<Move> get _legalMoves => game.canRoll ? [] : game.legalMoves();

  bool get _humanTurn => !game.isGameOver && !game.currentPlayer.isCpu;

  bool get _interactive => _humanTurn && !_busy && !game.canRoll;

  Set<String> get _legalPieceKeys => !_interactive
      ? {}
      : {
          for (final m in _legalMoves)
            for (final id in m.pieceIds)
              pieceKey(game.currentPlayerIndex, id),
        };

  List<Move> get _selectedMoves {
    if (_selectedKey == null || !_interactive) return [];
    final id = int.parse(_selectedKey!.split('-')[1]);
    return _legalMoves.where((m) => m.pieceIds.contains(id)).toList();
  }

  // ---------------- Tablero 3D ----------------
  void _sendSetup() {
    _board.send(encodeSetup(game,
        viewer: _viewer, followTurn: _followTurn, sound: _sound));
  }

  void _sendState() {
    if (!_board3dActive) return;
    _sentMoves = _legalMoves;
    _board.send(encodeState(game,
        moves: _sentMoves,
        interactive: _interactive,
        selectedKey: _selectedKey));
  }

  void _onBoardEvent(BoardEvent e) {
    switch (e) {
      case BoardReady():
        _sendSetup();
        _sendState();
        setState(() {});
      case BoardPieceTap(:final playerIndex, :final pieceId):
        _onPieceTap(playerIndex, pieceId);
      case BoardChooseMove(:final moveIndex):
        if (!_interactive || moveIndex < 0 || moveIndex >= _sentMoves.length) {
          return;
        }
        final move = _sentMoves[moveIndex];
        if (_legalMoves.contains(move)) _playMove(move);
      default:
        break;
    }
  }

  void _onBoardUnavailable(String reason) {
    if (!mounted) return;
    setState(() => _use3d = false);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Este teléfono no puede mostrar el 3D. '
          'Seguimos con el tablero 2D.'),
    ));
  }

  // ---------------- Flujo de la partida ----------------
  void _refresh() {
    if (!mounted) return;
    setState(() {
      if (game.isGameOver) {
        _hint = '¡${game.players[game.winnerIndex!].name} ganó!';
      } else if (game.currentPlayer.isCpu) {
        _hint = '${game.currentPlayer.name} está pensando…';
      } else if (game.needsBonusMove) {
        _hint = '¡Comiste! +10 para UNA sola ficha.';
      } else if (game.canRoll) {
        _hint = '${game.currentPlayer.name}: tira los dados.';
      } else if (_legalMoves.isEmpty) {
        _hint = 'Sin jugada legal.';
      } else if (_selectedKey == null) {
        _hint = 'Toca una ficha iluminada.';
      } else {
        _hint = 'Elige el destino o una opción.';
      }
    });
    _sendState();
    _maybeShowWinner();
    _runCpuTurn();
  }

  Future<void> _doRoll() async {
    if (_busy || !game.canRoll || game.isGameOver) return;
    final epoch = _gameEpoch;
    setState(() {
      _busy = true;
      _selectedKey = null;
    });
    _sendState();
    game.rollDice();
    final d1 = game.die1!;
    final d2 = game.die2!;
    if (_board3dActive) {
      await _board.animate((id) => encodeRoll(id, d1, d2));
    } else {
      for (var i = 0; i < 5; i++) {
        if (!_isCurrentOperation(epoch)) return;
        setState(() {
          _displayDie1 = _random.nextInt(6) + 1;
          _displayDie2 = _random.nextInt(6) + 1;
        });
        await Future.delayed(const Duration(milliseconds: 90));
      }
    }
    if (!_isCurrentOperation(epoch)) return;
    _displayDie1 = d1;
    _displayDie2 = d2;
    _addLog('${game.currentPlayer.name} tiró $d1 y $d2'
        '${game.lastRollWasDouble ? ' (dobles: tira de nuevo)' : ''}.');
    _busy = false;
    if (game.legalMoves().isEmpty && !game.canRoll) {
      _busy = true;
      _refresh();
      _addLog('Sin jugada legal, el turno pasa.');
      await Future.delayed(const Duration(milliseconds: 1100));
      if (!_isCurrentOperation(epoch)) return;
      _busy = false;
      if (!game.isGameOver && !game.canRoll && game.legalMoves().isEmpty) {
        game.passTurn();
      }
    }
    _refresh();
  }

  Future<void> _playMove(Move move) async {
    if (_busy || game.isGameOver) return;
    final epoch = _gameEpoch;
    final activeGame = game;
    setState(() {
      _busy = true;
      _selectedKey = null;
    });
    final player = activeGame.currentPlayer;
    // El texto debe calcularse antes de consumir los dados y cambiar turno.
    final moveLabel = moveChipLabel(game, move);
    if (_board3dActive) {
      _sendState();
      await _board.animate((id) => encodeMove(id, activeGame, move));
    }
    if (!_isCurrentOperation(epoch) || !identical(game, activeGame)) return;
    game.applyMove(move);
    var text = '${player.name}: $moveLabel';
    if (move.isCapture) text += ' ¡Capturado! +10.';
    _addLog(text);
    if (move.isCapture && _haptics) HapticFeedback.mediumImpact();
    if (move.isCapture && !player.isCpu && mounted) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Row(children: [
            const Icon(Icons.local_police_rounded, color: Wood.danger),
            const SizedBox(width: 9),
            Text('¡Capturado!', style: woodTitleStyle.copyWith(fontSize: 23)),
          ]),
          content: Text(
            game.pendingBonus > 0
                ? 'El prisionero rival vuelve a su cárcel. Tienes una bonificación de +10 para una sola ficha.'
                : 'El prisionero rival vuelve a su cárcel. Continúa con tu jugada.',
            style: const TextStyle(color: Wood.muted, height: 1.45),
          ),
          actions: [
            AmberButton(
              label: 'Continuar',
              onPressed: () => Navigator.pop(dialogContext),
            ),
          ],
        ),
      );
    }
    if (!_isCurrentOperation(epoch) || !identical(game, activeGame)) return;
    _busy = false;
    _refresh();
  }

  Future<void> _runCpuTurn() async {
    if (_cpuBusy || _busy) return;
    final epoch = _gameEpoch;
    if (game.isGameOver || !game.currentPlayer.isCpu) return;
    _cpuBusy = true;
    try {
      while (_isCurrentOperation(epoch) && !game.isGameOver && game.currentPlayer.isCpu) {
        await Future.delayed(const Duration(milliseconds: 700));
        if (!_isCurrentOperation(epoch) || game.isGameOver || !game.currentPlayer.isCpu) break;
        if (game.canRoll) {
          // Mantener el candado durante _doRoll: _refresh() se ejecuta
          // dentro de esa operación y no debe iniciar otro bucle de CPU.
          await _doRoll();
        } else {
          final move = chooseCpuMove(game);
          if (move == null) {
            game.passTurn();
            _refresh();
            continue;
          }
          await Future.delayed(const Duration(milliseconds: 450));
          if (!_isCurrentOperation(epoch) || game.isGameOver) break;
          // _playMove también llama a _refresh(); el candado evita
          // que ese refresh duplique la ejecución del turno de CPU.
          await _playMove(move);
        }
      }
    } finally {
      if (_isCurrentOperation(epoch)) _cpuBusy = false;
    }
  }

  void _onPieceTap(int playerIndex, int pieceId) {
    if (!_humanTurn || _busy) return;
    if (_haptics) HapticFeedback.selectionClick();
    if (playerIndex != game.currentPlayerIndex) return;
    if (game.canRoll) {
      setState(() => _hint = 'Primero tira los dados.');
      return;
    }
    var id = pieceId;
    var moves = _legalMoves.where((m) => m.pieceIds.contains(id)).toList();
    // En la cárcel, cualquier ficha sirve para elegir la salida.
    if (moves.isEmpty && game.currentPlayer.pieces[pieceId].inJail) {
      final exit = _legalMoves.where((m) =>
          game.currentPlayer.pieces[m.pieceIds.first].inJail);
      if (exit.isNotEmpty) {
        id = exit.first.pieceIds.first;
        moves = exit.toList();
      }
    }
    if (moves.isEmpty) {
      setState(() => _hint = 'Esa ficha no se puede mover ahora.');
      return;
    }
    final key = pieceKey(playerIndex, id);
    _selectedKey = _selectedKey == key ? null : key;
    _refresh();
  }

  void _maybeShowWinner() {
    if (!game.isGameOver || _winnerShown) return;
    _winnerShown = true;
    final winner = game.players[game.winnerIndex!];
    LocalStats.recordGame(game.players, game.winnerIndex!);
    final epoch = _gameEpoch;
    Future.delayed(const Duration(milliseconds: 900), () {
      if (!_isCurrentOperation(epoch)) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => _WinDialog(
          winner: winner,
          onHome: () {
            Navigator.pop(context);
            Navigator.pop(context);
          },
          onAgain: () {
            Navigator.pop(context);
            _restart();
          },
        ),
      );
    });
  }

  void _restart() {
    _gameEpoch++;
    _cpuBusy = false;
    _board.cancelPendingAnimations();
    setState(() {
      game = PoleanaGame(configs: widget.configs);
      _log.clear();
      _selectedKey = null;
      _winnerShown = false;
      _busy = false;
      _displayDie1 = 1;
      _displayDie2 = 1;
      _addLog('Nueva partida. Empieza ${game.currentPlayer.name}.');
    });
    _sendSetup();
    _refresh();
  }

  void _toggleSound() {
    setState(() => _sound = !_sound);
    _board.send({'type': 'options', 'sound': _sound});
  }

  void _toggleHaptics() {
    setState(() => _haptics = !_haptics);
    if (_haptics) HapticFeedback.selectionClick();
  }

  void _onMenu(String value) {
    switch (value) {
      case 'view':
        setState(() => _use3d = !_use3d);
        if (!_use3d) _board.ready = false;
      case 'follow':
        setState(() => _followTurn = !_followTurn);
        _board.send({'type': 'options', 'followTurn': _followTurn});
      case 'pause':
        _showPause();
      case 'rules':
        Navigator.push(context,
            MaterialPageRoute(builder: (_) => const RulesScreen()));
      case 'new':
        _restart();
    }
  }

  void _showPause() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Row(children: [
          const Icon(Icons.pause_circle_filled, color: Wood.amber),
          const SizedBox(width: 10),
          Text('Pausa', style: woodTitleStyle.copyWith(fontSize: 25)),
        ]),
        content: const Text('La partida está detenida. Puedes reanudar o volver al menú.',
          style: TextStyle(color: Wood.muted, height: 1.4)),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _showHistory();
            },
            child: const Text('Historial'),
          ),
          OutlinedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.pop(context);
            },
            child: const Text('Salir'),
          ),
          AmberButton(
            label: 'Reanudar',
            icon: Icons.play_arrow_rounded,
            onPressed: () => Navigator.pop(dialogContext),
          ),
        ],
      ),
    );
  }

  void _showHistory() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Wood.panel,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: ListView(
          key: const ValueKey('history-sheet'),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            const Text('HISTORIAL', style: woodLabelStyle),
            const SizedBox(height: 8),
            for (final e in _log)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(e, style: const TextStyle(color: Wood.muted)),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _gameEpoch++;
    _board.cancelPendingAnimations();
    super.dispose();
  }

  // ---------------- UI ----------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WoodBackground(
        child: SafeArea(
          child: Column(
            children: [
              _topBar(),
              _scoreRow(),
              const SizedBox(height: 8),
              Expanded(child: _boardArea()),
              _panel(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    final current = game.currentPlayer;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      child: Row(
        children: [
          IconButton(
            key: const ValueKey('game-back-button'),
            icon: const Icon(Icons.arrow_back_ios_new, size: 20),
            onPressed: _showPause,
          ),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Wood.chipBg.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: colorFor(current.color), width: 1.5),
              ),
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: colorFor(current.color),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Turno · ${current.name}',
                      key: const ValueKey('turn-banner'),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, color: Wood.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('haptics-toggle-button'),
            tooltip: _haptics ? 'Vibración: sí' : 'Vibración: no',
            icon: Icon(_haptics ? Icons.vibration : Icons.phone_android),
            onPressed: _toggleHaptics,
          ),
          IconButton(
            key: const ValueKey('sound-toggle-button'),
            tooltip: _sound ? 'Sonido: sí' : 'Sonido: no',
            icon: Icon(_sound ? Icons.volume_up : Icons.volume_off),
            onPressed: _toggleSound,
          ),
          PopupMenuButton<String>(
            key: const ValueKey('game-menu-button'),
            icon: const Icon(Icons.more_vert),
            onSelected: _onMenu,
            itemBuilder: (_) => [
              if (board3dSupported && widget.allow3d)
                PopupMenuItem(
                  value: 'view',
                  child: Text(_use3d ? 'Ver tablero 2D' : 'Ver tablero 3D'),
                ),
              if (_use3d)
                CheckedPopupMenuItem(
                  value: 'follow',
                  checked: _followTurn,
                  child: const Text('Cámara sigue el turno'),
                ),
              const PopupMenuItem(value: 'pause', child: Text('Pausa')),
              const PopupMenuItem(value: 'rules', child: Text('Cómo se juega')),
              const PopupMenuItem(value: 'new', child: Text('Nueva partida')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _scoreRow() {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          for (final p in game.players)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _scoreChip(p),
            ),
        ],
      ),
    );
  }

  Widget _scoreChip(Player p) {
    final isCurrent = p.playerIndex == game.currentPlayerIndex;
    return AnimatedContainer(
      key: ValueKey('score-${p.color.name}'),
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Wood.chipBg.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: isCurrent ? Wood.gold : Wood.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
                color: colorFor(p.color), shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            '${p.color.label} · ${pieceTypeLabel[p.color]}  '
            'libres ${p.freeCount}/4',
            style: TextStyle(
              fontSize: 13,
              color: isCurrent ? Wood.ink : Wood.muted,
              fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _boardArea() {
    if (_use3d) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Board3DView(
                controller: _board,
                onEvent: _onBoardEvent,
                onUnavailable: _onBoardUnavailable,
              ),
              if (!_board.ready)
                const IgnorePointer(
                  child: ColoredBox(
                    color: Wood.bg,
                    child: Center(
                      child: Text('Preparando el tablero 3D…',
                          style: TextStyle(color: Wood.gold)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: AspectRatio(
          aspectRatio: 1,
          child: FittedBox(
            child: SizedBox(
              width: 360,
              height: 360,
              child: BoardWidget(
                game: game,
                legalPieceKeys: _legalPieceKeys,
                selectedKey: _selectedKey,
                onPieceTap: _onPieceTap,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _panel() {
    final canRoll = game.canRoll && _humanTurn && !_busy;
    final dice = game.remainingDice;
    final showDice2d = !_use3d;
    String sum;
    if (game.die1 == null) {
      sum = 'Sin tirar';
    } else {
      sum = '${game.die1} + ${game.die2} = ${game.die1! + game.die2!}';
    }
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Wood.panel.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Wood.line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (showDice2d) ...[
                DiceWidget(value: _displayDie1, size: 44),
                const SizedBox(width: 8),
                DiceWidget(value: _displayDie2, size: 44),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(sum,
                        key: const ValueKey('dice-sum-label'),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: Wood.ink)),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        for (final d in dice) _token('Dado $d', false),
                        if (game.pendingBonus > 0)
                          _token('Bonus +${game.pendingBonus}', true),
                        if (dice.isEmpty && game.pendingBonus == 0)
                          const Text('por jugar: —',
                              style: TextStyle(
                                  color: Wood.muted, fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 150,
                child: AmberButton(
                  key: const ValueKey('roll-dice-button'),
                  label: _busy && game.die1 == null
                      ? 'Tirando…'
                      : 'Tirar los dados',
                  icon: Icons.casino,
                  onPressed: canRoll ? _doRoll : null,
                ),
              ),
            ],
          ),
          if (_selectedMoves.any((m) => m.pieceIds.length == 2)) ...[
            const SizedBox(height: 8),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('TORRE DE 2 · ¿CÓMO QUIERES MOVERLOS?',
                style: TextStyle(color: Wood.gold, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.0)),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            height: 44,
            child: _selectedMoves.isEmpty
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: Text(_hint,
                        key: const ValueKey('game-hint'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Wood.ink)),
                  )
                : ListView(
                    key: const ValueKey('move-options'),
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final m in _selectedMoves)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _moveChip(m),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 6),
          InkWell(
            key: const ValueKey('history-button'),
            onTap: _showHistory,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.history, size: 16, color: Wood.gold),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _log.isEmpty ? 'Sin jugadas todavía.' : _log.first,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(color: Wood.muted, fontSize: 13),
                    ),
                  ),
                  const Icon(Icons.expand_less, size: 18, color: Wood.muted),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _token(String text, bool bonus) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFF170E07),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: bonus ? Wood.gold : Wood.line),
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: bonus ? Wood.gold : Wood.ink)),
    );
  }

  Widget _moveChip(Move m) {
    final label = moveChipLabel(game, m);
    return Material(
      color: Wood.chipBg,
      shape: StadiumBorder(
        side: BorderSide(
            color: m.isCapture ? Wood.danger : Wood.amber.withValues(alpha: 0.7)),
      ),
      child: InkWell(
        key: ValueKey('move-chip-${m.kind.name}-${m.steps}-${m.targetProgress}'),
        customBorder: const StadiumBorder(),
        onTap: () => _playMove(m),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(label,
              style: const TextStyle(
                  color: Wood.ink, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}

class _WinDialog extends StatelessWidget {
  const _WinDialog(
      {required this.winner, required this.onHome, required this.onAgain});

  final Player winner;
  final VoidCallback onHome;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: colorFor(winner.color),
                shape: BoxShape.circle,
                border: Border.all(color: Wood.gold, width: 3),
              ),
              child: const Icon(Icons.emoji_events, color: Colors.white),
            ),
            const SizedBox(height: 16),
            Text('¡${winner.name} ganó!',
                key: const ValueKey('win-title'),
                textAlign: TextAlign.center,
                style: woodTitleStyle.copyWith(fontSize: 24)),
            const SizedBox(height: 8),
            Text(
              'Sacó sus 4 fichas (${pieceTypeLabel[winner.color]}) a la meta.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Wood.muted),
            ),
            const SizedBox(height: 20),
            AmberButton(
                key: const ValueKey('play-again-button'),
                label: 'Jugar otra vez',
                onPressed: onAgain),
            const SizedBox(height: 10),
            OutlinedButton(
              key: const ValueKey('back-home-button'),
              onPressed: onHome,
              child: const Text('Volver al inicio'),
            ),
          ],
        ),
      ),
    );
  }
}
