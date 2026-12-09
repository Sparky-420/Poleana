import 'package:flutter/material.dart';
import '../game/poleana_engine.dart';
import '../theme/wood_theme.dart';
import 'game_screen.dart';

Color playerTint(PlayerColor color) => switch (color) {
  PlayerColor.red => const Color(0xFFFF4B52),
  PlayerColor.blue => const Color(0xFF3488F5),
  PlayerColor.green => const Color(0xFF35C98B),
  PlayerColor.yellow => const Color(0xFFFFC928),
};

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key, required this.configs, required this.allow3d, this.sound = true, this.haptics = true});
  final List<PlayerConfig> configs;
  final bool allow3d;
  final bool sound;
  final bool haptics;
  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  late final List<TextEditingController> _names;
  late final List<bool> _ready;
  final _message = TextEditingController();
  final List<String> _chat = ['Sala local creada. ¡Que comience la partida!'];

  @override
  void initState() {
    super.initState();
    _names = widget.configs.map((p) => TextEditingController(text: p.name)).toList();
    _ready = List<bool>.filled(widget.configs.length, true);
  }

  @override
  void dispose() {
    for (final c in _names) { c.dispose(); }
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: WoodBackground(child: SafeArea(child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(children: [
        Row(children: [
          IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back)),
          Expanded(child: Text('Lobby de juego', style: woodTitleStyle.copyWith(fontSize: 25))),
          const Icon(Icons.wifi_tethering, color: Wood.success),
          const SizedBox(width: 6),
          const Text('LOCAL', style: woodLabelStyle),
        ]),
        const SizedBox(height: 12),
        Expanded(child: LayoutBuilder(builder: (context, constraints) {
          if (constraints.maxWidth >= 680) {
            return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(flex: 5, child: _teamPanel()),
              const SizedBox(width: 14),
              Expanded(flex: 7, child: _chatPanel()),
            ]);
          }
          return Column(children: [
            _teamPanel(),
            const SizedBox(height: 12),
            Expanded(child: _chatPanel()),
          ]);
        })),
        const SizedBox(height: 14),
        AmberButton(label: 'Estoy listo · Comenzar', icon: Icons.play_arrow_rounded, onPressed: _start),
        const SizedBox(height: 6),
        const Text('Sala local en este dispositivo; no requiere conexión.', style: TextStyle(color: Wood.muted, fontSize: 11)),
      ]),
    ))),
  );

  Widget _teamPanel() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Wood.panel, borderRadius: BorderRadius.circular(22), border: Border.all(color: Wood.line)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      const Text('TU EQUIPO', style: woodLabelStyle),
      const SizedBox(height: 12),
      for(var i=0;i<widget.configs.length;i++) _playerRow(i),
    ]),
  );

  Widget _chatPanel() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Wood.panel, borderRadius: BorderRadius.circular(22), border: Border.all(color: Wood.line)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('CHAT DE LA SALA', style: woodLabelStyle),
      const SizedBox(height: 10),
      Expanded(child: ListView(children: [
        for(final line in _chat) Align(alignment: Alignment.centerLeft, child: Container(
          margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(color: Wood.chipBg, borderRadius: BorderRadius.circular(14)),
          child: Text(line, style: const TextStyle(color: Wood.ink)),
        )),
      ])),
      Row(children: [
        Expanded(child: TextField(controller: _message, onSubmitted: (_) => _send(),
          style: const TextStyle(color: Wood.ink),
          decoration: InputDecoration(hintText: 'Escribe un mensaje…', hintStyle: const TextStyle(color: Wood.muted),
            filled: true, fillColor: Wood.chipBg, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none)))),
        IconButton(onPressed: _send, icon: const Icon(Icons.send_rounded, color: Wood.blue)),
      ]),
    ]),
  );

  Widget _playerRow(int i) {
    final p=widget.configs[i];
    return Padding(padding: const EdgeInsets.only(bottom: 9), child: Row(children: [
      Container(width: 12,height: 12,decoration: BoxDecoration(color: playerTint(p.color),shape: BoxShape.circle)),
      const SizedBox(width: 9),
      Expanded(child: TextField(controller: _names[i], style: const TextStyle(color: Wood.ink,fontWeight: FontWeight.w700),
        decoration: InputDecoration(isDense:true, hintText:'Nombre', filled:true,fillColor:Wood.chipBg,
          border:OutlineInputBorder(borderRadius:BorderRadius.circular(12),borderSide:BorderSide.none)))),
      const SizedBox(width: 8),
      FilterChip(label: Text(_ready[i]?'Listo':'Preparando'), selected:_ready[i],
        onSelected:(v)=>setState(()=>_ready[i]=v),
        selectedColor:const Color(0x3343D6A0), checkmarkColor:Wood.success,
        labelStyle:TextStyle(color:_ready[i]?Wood.success:Wood.muted)),
    ]));
  }

  void _send() {
    final text=_message.text.trim();
    if(text.isEmpty)return;
    setState(()=>_chat.add('${_names.first.text.trim().isEmpty?'Jugador 1':_names.first.text.trim()}: $text'));
    _message.clear();
  }

  void _start() {
    if(_ready.any((v)=>!v)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Todos los jugadores deben marcarse como listos.')));
      return;
    }
    final configs=<PlayerConfig>[];
    for(var i=0;i<widget.configs.length;i++){
      final p=widget.configs[i];
      configs.add(PlayerConfig(name:_names[i].text.trim().isEmpty?'Jugador ${i+1}':_names[i].text.trim(),color:p.color,isCpu:false));
    }
    Navigator.pushReplacement(context,MaterialPageRoute(builder:(_)=>GameScreen(configs:configs,allow3d:widget.allow3d,sound:widget.sound,haptics:widget.haptics)));
  }
}
