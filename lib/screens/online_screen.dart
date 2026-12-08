// Jugar en línea: entrar con Google y salas privadas con amigos.
//
// Primero se entra con la cuenta de Google (el perfil se muestra
// arriba). Después se crea una sala privada (se comparte su código)
// o se entra a una con su código. Todavía no hay emparejamiento
// abierto con desconocidos: eso viene después.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../online/auth_service.dart';
import '../online/room_code.dart';
import '../online/room_service.dart';
import '../widgets/poleana_theme.dart';
import '../widgets/poleana_ui.dart';
import 'room_lobby_screen.dart';

class OnlineScreen extends StatefulWidget {
  const OnlineScreen({super.key});

  @override
  State<OnlineScreen> createState() => _OnlineScreenState();
}

class _OnlineScreenState extends State<OnlineScreen> {
  final _authService = AuthService();
  final _roomService = RoomService();
  final _codeController = TextEditingController();
  int _maxPlayers = 2;
  bool _busy = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _signIn() async {
    setState(() => _busy = true);
    try {
      await _authService.signInWithGoogle();
    } catch (e) {
      _showError('No se pudo entrar con Google: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    setState(() => _busy = true);
    try {
      await _authService.signOut();
    } catch (e) {
      _showError('No se pudo cerrar sesión: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createRoom(User user) async {
    setState(() => _busy = true);
    try {
      final room = await _roomService.createRoom(
        host: user,
        maxPlayers: _maxPlayers,
      );
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RoomLobbyScreen(
            code: room.code,
            user: user,
            roomService: _roomService,
          ),
        ),
      );
    } on RoomException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('No se pudo crear la sala: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _joinRoom(User user) async {
    final code = normalizeRoomCode(_codeController.text);
    if (!isValidRoomCode(code)) {
      _showError('El código debe tener 6 letras o números.');
      return;
    }
    setState(() => _busy = true);
    try {
      final room = await _roomService.joinRoom(code: code, user: user);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RoomLobbyScreen(
            code: room.code,
            user: user,
            roomService: _roomService,
          ),
        ),
      );
    } on RoomException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('No se pudo entrar a la sala: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Jugar en línea')),
      body: StreamBuilder<User?>(
        stream: _authService.authStateChanges,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final user = snapshot.data;
          if (user == null) return _signInView();
          return _lobbyMenu(user);
        },
      ),
    );
  }

  Widget _signInView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 32),
          const Icon(Icons.group,
              size: 72, color: PoleanaColors.blue),
          const SizedBox(height: 16),
          const Text(
            'Juega con tus amigos,\nestés donde estés.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: PoleanaColors.cream,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Entra con tu cuenta de Google para crear una sala '
            'privada e invitar a tus amigos con un código.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: PoleanaColors.creamAlt,
              fontSize: 16,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 32),
          PoleanaButton(
            label: _busy ? 'Entrando…' : 'Entrar con Google',
            icon: Icons.login,
            onPressed: _busy ? null : _signIn,
          ),
          const SizedBox(height: 16),
          const Text(
            'Tu sesión se guarda en este teléfono, no tendrás '
            'que volver a entrar cada vez.',
            textAlign: TextAlign.center,
            style: TextStyle(color: PoleanaColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _lobbyMenu(User user) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _profileCard(user),
          const SizedBox(height: 24),
          const Text(
            'Crear sala privada',
            style: TextStyle(
              color: PoleanaColors.cream,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [2, 3, 4].map((n) {
              final selected = _maxPlayers == n;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: PoleanaButton(
                    label: '$n jugadores',
                    variant: selected
                        ? PoleanaButtonVariant.primary
                        : PoleanaButtonVariant.ghost,
                    height: 56,
                    fontSize: 16,
                    onPressed: _busy
                        ? null
                        : () => setState(() => _maxPlayers = n),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          PoleanaButton(
            label: _busy ? 'Creando…' : 'Crear sala',
            icon: Icons.add,
            height: 64,
            onPressed: _busy ? null : () => _createRoom(user),
          ),
          const SizedBox(height: 24),
          const Text(
            'Unirse a una sala',
            style: TextStyle(
              color: PoleanaColors.cream,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _codeController,
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 6,
                  style: const TextStyle(color: PoleanaColors.cream),
                  decoration: const InputDecoration(
                    labelText: 'Código de la sala',
                    hintText: 'ABC123',
                    counterText: '',
                  ),
                  onSubmitted: (_) => _joinRoom(user),
                ),
              ),
              const SizedBox(width: 8),
              PoleanaButton(
                label: 'Unirse',
                height: 56,
                fontSize: 18,
                expanded: false,
                onPressed: _busy ? null : () => _joinRoom(user),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Si saliste de una partida, vuelve a entrar con el mismo '
            'código y recuperas tu lugar y tus piezas.',
            textAlign: TextAlign.center,
            style: TextStyle(color: PoleanaColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _profileCard(User user) {
    return PoleanaPanel(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundImage: user.photoURL != null
                ? NetworkImage(user.photoURL!)
                : null,
            child: user.photoURL == null
                ? const Icon(Icons.person, size: 32)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.displayName ?? 'Jugador',
                  style: const TextStyle(
                    color: PoleanaColors.cream,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  user.email ?? '',
                  style: const TextStyle(color: PoleanaColors.muted),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: _busy ? null : _signOut,
            child: const Text(
              'Salir',
              style: TextStyle(color: PoleanaColors.red),
            ),
          ),
        ],
      ),
    );
  }
}
