// Menú y setup de partida (págs. 5 y 6 del sistema UI de Canva).
//
// Menú: título POLEANA crema, panel vidrio con "Iniciar partida"
// azul, "Opciones" y "Perfil" ghost, más "Jugar en línea" y
// "Cómo se juega". El setup ("Elige tu equipo") pide nombre del
// jugador (por defecto "Jugador"; "Lucía" es solo el ejemplo del
// PDF), color en círculos con anillo crema, 2-4 jugadores, modo
// Contra CPU / Local, y "Continuar" azul que arranca la partida.
//
// "Opciones" abre música/sonido como preferencia visual local
// (sin motor de audio: ver poleana_ui.dart).
import 'package:flutter/material.dart';

import '../game/poleana_engine.dart';
import '../game/rules_text.dart';
import '../widgets/poleana_theme.dart';
import '../widgets/poleana_ui.dart';
import '../widgets/player_colors.dart';
import 'game_screen.dart';
import 'online_screen.dart';
import 'profile_screen.dart';
import 'tutorial_screen.dart';

class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cómo se juega')),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Text(
          rulesText,
          style: TextStyle(
            color: PoleanaColors.creamAlt,
            fontSize: 16,
            height: 1.5,
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _showSetup = false;
  int playerCount = 2;
  bool vsCpu = true;
  PlayerColor humanPiece = PlayerColor.blue;
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: PlayerNameStore.name.value);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  List<PlayerColor> get activePieces =>
      PlayerColor.values.take(playerCount).toList();

  String get _playerName {
    final name = _nameController.text.trim();
    return name.isEmpty ? 'Jugador' : name;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _showSetup
          ? AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() => _showSetup = false),
              ),
              title: const Text('Elige tu equipo'),
            )
          : null,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: _showSetup ? _setupView() : _menuView(),
      ),
    );
  }

  Widget _menuView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 32),
        const Text(
          'POLEANA',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: PoleanaColors.cream,
            fontSize: 52,
            fontWeight: FontWeight.bold,
            letterSpacing: 4,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'El clásico mexicano de dados y piezas.\n'
          'Saca tus 4 fichas de la cárcel y llévalas a la meta.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: PoleanaColors.creamAlt,
            fontSize: 16,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 32),
        PoleanaPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PoleanaButton(
                label: 'Iniciar partida',
                variant: PoleanaButtonVariant.primary,
                onPressed: () => setState(() => _showSetup = true),
              ),
              const SizedBox(height: 16),
              PoleanaButton(
                label: 'Opciones',
                variant: PoleanaButtonVariant.ghost,
                height: 64,
                onPressed: () => showPoleanaOptionsSheet(context),
              ),
              const SizedBox(height: 16),
              PoleanaButton(
                label: 'Perfil',
                variant: PoleanaButtonVariant.ghost,
                height: 64,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const ProfileScreen()),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        PoleanaButton(
          label: 'Jugar en línea',
          variant: PoleanaButtonVariant.ghost,
          icon: Icons.group,
          height: 64,
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const OnlineScreen()),
          ),
        ),
        const SizedBox(height: 12),
        PoleanaButton(
          label: 'Cómo se juega',
          variant: PoleanaButtonVariant.ghost,
          icon: Icons.menu_book,
          height: 64,
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const TutorialScreen()),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Versión propia, desde cero. Reglamento v3.3 de '
          'juegopoleana.com: salida y captura obligatorias, '
          'policías opcionales.',
          textAlign: TextAlign.center,
          style: TextStyle(color: PoleanaColors.muted),
        ),
      ],
    );
  }

  Widget _setupView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        const Text(
          'Nombre del jugador',
          style: TextStyle(
            color: PoleanaColors.cream,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _nameController,
          style: const TextStyle(
            color: PoleanaColors.cream,
            fontSize: 18,
          ),
          decoration: const InputDecoration(
            hintText: 'Jugador',
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 24),
        const Text(
          'Jugadores',
          style: TextStyle(
            color: PoleanaColors.cream,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [2, 3, 4].map((n) {
            final selected = playerCount == n;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: PoleanaButton(
                  label: '$n',
                  variant: selected
                      ? PoleanaButtonVariant.primary
                      : PoleanaButtonVariant.ghost,
                  height: 60,
                  onPressed: () => setState(() {
                    playerCount = n;
                    if (!activePieces.contains(humanPiece)) {
                      humanPiece = PlayerColor.blue;
                    }
                  }),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
        const Text(
          'Modo',
          style: TextStyle(
            color: PoleanaColors.cream,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        _modeButton(
          title: 'Contra la CPU',
          subtitle: 'Tú contra la máquina',
          selected: vsCpu,
          onTap: () => setState(() => vsCpu = true),
        ),
        const SizedBox(height: 8),
        _modeButton(
          title: 'Local entre amigos',
          subtitle: 'Pasan el teléfono por turnos',
          selected: !vsCpu,
          onTap: () => setState(() => vsCpu = false),
        ),
        if (vsCpu) ...[
          const SizedBox(height: 24),
          const Text(
            'Tu color',
            style: TextStyle(
              color: PoleanaColors.cream,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: activePieces.map((c) {
              final selected = humanPiece == c;
              return GestureDetector(
                onTap: () => setState(() => humanPiece = c),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: playerColorValue(c),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? PoleanaColors.cream
                              : Colors.transparent,
                          width: 3,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black45,
                            blurRadius: 6,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      c.label,
                      style: TextStyle(
                        color: selected
                            ? PoleanaColors.cream
                            : PoleanaColors.muted,
                        fontWeight: selected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
        const SizedBox(height: 32),
        PoleanaButton(
          label: 'Continuar',
          variant: PoleanaButtonVariant.primary,
          onPressed: _startGame,
        ),
      ],
    );
  }

  Widget _modeButton({
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? PoleanaColors.blue
                : PoleanaColors.border,
            width: selected ? 2.5 : 1,
          ),
          color: selected
              ? PoleanaColors.blue.withValues(alpha: 0.15)
              : PoleanaColors.panel,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: PoleanaColors.cream,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              subtitle,
              style: const TextStyle(color: PoleanaColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  void _startGame() {
    final name = _playerName;
    PlayerNameStore.name.value = name;
    final colors = PlayerColor.values.take(playerCount).toList();
    final configs = <PlayerConfig>[];
    for (var i = 0; i < playerCount; i++) {
      final isHuman = !vsCpu || colors[i] == humanPiece;
      configs.add(PlayerConfig(
        name: isHuman
            ? (vsCpu
                ? name
                : (i == 0 ? name : 'Jugador ${i + 1}'))
            : 'CPU ${colors[i].label}',
        color: colors[i],
        isCpu: !isHuman,
      ));
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameScreen(configs: configs),
      ),
    );
  }
}
