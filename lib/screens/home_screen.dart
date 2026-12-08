import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../board3d/board_protocol.dart';
import '../game/poleana_engine.dart';
import '../theme/wood_theme.dart';
import '../widgets/player_colors.dart';
import 'game_screen.dart';

const _navy = Color(0xFF07111F);
const _surface = Color(0xFF18283B);
const _muted = Color(0xFFA9B6C7);
const _blue = Color(0xFF3388FF);
const _yellow = Color(0xFFFFC928);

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
      ..setBackgroundColor(_navy)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) { if (mounted) setState(() => _loading = false); },
        onWebResourceError: (e) { if (mounted && e.isForMainFrame == true) setState(() { _loading = false; _error = e.description; }); },
      ))..loadFlutterAsset('assets/guide/lecumberri.html');
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Reglamento de Lecumberri'), actions: [IconButton(onPressed: () { setState(() { _loading = true; _error = null; }); _controller.reload(); }, icon: const Icon(Icons.refresh))]),
    body: Stack(children: [
      WebViewWidget(controller: _controller),
      if (_loading) const ColoredBox(color: _navy, child: Center(child: CircularProgressIndicator(color: _yellow))),
      if (_error != null) Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('No se pudo abrir el manual: $_error', style: const TextStyle(color: Colors.white)))),
    ]),
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.allow3d = true});
  final bool allow3d;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int playerCount = 2;
  bool vsCpu = true;
  bool policeEnabled = false;
  PlayerColor humanColor = PlayerColor.red;
  String playerName = 'Lucía';
  int _tab = 0;
  List<PlayerColor> get activeColors => PlayerColor.values.take(playerCount).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      body: SafeArea(child: IndexedStack(index: _tab, children: [
        _home(),
        _options(),
        _profile(),
        _results(),
      ])),
      bottomNavigationBar: NavigationBar(
        backgroundColor: _surface,
        indicatorColor: _blue.withValues(alpha: .22),
        selectedIndex: _tab,
        onDestinationSelected: (v) => setState(() => _tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.sports_esports_outlined), selectedIcon: Icon(Icons.sports_esports), label: 'Jugar'),
          NavigationDestination(icon: Icon(Icons.tune), label: 'Opciones'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Perfil'),
          NavigationDestination(icon: Icon(Icons.emoji_events_outlined), label: 'Resultados'),
        ],
      ),
    );
  }

  Widget _home() => ListView(
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
    children: [
      Row(children: [
        const Spacer(),
        IconButton(onPressed: () => setState(() => _tab = 2), icon: const Icon(Icons.account_circle_outlined, color: Colors.white)),
        IconButton(onPressed: () => setState(() => _tab = 1), icon: const Icon(Icons.settings_outlined, color: Colors.white)),
      ]),
      const SizedBox(height: 20),
      const Icon(Icons.casino_rounded, color: _yellow, size: 58),
      const SizedBox(height: 8),
      const Text('Poleana', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.w900, letterSpacing: 4)),
      const Text('Tocar para jugar', textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 16)),
      const SizedBox(height: 34),
      _panel(children: [
        const _SectionTitle('ELIGE TU EQUIPO'),
        const SizedBox(height: 16),
        _fieldLabel('Nombre del jugador'),
        TextFormField(initialValue: playerName, key: const ValueKey('player-name-field'), onChanged: (v) => playerName = v, style: const TextStyle(color: Colors.white), decoration: _input('Tu nombre', Icons.person_outline)),
        const SizedBox(height: 20),
        _fieldLabel('Jugadores'),
        Row(children: [for (final n in [2,3,4]) Expanded(child: Padding(padding: const EdgeInsets.only(right: 8), child: _choice('$n', playerCount == n, () => setState(() { playerCount = n; if (!activeColors.contains(humanColor)) humanColor = activeColors.first; }))))]),
        const SizedBox(height: 20),
        _fieldLabel('Modo de partida'),
        _modeTile('Contra la CPU', 'Tú contra la máquina', Icons.smart_toy_outlined, vsCpu, () => setState(() => vsCpu = true)),
        const SizedBox(height: 8),
        KeyedSubtree(key: const ValueKey('mode-local-button'), child: _modeTile('Local entre amigos', 'Compartan el mismo teléfono', Icons.groups_outlined, !vsCpu, () => setState(() => vsCpu = false))),
        if (vsCpu) ...[
          const SizedBox(height: 18),
          _fieldLabel('Tu color'),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final c in activeColors) _colorChip(c)]),
        ],
      ]),
      const SizedBox(height: 18),
      KeyedSubtree(key: const ValueKey('start-game-button'), child: _primary('INICIAR PARTIDA', Icons.play_arrow_rounded, _startGame)),
      const SizedBox(height: 12),
      _outline('Aprende jugando · Reglamento ilustrado', Icons.menu_book_outlined, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RulesScreen()))),
      const SizedBox(height: 24),
      const Text('MATERIA, LUZ Y PROFUNDIDAD', style: TextStyle(color: _yellow, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
      const SizedBox(height: 8),
      const Text('Tablero 3D de madera, personajes con intención y superficies de vidrio y metal.', style: TextStyle(color: _muted, height: 1.5)),
    ],
  );

  Widget _options() => ListView(padding: const EdgeInsets.all(20), children: [
    const _PageHeading('Opciones', 'Ajusta cómo se siente la partida.'),
    _panel(children: [
      SwitchListTile(contentPadding: EdgeInsets.zero, value: policeEnabled, onChanged: (v) => setState(() => policeEnabled = v), title: const Text('Policías', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)), subtitle: const Text('Activa la regla especial de policía.', style: TextStyle(color: _muted)), activeThumbColor: _blue),
      const Divider(color: Color(0x337A91AC)),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.menu_book, color: _yellow), title: const Text('Reglamento de Lecumberri', style: TextStyle(color: Colors.white)), subtitle: const Text('Consulta las reglas y situaciones ilustradas.', style: TextStyle(color: _muted)), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RulesScreen()))),
      ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.info_outline, color: _yellow), title: const Text('Poleana', style: TextStyle(color: Colors.white)), subtitle: const Text('Motor de juego v3.3 · Tablero 3D', style: TextStyle(color: _muted))),
    ]),
  ]);

  Widget _profile() => ListView(padding: const EdgeInsets.all(20), children: [
    const _PageHeading('Perfil', 'Tu identidad y tus estadísticas.'),
    _panel(children: [
      const CircleAvatar(radius: 42, backgroundColor: _blue, child: Icon(Icons.person, size: 44, color: Colors.white)),
      const SizedBox(height: 18),
      _fieldLabel('Nombre del jugador'),
      TextFormField(initialValue: playerName, onChanged: (v) => playerName = v, style: const TextStyle(color: Colors.white), decoration: _input('Nombre', Icons.edit)),
      const SizedBox(height: 20),
      const _SectionTitle('ESTADÍSTICAS'),
      const SizedBox(height: 12),
      const Row(children: [
        Expanded(child: _StatCard(value: '—', label: 'Partidas jugadas')),
        SizedBox(width: 8),
        Expanded(child: _StatCard(value: '—', label: 'Victorias')),
        SizedBox(width: 8),
        Expanded(child: _StatCard(value: '—', label: 'Movimientos especiales')),
      ]),
      const SizedBox(height: 12),
      const Text('Las estadísticas se mostrarán cuando exista un historial persistente de partidas.', style: TextStyle(color: _muted)),
    ]),
  ]);

  Widget _results() => ListView(padding: const EdgeInsets.all(20), children: [
    const _PageHeading('Resultados', 'Clasificación de jugadores.'),
    _panel(children: [
      const Row(children: [Expanded(child: _SectionTitle('JUGADOR')), Text('PUNTUACIÓN', style: TextStyle(color: _yellow, fontWeight: FontWeight.w800))]),
      const SizedBox(height: 12),
      const _EmptyResults(),
      const SizedBox(height: 12),
      const Text('Todavía no hay resultados guardados. Las partidas actuales no se registran como puntuaciones persistentes.', style: TextStyle(color: _muted, height: 1.45)),
    ]),
  ]);

  Widget _panel({required List<Widget> children}) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: _surface, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0x557A91AC)), boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 20, offset: Offset(0,8))]),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
  );
  Widget _fieldLabel(String t) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(t.toUpperCase(), style: const TextStyle(color: _yellow, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.3)));
  InputDecoration _input(String hint, IconData icon) => InputDecoration(hintText: hint, prefixIcon: Icon(icon, color: _muted), filled: true, fillColor: _navy, hintStyle: const TextStyle(color: _muted), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0x557A91AC))), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: _blue, width: 1.5)));
  Widget _choice(String text, bool selected, VoidCallback tap) => Material(color: selected ? _blue : _navy, borderRadius: BorderRadius.circular(14), child: InkWell(onTap: tap, borderRadius: BorderRadius.circular(14), child: Container(height: 50, alignment: Alignment.center, decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: selected ? _blue : const Color(0x557A91AC))), child: Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)))));
  Widget _modeTile(String title, String subtitle, IconData icon, bool selected, VoidCallback tap) => Material(color: selected ? _blue.withValues(alpha: .14) : _navy, borderRadius: BorderRadius.circular(16), child: InkWell(onTap: tap, borderRadius: BorderRadius.circular(16), child: Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: selected ? _blue : const Color(0x557A91AC), width: selected ? 1.7 : 1)), child: Row(children: [Icon(icon, color: selected ? _blue : _muted, size: 25), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)), const SizedBox(height: 3), Text(subtitle, style: const TextStyle(color: _muted, fontSize: 12))])), if (selected) const Icon(Icons.check_circle, color: _blue)]))));
  Widget _colorChip(PlayerColor c) { final selected = humanColor == c; return InkWell(onTap: () => setState(() => humanColor = c), borderRadius: BorderRadius.circular(14), child: Container(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10), decoration: BoxDecoration(color: _navy, borderRadius: BorderRadius.circular(14), border: Border.all(color: selected ? colorFor(c) : const Color(0x557A91AC), width: selected ? 2 : 1)), child: Row(mainAxisSize: MainAxisSize.min, children: [CircleAvatar(radius: 7, backgroundColor: colorFor(c)), const SizedBox(width: 8), Text(c.label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)), if (selected) const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.check, size: 16, color: Colors.white))]))); }
  Widget _primary(String label, IconData icon, VoidCallback tap) => SizedBox(height: 58, child: ElevatedButton.icon(onPressed: tap, icon: Icon(icon), label: Text(label, style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: .7)), style: ElevatedButton.styleFrom(backgroundColor: _blue, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)))));
  Widget _outline(String label, IconData icon, VoidCallback tap) => OutlinedButton.icon(onPressed: tap, icon: Icon(icon), label: Text(label), style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Color(0x557A91AC)), minimumSize: const Size.fromHeight(52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))));
  void _startGame() {
    final colors = PlayerColor.values.take(playerCount).toList();
    final configs = <PlayerConfig>[];
    for (var i = 0; i < playerCount; i++) {
      final human = !vsCpu || colors[i] == humanColor;
      configs.add(PlayerConfig(name: human ? (vsCpu ? (playerName.trim().isEmpty ? 'Tú' : playerName.trim()) : 'Jugador ${i + 1}') : 'CPU ${colors[i].label}', color: colors[i], isCpu: !human));
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => GameScreen(configs: configs, policeEnabled: policeEnabled, allow3d: widget.allow3d)));
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(text, style: const TextStyle(color: _yellow, fontWeight: FontWeight.w900, letterSpacing: 1.4, fontSize: 12));
}
class _PageHeading extends StatelessWidget {
  const _PageHeading(this.title, this.subtitle);
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 22), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)), const SizedBox(height: 5), Text(subtitle, style: const TextStyle(color: _muted))]));
}
class _StatCard extends StatelessWidget {
  const _StatCard({required this.value, required this.label});
  final String value, label;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: _navy, borderRadius: BorderRadius.circular(16)), child: Column(children: [Text(value, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)), const SizedBox(height: 5), Text(label, textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 10))]));
}
class _EmptyResults extends StatelessWidget {
  const _EmptyResults();
  @override
  Widget build(BuildContext context) => const Center(child: Padding(padding: EdgeInsets.symmetric(vertical: 28), child: Column(children: [Icon(Icons.emoji_events_outlined, size: 46, color: _yellow), SizedBox(height: 8), Text('Sin resultados todavía', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800))])));
}
