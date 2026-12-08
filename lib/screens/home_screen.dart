import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../board3d/board_protocol.dart';
import '../game/poleana_engine.dart';
import '../theme/wood_theme.dart';
import '../widgets/player_colors.dart';
import 'game_screen.dart';

class RulesScreen extends StatefulWidget {
  const RulesScreen({super.key});

  @override
  State<RulesScreen> createState() => _RulesScreenState();
}

class _RulesScreenState extends State<RulesScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF140D09))
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) {
          if (mounted) setState(() => _loading = false);
        },
        onWebResourceError: (error) {
          if (mounted && error.isForMainFrame == true) {
            setState(() {
              _loading = false;
              _error = error.description;
            });
          }
        },
      ))
      ..loadFlutterAsset('assets/guide/lecumberri.html');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reglamento de Lecumberri'),
        actions: [
          IconButton(
            tooltip: 'Recargar manual',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _loading = true;
                _error = null;
              });
              _controller.reload();
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_loading)
            const ColoredBox(
              color: Color(0xFF140D09),
              child: Center(
                child: CircularProgressIndicator(color: Wood.gold),
              ),
            ),
          if (_error != null)
            ColoredBox(
              color: const Color(0xFF140D09),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.menu_book_outlined,
                          color: Wood.gold, size: 42),
                      const SizedBox(height: 12),
                      const Text(
                        'No se pudo abrir el manual ilustrado.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Wood.ink, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      Text(_error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Wood.muted)),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () {
                          setState(() {
                            _loading = true;
                            _error = null;
                          });
                          _controller.reload();
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.allow3d = true});

  /// false en los tests: la partida usa el tablero 2D.
  final bool allow3d;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int playerCount = 2;
  bool vsCpu = true;
  bool policeEnabled = false;
  PlayerColor humanColor = PlayerColor.red;

  List<PlayerColor> get activeColors =>
      PlayerColor.values.take(playerCount).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WoodBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            children: [
              Text('Poleana',
                  textAlign: TextAlign.center,
                  style: woodTitleStyle.copyWith(fontSize: 48)),
              const SizedBox(height: 4),
              const Text(
                'El clásico mexicano de dados y fichas, en un tablero 3D de madera.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Wood.muted, height: 1.4),
              ),
              const SizedBox(height: 24),
              _card(children: [
                const Text('JUGADORES', style: woodLabelStyle),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final n in [2, 3, 4])
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: _segment(
                            key: ValueKey('players-$n-button'),
                            label: '$n',
                            selected: playerCount == n,
                            onTap: () => setState(() {
                              playerCount = n;
                              if (!activeColors.contains(humanColor)) {
                                humanColor = PlayerColor.red;
                              }
                            }),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text('MODO', style: woodLabelStyle),
                const SizedBox(height: 8),
                _modeButton(
                  key: const ValueKey('mode-cpu-button'),
                  title: 'Contra la CPU',
                  subtitle: 'Tú contra la máquina',
                  icon: Icons.memory,
                  selected: vsCpu,
                  onTap: () => setState(() => vsCpu = true),
                ),
                const SizedBox(height: 8),
                _modeButton(
                  key: const ValueKey('mode-local-button'),
                  title: 'Local entre amigos',
                  subtitle: 'Pasan el teléfono; la cámara gira hacia quien tira',
                  icon: Icons.groups,
                  selected: !vsCpu,
                  onTap: () => setState(() => vsCpu = false),
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  key: const ValueKey('police-rule-switch'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Policías'),
                  subtitle: const Text(
                    'Activa la regla: tumbar una ficha rival sola gastando un dado desde tu casilla 3.',
                  ),
                  value: policeEnabled,
                  activeThumbColor: Wood.gold,
                  onChanged: (value) => setState(() => policeEnabled = value),
                ),
                if (vsCpu) ...[
                  const SizedBox(height: 20),
                  const Text('TU COLOR Y PIEZA', style: woodLabelStyle),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final c in activeColors) _colorPick(c),
                    ],
                  ),
                ],
              ]),
              const SizedBox(height: 20),
              AmberButton(
                key: const ValueKey('start-game-button'),
                label: 'Jugar',
                icon: Icons.play_arrow_rounded,
                height: 56,
                onPressed: _startGame,
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                key: const ValueKey('rules-button'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RulesScreen()),
                ),
                child: const Text('Reglamento ilustrado · 100 situaciones'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card({required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Wood.panel.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Wood.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _segment({
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      key: key,
      color: selected ? Wood.amber : Wood.chipBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: selected ? Colors.transparent : Wood.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Center(
            child: Text(label,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: selected ? Wood.onAmber : Wood.ink)),
          ),
        ),
      ),
    );
  }

  Widget _colorPick(PlayerColor c) {
    final selected = humanColor == c;
    return Material(
      key: ValueKey('color-${c.name}-button'),
      color: Wood.chipBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
            color: selected ? Wood.gold : Wood.line, width: selected ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => humanColor = c),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                    color: colorFor(c), shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.label,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, color: Wood.ink)),
                  Text(pieceTypeLabel[c]!,
                      style:
                          const TextStyle(fontSize: 12, color: Wood.muted)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeButton({
    required Key key,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      key: key,
      color: selected ? Wood.amber.withValues(alpha: 0.12) : Wood.chipBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
            color: selected ? Wood.amber : Wood.line, width: selected ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: selected ? Wood.amber : Wood.muted),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Wood.ink)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: const TextStyle(
                            color: Wood.muted, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _startGame() {
    final colors = PlayerColor.values.take(playerCount).toList();
    final configs = <PlayerConfig>[];
    for (var i = 0; i < playerCount; i++) {
      final isHuman = !vsCpu || colors[i] == humanColor;
      configs.add(PlayerConfig(
        name: isHuman
            ? (vsCpu ? 'Tú (${colors[i].label})' : 'Jugador ${i + 1}')
            : 'CPU ${colors[i].label}',
        color: colors[i],
        isCpu: !isHuman,
      ));
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            GameScreen(
              configs: configs,
              policeEnabled: policeEnabled,
              allow3d: widget.allow3d,
            ),
      ),
    );
  }
}
