import 'package:flutter/material.dart';
import '../game/poleana_engine.dart';
import '../game/local_stats.dart';
import '../game/rules_text.dart';
import '../theme/wood_theme.dart';
import 'game_screen.dart';
import 'lobby_screen.dart';

Color playerTint(PlayerColor color) => switch (color) {
  PlayerColor.red => const Color(0xFFFF4B52),
  PlayerColor.blue => const Color(0xFF3488F5),
  PlayerColor.green => const Color(0xFF35C98B),
  PlayerColor.yellow => const Color(0xFFFFC928),
};

class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Aprende jugando')),
    body: WoodBackground(child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Cómo se juega', style: woodTitleStyle.copyWith(fontSize: 30)),
          const SizedBox(height: 18),
          const Text(rulesText, style: TextStyle(fontSize: 15, height: 1.6, color: Wood.ink)),
        ]),
      ),
    )),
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
  PlayerColor humanColor = PlayerColor.red;
  String playerName = 'Jugador 1';
  bool sound = true;
  bool haptics = true;

  List<PlayerColor> get activeColors => PlayerColor.values.take(playerCount).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WoodBackground(
        child: SafeArea(
          child: LayoutBuilder(builder: (context, constraints) {
            if (constraints.maxWidth >= 760) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 5,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(28, 24, 20, 28),
                      children: [
              Row(children: [
                _brandMark(),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Poleana', style: woodTitleStyle.copyWith(fontSize: 27, letterSpacing: 2.2)),
                  const Text('EL CLÁSICO MEXICANO', style: woodLabelStyle),
                ])),
                _roundIcon(Icons.person_outline, 'Perfil', _showProfile),
                const SizedBox(width: 8),
                _roundIcon(Icons.tune_rounded, 'Opciones', _showOptions),
              ]),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Color(0xCC234568), Color(0xAA10243D), Color(0xCC0D1D32)],
                  ),
                  border: Border.all(color: const Color(0x557BA8D7)),
                  boxShadow: const [BoxShadow(color: Color(0x332D8FEA), blurRadius: 32, offset: Offset(0, 12))],
                ),
                child: Column(children: [
                  Container(
                    width: 104, height: 104,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0x332E80C9),
                      border: Border.all(color: const Color(0x667DBBFF), width: 1.5),
                    ),
                    child: const Icon(Icons.casino_rounded, size: 58, color: Wood.amber),
                  ),
                  const SizedBox(height: 18),
                  Text('Tu siguiente jugada\nte espera.', textAlign: TextAlign.center,
                    style: woodTitleStyle.copyWith(fontSize: 29, height: 1.12)),
                  const SizedBox(height: 9),
                  const Text('Estrategia, suerte y libertad. Reúne a tu equipo y escapa de la cárcel.',
                    textAlign: TextAlign.center, style: TextStyle(color: Wood.muted, height: 1.45)),
                  const SizedBox(height: 22),
                  AmberButton(
                    key: const ValueKey('start-game-button'),
                    label: 'Iniciar partida', icon: Icons.play_arrow_rounded, height: 60,
                    onPressed: _startGame,
                  ),
                ]),
              ),
              const SizedBox(height: 24),
              _sectionTitle('PREPARA TU PARTIDA'),
              const SizedBox(height: 12),
              _glassPanel(children: [
                const Text('Jugadores', style: woodLabelStyle),
                const SizedBox(height: 10),
                Row(children: [for(final n in [2,3,4]) Expanded(child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _segment('$n', playerCount == n, () => setState(() {
                    playerCount=n;
                    if(!activeColors.contains(humanColor)) humanColor=PlayerColor.red;
                  })),
                ))]),
                const SizedBox(height: 20),
                const Text('Modo de juego', style: woodLabelStyle),
                const SizedBox(height: 10),
                _modeButton(
                  key: const ValueKey('mode-cpu-button'),
                  title: 'Contra la CPU', subtitle: 'Juega contra oponentes controlados por la máquina',
                  icon: Icons.smart_toy_outlined, selected: vsCpu,
                  onTap: () => setState(() => vsCpu=true),
                ),
                const SizedBox(height: 9),
                _modeButton(
                  key: const ValueKey('mode-local-button'),
                  title: 'Local entre amigos', subtitle: 'Comparte el teléfono y juega por turnos',
                  icon: Icons.groups_2_outlined, selected: !vsCpu,
                  onTap: () => setState(() => vsCpu=false),
                ),
                if(!vsCpu) ...[
                  const SizedBox(height: 8),
                  Align(alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _openLobby,
                      icon: const Icon(Icons.meeting_room_outlined),
                      label: const Text('Abrir lobby de juego'),
                    ),
                  ),
                ],
                if(vsCpu) ...[
                  const SizedBox(height: 20),
                  const Text('TU EQUIPO', style: woodLabelStyle),
                  const SizedBox(height: 10),
                  Wrap(spacing: 9, runSpacing: 9, children: [for(final c in activeColors) _colorPick(c)]),
                ] else ...[
                  const SizedBox(height: 16),
                  _nameField(),
                ],
              ]),
              const SizedBox(height: 18),
              Row(children: [
                Expanded(child: _secondaryAction(Icons.menu_book_outlined, 'Tutorial', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RulesScreen())))),
                const SizedBox(width: 10),
                Expanded(child: _secondaryAction(Icons.leaderboard_outlined, 'Resultados', _showResults)),
              ]),
              const SizedBox(height: 18),
              const Text('El tablero real de Poleana · 3D interactivo · Reglas de la casa v1',
                textAlign: TextAlign.center, style: TextStyle(color: Wood.muted, fontSize: 11)),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 6,
                    child: _homeHero(),
                  ),
                ],
              );
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
              children: [
              Row(children: [
                _brandMark(),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Poleana', style: woodTitleStyle.copyWith(fontSize: 27, letterSpacing: 2.2)),
                  const Text('EL CLÁSICO MEXICANO', style: woodLabelStyle),
                ])),
                _roundIcon(Icons.person_outline, 'Perfil', _showProfile),
                const SizedBox(width: 8),
                _roundIcon(Icons.tune_rounded, 'Opciones', _showOptions),
              ]),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Color(0xCC234568), Color(0xAA10243D), Color(0xCC0D1D32)],
                  ),
                  border: Border.all(color: const Color(0x557BA8D7)),
                  boxShadow: const [BoxShadow(color: Color(0x332D8FEA), blurRadius: 32, offset: Offset(0, 12))],
                ),
                child: Column(children: [
                  Container(
                    width: 104, height: 104,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0x332E80C9),
                      border: Border.all(color: const Color(0x667DBBFF), width: 1.5),
                    ),
                    child: const Icon(Icons.casino_rounded, size: 58, color: Wood.amber),
                  ),
                  const SizedBox(height: 18),
                  Text('Tu siguiente jugada\nte espera.', textAlign: TextAlign.center,
                    style: woodTitleStyle.copyWith(fontSize: 29, height: 1.12)),
                  const SizedBox(height: 9),
                  const Text('Estrategia, suerte y libertad. Reúne a tu equipo y escapa de la cárcel.',
                    textAlign: TextAlign.center, style: TextStyle(color: Wood.muted, height: 1.45)),
                  const SizedBox(height: 22),
                  AmberButton(
                    key: const ValueKey('start-game-button'),
                    label: 'Iniciar partida', icon: Icons.play_arrow_rounded, height: 60,
                    onPressed: _startGame,
                  ),
                ]),
              ),
              const SizedBox(height: 24),
              _sectionTitle('PREPARA TU PARTIDA'),
              const SizedBox(height: 12),
              _glassPanel(children: [
                const Text('Jugadores', style: woodLabelStyle),
                const SizedBox(height: 10),
                Row(children: [for(final n in [2,3,4]) Expanded(child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _segment('$n', playerCount == n, () => setState(() {
                    playerCount=n;
                    if(!activeColors.contains(humanColor)) humanColor=PlayerColor.red;
                  })),
                ))]),
                const SizedBox(height: 20),
                const Text('Modo de juego', style: woodLabelStyle),
                const SizedBox(height: 10),
                _modeButton(
                  key: const ValueKey('mode-cpu-button'),
                  title: 'Contra la CPU', subtitle: 'Juega contra oponentes controlados por la máquina',
                  icon: Icons.smart_toy_outlined, selected: vsCpu,
                  onTap: () => setState(() => vsCpu=true),
                ),
                const SizedBox(height: 9),
                _modeButton(
                  key: const ValueKey('mode-local-button'),
                  title: 'Local entre amigos', subtitle: 'Comparte el teléfono y juega por turnos',
                  icon: Icons.groups_2_outlined, selected: !vsCpu,
                  onTap: () => setState(() => vsCpu=false),
                ),
                if(!vsCpu) ...[
                  const SizedBox(height: 8),
                  Align(alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _openLobby,
                      icon: const Icon(Icons.meeting_room_outlined),
                      label: const Text('Abrir lobby de juego'),
                    ),
                  ),
                ],
                if(vsCpu) ...[
                  const SizedBox(height: 20),
                  const Text('TU EQUIPO', style: woodLabelStyle),
                  const SizedBox(height: 10),
                  Wrap(spacing: 9, runSpacing: 9, children: [for(final c in activeColors) _colorPick(c)]),
                ] else ...[
                  const SizedBox(height: 16),
                  _nameField(),
                ],
              ]),
              const SizedBox(height: 18),
              Row(children: [
                Expanded(child: _secondaryAction(Icons.menu_book_outlined, 'Tutorial', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RulesScreen())))),
                const SizedBox(width: 10),
                Expanded(child: _secondaryAction(Icons.leaderboard_outlined, 'Resultados', _showResults)),
              ]),
              const SizedBox(height: 18),
              const Text('El tablero real de Poleana · 3D interactivo · Reglas de la casa v1',
                textAlign: TextAlign.center, style: TextStyle(color: Wood.muted, fontSize: 11)),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _homeHero({bool compact = false}) => Container(
    constraints: BoxConstraints(minHeight: compact ? 210 : 480),
    margin: EdgeInsets.all(compact ? 0 : 22),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(28),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF1A3552), Color(0xFF0B1B31), Color(0xFF071426)],
      ),
      border: Border.all(color: Wood.line),
      boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 28, offset: Offset(0, 14))],
    ),
    child: Stack(
      children: [
        Positioned(right: -30, top: -24, child: Icon(Icons.shield_rounded, size: compact ? 180 : 380, color: Color(0x143488F5))),
        Positioned(left: 18, bottom: 18, child: Icon(Icons.casino_rounded, size: compact ? 52 : 90, color: Color(0xFF3488F5))),
        Padding(
          padding: EdgeInsets.all(compact ? 18 : 34),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('POLEANA', style: woodTitleStyle.copyWith(fontSize: compact ? 24 : 44, letterSpacing: 3)),
              const SizedBox(height: 8),
              Text('Táctica, suerte y libertad.', style: woodTitleStyle.copyWith(fontSize: compact ? 15 : 22)),
              const SizedBox(height: 8),
              const Text('Cada lanzamiento abre una oportunidad. Reúne a tu equipo y encuentra la salida.',
                style: TextStyle(color: Wood.muted, height: 1.45)),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _brandMark() => Container(
    width: 48, height: 48,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      gradient: Wood.amberGradient,
      boxShadow: const [BoxShadow(color: Color(0x44FFB52E), blurRadius: 16)],
    ),
    child: const Icon(Icons.casino_rounded, color: Wood.onAmber, size: 28),
  );

  Widget _roundIcon(IconData icon, String tooltip, VoidCallback action) => Material(
    color: Wood.panel, shape: const CircleBorder(side: BorderSide(color: Wood.line)),
    child: IconButton(tooltip: tooltip, onPressed: action, icon: Icon(icon, color: Wood.ink)),
  );

  Widget _sectionTitle(String value) => Text(value, style: woodLabelStyle.copyWith(letterSpacing: 1.8));

  Widget _glassPanel({required List<Widget> children}) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Wood.panel.withValues(alpha: .92),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: Wood.line),
      boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 18, offset: Offset(0,8))],
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
  );

  Widget _segment(String label, bool selected, VoidCallback onTap) => Material(
    color: selected ? Wood.blue : Wood.chipBg,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: selected ? Wood.blue : Wood.line)),
    child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(16),
      child: SizedBox(height: 54, child: Center(child: Text(label,
        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900,
          color: selected ? Colors.white : Wood.ink))))),
  );

  Widget _modeButton({required Key key, required String title, required String subtitle,
    required IconData icon, required bool selected, required VoidCallback onTap}) => Material(
    key: key,
    color: selected ? const Color(0x334C9EFF) : Wood.chipBg,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: selected ? Wood.blue : Wood.line, width: selected ? 1.7 : 1)),
    child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(18),
      child: Padding(padding: const EdgeInsets.all(15), child: Row(children: [
        Container(width: 42, height: 42,
          decoration: BoxDecoration(color: const Color(0x224C9EFF), borderRadius: BorderRadius.circular(13)),
          child: Icon(icon, color: selected ? Wood.blue : Wood.muted)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: Wood.ink, fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 3),
          Text(subtitle, style: const TextStyle(color: Wood.muted, fontSize: 12)),
        ])),
        Icon(selected ? Icons.check_circle : Icons.circle_outlined,
          color: selected ? Wood.success : Wood.muted),
      ])),
    ),
  );

  Widget _colorPick(PlayerColor c) {
    final selected=humanColor==c;
    return Material(
      key: ValueKey('color-${c.name}-button'),
      color: Wood.chipBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: selected ? playerTint(c) : Wood.line, width: selected ? 2.2 : 1)),
      child: InkWell(onTap: () => setState(() => humanColor=c), borderRadius: BorderRadius.circular(15),
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 13,height:13,decoration: BoxDecoration(color: playerTint(c),shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Text(c.label, style: const TextStyle(color: Wood.ink,fontWeight: FontWeight.w800)),
            if(selected) ...[const SizedBox(width:5), const Icon(Icons.check,size:15,color:Wood.success)],
          ]),
        ),
      ),
    );
  }

  Widget _nameField() => TextField(
    onChanged: (v) => playerName=v.trim().isEmpty ? 'Jugador 1' : v.trim(),
    style: const TextStyle(color: Wood.ink),
    decoration: InputDecoration(
      labelText: 'Nombre del jugador',
      labelStyle: const TextStyle(color: Wood.muted),
      prefixIcon: const Icon(Icons.person_outline,color:Wood.blue),
      filled: true, fillColor: Wood.chipBg,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color:Wood.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color:Wood.line)),
    ),
  );

  Widget _secondaryAction(IconData icon, String label, VoidCallback action) => OutlinedButton.icon(
    onPressed: action, icon: Icon(icon,size:18), label: Text(label),
    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical:15)),
  );

  void _openLobby() {
    final colors=PlayerColor.values.take(playerCount).toList();
    final configs=<PlayerConfig>[];
    for(var i=0;i<playerCount;i++){
      configs.add(PlayerConfig(
        name:i==0?playerName:'Jugador ${i+1}',
        color:colors[i],isCpu:false,
      ));
    }
    Navigator.push(context,MaterialPageRoute(
      builder:(_)=>LobbyScreen(configs:configs,allow3d:widget.allow3d,sound:sound,haptics:haptics),
    ));
  }

  void _startGame() {
    final colors=PlayerColor.values.take(playerCount).toList();
    final configs=<PlayerConfig>[];
    for(var i=0;i<playerCount;i++){
      final isHuman=!vsCpu || colors[i]==humanColor;
      configs.add(PlayerConfig(
        name: isHuman ? (vsCpu ? playerName : (i==0 ? playerName : 'Jugador ${i+1}')) : 'CPU ${colors[i].label}',
        color: colors[i], isCpu: !isHuman,
      ));
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => GameScreen(configs:configs,allow3d:widget.allow3d,sound:sound,haptics:haptics)));
  }

  void _showOptions() {
    showModalBottomSheet(context:context,backgroundColor:Wood.panel2,showDragHandle:true,
      builder:(ctx)=>StatefulBuilder(builder:(ctx,setSheet)=>SafeArea(child:Padding(
        padding:const EdgeInsets.fromLTRB(22,8,22,28),child:Column(mainAxisSize:MainAxisSize.min,children:[
          Align(alignment:Alignment.centerLeft,child:Text('Opciones',style:woodTitleStyle.copyWith(fontSize:24))),
          SwitchListTile(value:sound,title:const Text('Sonido'),subtitle:const Text('Efectos de dados y movimientos'),onChanged:(v){setState(()=>sound=v);setSheet(()=>sound=v);}),
          SwitchListTile(value:haptics,title:const Text('Respuesta táctil'),subtitle:const Text('Vibración al tocar y capturar'),onChanged:(v){setState(()=>haptics=v);setSheet(()=>haptics=v);}),
        ]),
      ))));
  }

  void _showProfile() {
    showDialog(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Perfil'),
      content:SizedBox(width:360,child:FutureBuilder<LocalPlayerStats>(
        future:LocalStats.forPlayer(playerName),
        builder:(context,snapshot){
          final stats=snapshot.data ?? LocalPlayerStats(name:playerName,games:0,wins:0);
          return Column(mainAxisSize:MainAxisSize.min,children:[
            CircleAvatar(radius:34,backgroundColor:Wood.blue,child:const Icon(Icons.person,size:38,color:Colors.white)),
            const SizedBox(height:14),
            Text(playerName,style:woodTitleStyle.copyWith(fontSize:20)),
            const SizedBox(height:18),
            const Align(alignment:Alignment.centerLeft,child:Text('ESTADÍSTICAS',style:woodLabelStyle)),
            const SizedBox(height:10),
            _statLine('Partidas jugadas','${stats.games}'),
            _statLine('Victorias','${stats.wins}'),
            _statLine('Efectividad','${(stats.winRate*100).round()}%'),
          ]);
        },
      )),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cerrar')),
        FilledButton(onPressed:() async {
          var edited=playerName;
          await showDialog<void>(context:ctx,builder:(editContext)=>AlertDialog(
            title:const Text('Editar nombre'),
            content:TextFormField(initialValue:playerName,autofocus:true,
              onChanged:(value)=>edited=value,
              decoration:const InputDecoration(labelText:'Nombre del jugador')),
            actions:[
              TextButton(onPressed:()=>Navigator.pop(editContext),child:const Text('Cancelar')),
              FilledButton(onPressed:()=>Navigator.pop(editContext),child:const Text('Guardar')),
            ],
          ));
          if(!mounted)return;
          final nextName=edited.trim().isEmpty?'Jugador 1':edited.trim();
          await LocalStats.renamePlayer(playerName,nextName);
          setState(()=>playerName=nextName);
          if(ctx.mounted)Navigator.pop(ctx);
          _showProfile();
        },child:const Text('Editar nombre')),
      ],
    ));
  }

  Widget _statLine(String label,String value)=>Padding(
    padding:const EdgeInsets.symmetric(vertical:6),
    child:Row(children:[
      Expanded(child:Text(label,style:const TextStyle(color:Wood.muted))),
      Text(value,style:const TextStyle(color:Wood.ink,fontWeight:FontWeight.w800)),
    ]),
  );

  void _showResults() {
    showDialog(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Resultados'),
      content:SizedBox(width:380,child:FutureBuilder<List<LocalPlayerStats>>(
        future:LocalStats.leaderboard(),
        builder:(context,snapshot){
          final entries=snapshot.data ?? const <LocalPlayerStats>[];
          if(entries.isEmpty)return const Padding(
            padding:EdgeInsets.symmetric(vertical:20),
            child:Text('Todavía no hay partidas terminadas. Juega una partida para crear la clasificación.',
              textAlign:TextAlign.center,style:TextStyle(color:Wood.muted)),
          );
          return Column(mainAxisSize:MainAxisSize.min,children:[
            const Row(children:[
              Expanded(child:Text('Jugador',style:woodLabelStyle)),
              Text('Victorias',style:woodLabelStyle),
            ]),
            const SizedBox(height:10),
            for(var i=0;i<entries.length;i++)
              Container(
                margin:const EdgeInsets.only(bottom:7),
                padding:const EdgeInsets.symmetric(horizontal:12,vertical:11),
                decoration:BoxDecoration(
                  color:i.isEven?Wood.chipBg:Colors.transparent,
                  borderRadius:BorderRadius.circular(12),
                ),
                child:Row(children:[
                  Expanded(child:Text('${i+1} · ${entries[i].name}',style:const TextStyle(color:Wood.ink))),
                  Text('${entries[i].wins}',style:const TextStyle(color:Wood.ink,fontWeight:FontWeight.w800)),
                ]),
              ),
          ]);
        },
      )),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Volver al menú'))],
    ));
  }
}
