import 'package:flutter/material.dart';
import '../game/poleana_engine.dart';
import '../game/rules_text.dart';
import '../widgets/chess_theme.dart';
import '../widgets/player_colors.dart';
import 'game_screen.dart';
import 'online_screen.dart';

class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cómo se juega')),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Text(rulesText, style: TextStyle(fontSize: 16, height: 1.5)),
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
  int playerCount = 2;
  bool vsCpu = true;
  PlayerColor humanPiece = PlayerColor.blue;

  List<PlayerColor> get activePieces =>
      PlayerColor.values.take(playerCount).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Poleana')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Poleana',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 44, fontWeight: FontWeight.bold),
            ),
            const Text(
              'El clásico mexicano de dados y piezas.\n'
              'Saca tus 4 piezas de la cárcel y llévalas a la meta.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, height: 1.4),
            ),
            const SizedBox(height: 24),
            const Text('Jugadores',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [2, 3, 4].map((n) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ElevatedButton(
                      onPressed: () => setState(() {
                        playerCount = n;
                        if (!activePieces.contains(humanPiece)) {
                          humanPiece = PlayerColor.blue;
                        }
                      }),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: playerCount == n
                            ? Theme.of(context).colorScheme.primary
                            : null,
                        foregroundColor: playerCount == n
                            ? Colors.white
                            : null,
                        padding:
                            const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text('$n',
                          style: const TextStyle(fontSize: 20)),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            const Text('Modo',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _modeButton(
              context,
              title: 'Contra la CPU',
              subtitle: 'Tú contra la máquina',
              selected: vsCpu,
              onTap: () => setState(() => vsCpu = true),
            ),
            const SizedBox(height: 8),
            _modeButton(
              context,
              title: 'Local entre amigos',
              subtitle: 'Pasan el teléfono por turnos',
              selected: !vsCpu,
              onTap: () => setState(() => vsCpu = false),
            ),
            if (vsCpu) ...[
              const SizedBox(height: 20),
              const Text('Tu color',
                  style:
                      TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                children: activePieces.map((c) {
                  final color = playerColorValue(c);
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ElevatedButton(
                        onPressed: () =>
                            setState(() => humanPiece = c),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: humanPiece == c
                              ? color
                              : null,
                          foregroundColor:
                              humanPiece == c ? onPlayerColor(c) : null,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                          c.label,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: _startGame,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 18),
                backgroundColor: WoodPalette.frame,
                foregroundColor: Colors.white,
              ),
              child: const Text('JUGAR',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OnlineScreen()),
              ),
              icon: const Icon(Icons.group),
              label: const Text('Jugar en línea',
                  style: TextStyle(fontSize: 18)),
              style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16)),
            ),
            const SizedBox(height: 8),
            const Text(
              'En línea: entra con Google y juega con amigos '
              'en una sala privada.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RulesScreen()),
              ),
              style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16)),
              child: const Text('Cómo se juega',
                  style: TextStyle(fontSize: 18)),
            ),
            const SizedBox(height: 16),
            const Text(
              'Versión propia, desde cero. Reglamento v3.3 de '
              'juegopoleana.com: salida y captura obligatorias, '
              'policías opcionales.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeButton(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : Colors.grey.shade400,
            width: selected ? 2.5 : 1,
          ),
          color: selected
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.08)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(subtitle),
          ],
        ),
      ),
    );
  }

  void _startGame() {
    final colors = PlayerColor.values.take(playerCount).toList();
    final configs = <PlayerConfig>[];
    for (var i = 0; i < playerCount; i++) {
      final isHuman = !vsCpu || colors[i] == humanPiece;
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
        builder: (_) => GameScreen(configs: configs),
      ),
    );
  }
}
