// Sala de espera de una partida privada.
//
// Muestra el código para compartir, quiénes ya entraron y su
// pieza. El anfitrión empieza la partida cuando haya mínimo
// 2 jugadores. Si sales de aquí, tu lugar queda guardado: vuelve
// a entrar con el mismo código.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/poleana_engine.dart';
import '../online/room_service.dart';
import '../online/room_state.dart';
import '../widgets/chess_theme.dart';
import '../widgets/player_colors.dart';
import 'online_game_screen.dart';

class RoomLobbyScreen extends StatefulWidget {
  const RoomLobbyScreen({
    super.key,
    required this.code,
    required this.user,
    required this.roomService,
  });

  final String code;
  final User user;
  final RoomService roomService;

  @override
  State<RoomLobbyScreen> createState() => _RoomLobbyScreenState();
}

class _RoomLobbyScreenState extends State<RoomLobbyScreen> {
  bool _busy = false;
  bool _navigatedToGame = false;

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _startGame() async {
    setState(() => _busy = true);
    try {
      await widget.roomService.startGame(
        code: widget.code,
        uid: widget.user.uid,
      );
    } on RoomException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('No se pudo empezar la partida: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _goToGame() {
    if (_navigatedToGame || !mounted) return;
    _navigatedToGame = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OnlineGameScreen(
            code: widget.code,
            user: widget.user,
            roomService: widget.roomService,
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Sala ${widget.code}')),
      body: StreamBuilder<RoomState>(
        stream: widget.roomService.watchRoom(widget.code),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'No se pudo cargar la sala: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final room = snapshot.data!;
          if (room.status != RoomStatus.waiting) {
            _goToGame();
          }
          final isHost = room.hostUid == widget.user.uid;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Comparte este código con tus amigos:',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: room.code));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Código copiado')),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: WoodPalette.cell,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: WoodPalette.frame, width: 2),
                    ),
                    child: Text(
                      room.code,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 8,
                        color: WoodPalette.frame,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Toca el código para copiarlo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 24),
                Text(
                  'Jugadores (${room.players.length}/${room.maxPlayers})',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...room.players.map((p) {
                  final isMe = p.uid == widget.user.uid;
                  final color = playerColorValue(p.color);
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundImage: p.photoUrl != null
                            ? NetworkImage(p.photoUrl!)
                            : null,
                        backgroundColor: color,
                        child: p.photoUrl == null
                            ? Text(
                                p.name.isNotEmpty
                                    ? p.name[0].toUpperCase()
                                    : '?',
                                style: TextStyle(
                                  color: onPlayerColor(p.color),
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              )
                            : null,
                      ),
                      title: Text(
                        '${p.name}${isMe ? ' (tú)' : ''}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(p.color.label),
                      trailing: p.isHost
                          ? const Chip(label: Text('Anfitrión'))
                          : null,
                    ),
                  );
                }),
                const SizedBox(height: 24),
                if (isHost)
                  ElevatedButton(
                    onPressed: _busy || room.players.length < 2
                        ? null
                        : _startGame,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      backgroundColor: WoodPalette.frame,
                      foregroundColor: Colors.white,
                    ),
                    child: Text(
                      _busy
                          ? 'Empezando…'
                          : 'Empezar partida (${room.players.length} jugadores)',
                      style: const TextStyle(fontSize: 20),
                    ),
                  )
                else
                  const Text(
                    'Esperando a que el anfitrión empiece la partida…',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16),
                  ),
                const SizedBox(height: 16),
                const Text(
                  'Si sales de la sala, tu lugar queda guardado: '
                  'vuelve a entrar con el mismo código.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
