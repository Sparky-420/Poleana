import 'dart:math' as math;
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
      backgroundColor: const Color(0xFF07111F),
      body: SafeArea(child: LayoutBuilder(builder: (context, constraints) {
        final wide = constraints.maxWidth >= 720;
        final menu = _mainMenu();
        final hero = _homeHero(compact: !wide);
        if (wide) return Row(children: [
          Expanded(flex: 5, child: Padding(padding: const EdgeInsets.fromLTRB(28, 26, 18, 26), child: menu)),
          Expanded(flex: 7, child: Padding(padding: const EdgeInsets.fromLTRB(0, 20, 24, 20), child: hero)),
        ]);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            hero, const SizedBox(height: 18), menu,
          ]),
        );
      })),
    );
  }

  Widget _mainMenu() => Container(
    padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
    decoration: BoxDecoration(
      color: const Color(0xE9162A40), borderRadius: BorderRadius.circular(26),
      border: Border.all(color: const Color(0x557E9AB8)),
      boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 24, offset: Offset(0, 12))],
    ),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        _brandMark(), const SizedBox(width: 12),
        Expanded(child: Text('POLEANA', style: woodTitleStyle.copyWith(fontSize: 27, letterSpacing: 2.8))),
        _roundIcon(Icons.person_outline, 'Perfil', _showProfile), const SizedBox(width: 7),
        _roundIcon(Icons.tune_rounded, 'Opciones', _showOptions),
      ]),
      const SizedBox(height: 28),
      Text('EL CLÁSICO MEXICANO', style: woodLabelStyle.copyWith(letterSpacing: 2)),
      const SizedBox(height: 7),
      Text('La libertad se gana\\njugada a jugada.', style: woodTitleStyle.copyWith(fontSize: 29, height: 1.12)),
      const SizedBox(height: 24),
      AmberButton(key: const ValueKey('start-game-button'), label: 'Iniciar partida',
        icon: Icons.play_arrow_rounded, height: 60, onPressed: _chooseTeam),
      const SizedBox(height: 10),
      _menuAction(Icons.tune_rounded, 'Opciones', _showOptions),
      _menuAction(Icons.person_outline, 'Perfil', _showProfile),
      _menuAction(Icons.menu_book_rounded, 'Aprende jugando', () => Navigator.push(
        context, MaterialPageRoute(builder: (_) => const RulesScreen()))),
      _menuAction(Icons.leaderboard_rounded, 'Resultados', _showResults),
      const SizedBox(height: 12),
      const Text('Tablero 3D interactivo · Partidas locales y contra CPU',
        textAlign: TextAlign.center, style: TextStyle(color: Wood.muted, fontSize: 11)),
    ]),
  );

  Widget _menuAction(IconData icon, String label, VoidCallback action) {
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          onTap: action,
          borderRadius: BorderRadius.circular(15),
          child: Container(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: const Color(0x33102035),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0x223F5D7B)),
            ),
            child: Row(children: [
              Icon(icon, color: Wood.muted, size: 20),
              const SizedBox(width: 12),
              Expanded(child: Text(label,
                style: const TextStyle(color: Wood.ink, fontWeight: FontWeight.w700))),
              const Icon(Icons.chevron_right_rounded, color: Wood.muted),
            ]),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseTeam() async {
    final nameController = TextEditingController(text: playerName);
    var selected = humanColor;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
        backgroundColor: Wood.panel2,
        title: Text('Elige tu equipo', style: woodTitleStyle.copyWith(fontSize: 24)),
        content: SizedBox(width: 360, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(controller: nameController, style: const TextStyle(color: Wood.ink),
            decoration: const InputDecoration(labelText: 'Nombre del jugador')),
          const SizedBox(height: 18),
          Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.spaceBetween, children: [
            for (final color in activeColors)
              InkWell(onTap: () => setDialogState(() => selected = color), borderRadius: BorderRadius.circular(30),
                child: Container(width: 48, height: 48,
                  decoration: BoxDecoration(color: playerTint(color), shape: BoxShape.circle,
                    border: Border.all(color: selected == color ? Colors.white : Colors.white24, width: selected == color ? 3 : 1),
                    boxShadow: selected == color ? [BoxShadow(color: playerTint(color).withValues(alpha: .55), blurRadius: 14)] : null),
                  child: selected == color ? const Icon(Icons.check, color: Colors.white) : null)),
          ]),
          const SizedBox(height: 14),
          Text('Jugadores: $playerCount · ${vsCpu ? 'Contra CPU' : 'Partida local'}',
            style: const TextStyle(color: Wood.muted, fontSize: 12)),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Continuar')),
        ],
      )),
    );
    if (confirmed == true && mounted) {
      setState(() {
        playerName = nameController.text.trim().isEmpty ? 'Jugador 1' : nameController.text.trim();
        humanColor = selected;
      });
      _startGame();
    }
    nameController.dispose();
  }

  Widget _homeHero({bool compact = false}) => Container(
    height: compact ? 320 : 560,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(28),
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFF263B50), Color(0xFF101D2D), Color(0xFF070E18)]),
      border: Border.all(color: const Color(0x557E9AB8)),
      boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 30, offset: Offset(0, 16))],
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(children: [
      Positioned(top: -100, right: -60, child: Container(width: 330, height: 330,
        decoration: BoxDecoration(shape: BoxShape.circle,
          gradient: RadialGradient(colors: [const Color(0x664C9EFF), Colors.transparent])))),
      Positioned(bottom: -80, left: -40, child: Container(width: 280, height: 280,
        decoration: BoxDecoration(shape: BoxShape.circle,
          gradient: RadialGradient(colors: [const Color(0x66E58B35), Colors.transparent])))),
      Positioned.fill(child: CustomPaint(painter: _HeroLinesPainter())),
      Padding(
        padding: EdgeInsets.all(compact ? 20 : 34),
        child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('POLEANA', style: woodTitleStyle.copyWith(fontSize: compact ? 23 : 34, letterSpacing: 3.5)),
            Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(color: const Color(0x55203349), borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0x557E9AB8))),
              child: const Text('EDICIÓN 3D', style: TextStyle(color: Wood.muted, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w800))),
          ]),
          SizedBox(height: compact ? 12 : 20),
          Expanded(child: Center(child: LayoutBuilder(builder: (context, box) {
            final size = math.min(box.maxWidth, box.maxHeight);
            return SizedBox(width: size, height: size * .82, child: Stack(alignment: Alignment.center, children: [
              Transform.rotate(angle: -.13, child: Container(
                width: size * .82, height: size * .62,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Color(0xFF9A673B), Color(0xFF422817), Color(0xFF1A120E)]),
                  border: Border.all(color: const Color(0xFFB98A55), width: 5),
                  boxShadow: const [BoxShadow(color: Colors.black87, blurRadius: 28, offset: Offset(0, 18))],
                ),
                child: Padding(padding: const EdgeInsets.all(10), child: DecoratedBox(
                  decoration: BoxDecoration(color: const Color(0xFF241A13), border: Border.all(color: const Color(0x66D5B17B))),
                  child: GridView.count(crossAxisCount: 8, physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero, children: List.generate(64, (i) => Container(
                      margin: const EdgeInsets.all(1),
                      decoration: BoxDecoration(color: (i ~/ 8 + i % 8).isEven ? const Color(0xFF9C754E) : const Color(0xFF503923)),
                    )),
                  ),
                )),
              )),
              for (var i = 0; i < 4; i++)
                Positioned(
                  left: size * (.13 + (i % 2) * .56),
                  top: size * (.12 + (i ~/ 2) * .43),
                  child: Container(width: size * .20, height: size * .20,
                    decoration: BoxDecoration(shape: BoxShape.circle,
                      color: [Wood.blue, Wood.red, Wood.yellow, Wood.green][i].withValues(alpha: .22),
                      border: Border.all(color: [Wood.blue, Wood.red, Wood.yellow, Wood.green][i], width: 2),
                      boxShadow: [BoxShadow(color: [Wood.blue, Wood.red, Wood.yellow, Wood.green][i].withValues(alpha: .55), blurRadius: 18)]),
                    child: Icon(Icons.person, color: [Wood.blue, Wood.red, Wood.yellow, Wood.green][i], size: size * .12),
                  ),
                ),
              Positioned(bottom: 0, child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(color: const Color(0xDD0A1728), borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0x668AB6E5))),
                child: const Text('ESTRATEGIA · SUERTE · LIBERTAD',
                  style: TextStyle(color: Wood.ink, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
              )),
            ]));
          }))),
          const SizedBox(height: 12),
          Text('Cada movimiento cuenta.', style: woodTitleStyle.copyWith(fontSize: compact ? 21 : 29)),
          const SizedBox(height: 6),
          const Text('Reúne a tu equipo, esquiva a la policía y encuentra la salida.',
            style: TextStyle(color: Wood.muted, height: 1.45)),
        ]),
      ),
    ]),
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


class _HeroLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = const Color(0x1FFFFFFF)
      ..strokeWidth = 1;
    for (var i = -size.height; i < size.width + size.height; i += 34) {
      canvas.drawLine(Offset(i.toDouble(), 0), Offset(i + size.height, size.height), line);
    }
    final glow = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x224C9EFF), Colors.transparent],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * .72, size.height * .28),
        radius: size.width * .55,
      ));
    canvas.drawRect(Offset.zero & size, glow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
