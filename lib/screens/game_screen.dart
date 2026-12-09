import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../board3d/board3d_view.dart';
import '../board3d/board_protocol.dart';
import '../game/cpu_ai.dart';
import '../game/poleana_engine.dart';
import '../theme/wood_theme.dart';
import '../widgets/board_widget.dart';
import '../widgets/player_colors.dart';
import '../widgets/dice_widget.dart';
import 'home_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.configs,
    this.policeEnabled = false,
    this.allow3d = true,
  });

  final List<PlayerConfig> configs;
  final bool policeEnabled;

  /// Si es false se usa siempre el tablero 2D (tests y respaldo).
  final bool allow3d;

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
  bool _sound = true;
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
    game = PoleanaGame.fromConfigs(
      widget.configs,
      policeEnabled: widget.policeEnabled,
    );
    _use3d = widget.allow3d && board3dSupported;
    _followTurn = true;
    _addLog('Empieza ${game.currentPlayer.name}.');
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  void _addLog(String text) {
    _log.insert(0, text);
    if (_log.length > 40) _log.removeRange(40, _log.length);
  }

  List<Move> get _legalMoves => game.canRoll || game.drawPending ? [] : game.legalMoves();

  int get _nextDrawPlayerIndex {
    final round = game.drawRounds.isEmpty ? <int, List<int>>{} : game.drawRounds.last;
    return game.drawContenders.firstWhere((i) => !round.containsKey(i));
  }

  bool get _humanTurn => !game.isGameOver &&
      !(game.drawPending
          ? game.players[_nextDrawPlayerIndex].isCpu
          : game.currentPlayer.isCpu);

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

  List<Move> get _policeMoves => !_interactive
      ? []
      : _legalMoves.where((m) => m.kind == MoveKind.police).toList();

  List<Move> get _visibleMoves => [..._selectedMoves, ..._policeMoves];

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
      } else if (game.drawPending) {
        _hint = 'Sorteo inicial: ${game.players[_nextDrawPlayerIndex].name} tira los dados.';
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
    if (_busy || (!game.canRoll && !game.drawPending) || game.isGameOver) return;
    setState(() {
      _busy = true;
      _selectedKey = null;
    });
    _sendState();
    if (game.drawPending) {
      final drawPlayer = game.players[_nextDrawPlayerIndex];
      final d1 = _random.nextInt(6) + 1;
      final d2 = _random.nextInt(6) + 1;
      if (_board3dActive) {
        await _board.animate((id) => encodeRoll(id, d1, d2));
      } else {
        for (var i = 0; i < 5; i++) {
          if (!mounted) return;
          setState(() {
            _displayDie1 = _random.nextInt(6) + 1;
            _displayDie2 = _random.nextInt(6) + 1;
          });
          await Future.delayed(const Duration(milliseconds: 90));
        }
      }
      if (!mounted) return;
      game.rollDraw(d1: d1, d2: d2);
      _displayDie1 = d1;
      _displayDie2 = d2;
      _addLog('${drawPlayer.name} tiró $d1 y $d2 para el sorteo.');
      if (!game.drawPending) {
        _addLog('Sorteo ganado por ${game.currentPlayer.name}.');
      } else if (game.drawRounds.last.isEmpty) {
        _addLog('Empate en el sorteo; repiten los empatados.');
      }
      _busy = false;
      _refresh();
      return;
    }
    game.rollDice();
    final d1 = game.lastDie1!;
    final d2 = game.lastDie2!;
    if (_board3dActive) {
      await _board.animate((id) => encodeRoll(id, d1, d2));
    } else {
      for (var i = 0; i < 5; i++) {
        if (!mounted) return;
        setState(() {
          _displayDie1 = _random.nextInt(6) + 1;
          _displayDie2 = _random.nextInt(6) + 1;
        });
        await Future.delayed(const Duration(milliseconds: 90));
      }
    }
    if (!mounted) return;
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
      if (!mounted) return;
      _busy = false;
      if (!game.isGameOver && !game.canRoll && game.legalMoves().isEmpty) {
        game.passTurn();
      }
    }
    _refresh();
  }

  Future<void> _playMove(Move move) async {
    if (_busy || game.isGameOver) return;
    setState(() {
      _busy = true;
      _selectedKey = null;
    });
    final player = game.currentPlayer;
    // El texto debe calcularse antes de consumir los dados y cambiar turno.
    final moveLabel = moveChipLabel(game, move);
    if (_board3dActive) {
      _sendState();
      await _board.animate((id) => encodeMove(id, game, move));
    }
    if (!mounted) return;
    game.applyMove(move);
    var text = '${player.name}: $moveLabel';
    if (move.isCapture && move.kind == MoveKind.police) {
      text += ' La policía tumbó una ficha rival; no otorga +10.';
    } else if (move.isCapture) {
      text += ' ¡Comió una ficha! +10.';
    }
    _addLog(text);
    _busy = false;
    if (move.isCapture && mounted) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: Wood.panel,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: const BorderSide(color: Wood.line)),
          icon: const Icon(Icons.local_police_rounded, color: Wood.danger, size: 38),
          title: const Text('¡Capturado!', style: TextStyle(color: Wood.ink, fontWeight: FontWeight.w900)),
          content: Text(move.kind == MoveKind.police
              ? 'La policía ejecutó el derribo. El informante permanece en su casilla.'
              : 'El prisionero rival vuelve a la cárcel. Tu prisionero permanece en el tablero.',
              textAlign: TextAlign.center, style: const TextStyle(color: Wood.muted, height: 1.45)),
          actions: [Center(child: AmberButton(label: 'Continuar', icon: Icons.arrow_forward, onPressed: () => Navigator.pop(dialogContext)))],
        ),
      );
    }
    _refresh();
  }

  Future<void> _runCpuTurn() async {
    if (_cpuBusy || _busy) return;
    if (game.isGameOver || !(game.drawPending
        ? game.players[_nextDrawPlayerIndex].isCpu
        : game.currentPlayer.isCpu)) return;
    _cpuBusy = true;
    try {
      while (mounted && !game.isGameOver && (game.drawPending
          ? game.players[_nextDrawPlayerIndex].isCpu
          : game.currentPlayer.isCpu)) {
        await Future.delayed(const Duration(milliseconds: 700));
        if (!mounted || game.isGameOver || !(game.drawPending
            ? game.players[_nextDrawPlayerIndex].isCpu
            : game.currentPlayer.isCpu)) break;
        if (game.drawPending || game.canRoll) {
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
          if (!mounted || game.isGameOver) break;
          // _playMove también llama a _refresh(); el candado evita
          // que ese refresh duplique la ejecución del turno de CPU.
          await _playMove(move);
        }
      }
    } finally {
      _cpuBusy = false;
    }
  }

  void _onPieceTap(int playerIndex, int pieceId) {
    if (!_humanTurn || _busy) return;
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
    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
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
    setState(() {
      game = PoleanaGame.fromConfigs(
        widget.configs,
        policeEnabled: widget.policeEnabled,
      );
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
      case 'tutorial':
        _showTutorial();
      case 'rules':
        Navigator.push(context,
            MaterialPageRoute(builder: (_) => const RulesScreen()));
      case 'new':
        _restart();
    }
  }

  void _showPause() {
    showModalBottomSheet<void>(context: context, backgroundColor: Wood.panel, showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (sheetContext) => SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('PAUSA', style: woodLabelStyle), const SizedBox(height: 14),
          AmberButton(label: 'Reanudar', icon: Icons.play_arrow, onPressed: () => Navigator.pop(sheetContext)),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: () { Navigator.pop(sheetContext); _toggleSound(); }, icon: Icon(_sound ? Icons.volume_off : Icons.volume_up), label: Text(_sound ? 'Desactivar sonido' : 'Activar sonido')),
          OutlinedButton.icon(onPressed: () { Navigator.pop(sheetContext); _onMenu('rules'); }, icon: const Icon(Icons.menu_book), label: const Text('Reglamento')),
          TextButton.icon(onPressed: () { Navigator.pop(sheetContext); Navigator.pop(context); }, icon: const Icon(Icons.exit_to_app, color: Wood.danger), label: const Text('Salir al menú', style: TextStyle(color: Wood.danger))),
        ]))),
    );
  }

  void _showTutorial() {
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      backgroundColor: Wood.panel, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: const BorderSide(color: Wood.line)),
      title: const Text('Aprende jugando', style: TextStyle(color: Wood.ink, fontWeight: FontWeight.w900)),
      content: const Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        _TutorialStep(number: '1', title: 'Lanza los dados', detail: 'El sorteo inicial decide quién comienza. Después, tira cuando sea tu turno.'),
        SizedBox(height: 14), _TutorialStep(number: '2', title: 'Elige un prisionero', detail: 'Toca uno de tus personajes habilitados y selecciona una jugada legal.'),
        SizedBox(height: 14), _TutorialStep(number: '3', title: 'Captura y escapa', detail: 'Respeta las zonas seguras, los topes y los movimientos especiales para llegar a la libertad.'),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Entendido')), AmberButton(label: 'Ver reglamento', icon: Icons.menu_book, onPressed: () { Navigator.pop(dialogContext); _onMenu('rules'); })],
    ));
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
    final diceLabel = game.lastDie1 == null
        ? 'Dados · —'
        : 'Dados · ${game.lastDie1} + ${game.lastDie2}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
      child: Row(
        children: [
          IconButton(
            key: const ValueKey('game-back-button'),
            icon: const Icon(Icons.arrow_back_ios_new, size: 19),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 54),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFF18283B),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colorFor(current.color), width: 1.5),
                boxShadow: const [
                  BoxShadow(color: Color(0x44000000), blurRadius: 14, offset: Offset(0, 4)),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 11,
                    height: 11,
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
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFF4EAD8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            constraints: const BoxConstraints(minHeight: 54),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF18283B),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0x557A91AC)),
            ),
            child: Center(
              child: Text(
                diceLabel,
                key: const ValueKey('hud-dice-label'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFF4EAD8),
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('sound-toggle-button'),
            tooltip: _sound ? 'Sonido: sí' : 'Sonido: no',
            icon: Icon(_sound ? Icons.volume_up : Icons.volume_off, size: 20),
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
              const PopupMenuItem(value: 'pause', child: Text('Pausa y opciones')),
              const PopupMenuItem(value: 'tutorial', child: Text('Aprende jugando')),
              const PopupMenuItem(value: 'rules', child: Text('Reglamento completo')),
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
    final canRoll = (game.canRoll || game.drawPending) && _humanTurn && !_busy;
    final dice = game.remainingDice;
    final showDice2d = !_use3d;
    String sum;
    if (game.drawPending) {
      sum = 'Sorteo inicial';
    } else if (game.lastDie1 == null) {
      sum = 'Sin tirar';
    } else {
      sum = '${game.lastDie1} + ${game.lastDie2} = ${game.lastDie1! + game.lastDie2!}';
    }
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Wood.panel.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(22),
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
                  label: _busy && game.lastDie1 == null
                      ? 'Tirando…'
                      : game.drawPending ? 'Tirar sorteo' : 'Tirar los dados',
                  icon: Icons.casino,
                  onPressed: canRoll ? _doRoll : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 44,
            child: _visibleMoves.isEmpty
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
                      for (final m in _visibleMoves)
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

class _TutorialStep extends StatelessWidget {
  const _TutorialStep({required this.number, required this.title, required this.detail});
  final String number, title, detail;
  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    CircleAvatar(radius: 14, backgroundColor: Wood.amber, child: Text(number, style: const TextStyle(color: Wood.onAmber, fontWeight: FontWeight.w900))),
    const SizedBox(width: 10),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(color: Wood.ink, fontWeight: FontWeight.w800)),
      const SizedBox(height: 3), Text(detail, style: const TextStyle(color: Wood.muted, height: 1.35, fontSize: 13)),
    ])),
  ]);
}