// Salas privadas en Firestore (colección `rooms`).
//
// El documento de la sala tiene como ID el código de 6 caracteres,
// así unirse con el código es una lectura directa. El lugar de
// cada jugador queda guardado en el documento: si alguien sale
// de la app a mitad de partida, vuelve a entrar con el mismo
// código y recupera su color y sus fichas.
//
// Las escrituras de jugadas usan optimistic concurrency (campo
// `version`): si el estado cambió desde que se leyó, se rechaza
// y la UI se actualiza con el snapshot nuevo. Así dos clientes no
// se pisan.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../game/poleana_engine.dart';
import 'room_code.dart';
import 'room_state.dart';

class RoomException implements Exception {
  RoomException(this.message);
  final String message;
  @override
  String toString() => message;
}

class RoomService {
  RoomService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _rooms =>
      _firestore.collection('rooms');

  RoomPlayer _playerFromUser(User user, PlayerColor color,
      {bool isHost = false}) {
    return RoomPlayer(
      uid: user.uid,
      name: user.displayName ?? 'Jugador',
      photoUrl: user.photoURL,
      color: color,
      isHost: isHost,
    );
  }

  /// Crea una sala privada y devuelve su estado. El anfitrión es
  /// el jugador 0 (Rojo).
  Future<RoomState> createRoom({
    required User host,
    required int maxPlayers,
  }) async {
    assert(maxPlayers >= 2 && maxPlayers <= 4);
    for (var attempt = 0; attempt < 5; attempt++) {
      final code = generateRoomCode();
      final doc = _rooms.doc(code);
      final snap = await doc.get();
      if (snap.exists) continue;
      final room = RoomState(
        code: code,
        status: RoomStatus.waiting,
        hostUid: host.uid,
        maxPlayers: maxPlayers,
        players: [_playerFromUser(host, PlayerColor.red, isHost: true)],
        version: 1,
        updatedAtMillis: DateTime.now().millisecondsSinceEpoch,
      );
      await doc.set(room.toMap());
      return room;
    }
    throw RoomException(
      'No se pudo generar un código de sala, inténtalo de nuevo.',
    );
  }

  /// Unirse a una sala con su código. Si el usuario ya tiene un
  /// lugar guardado (salió y vuelve), lo recupera tal cual.
  Future<RoomState> joinRoom({
    required String code,
    required User user,
  }) async {
    final normalized = normalizeRoomCode(code);
    if (!isValidRoomCode(normalized)) {
      throw RoomException('El código debe tener 6 letras o números.');
    }
    final doc = _rooms.doc(normalized);
    return _firestore.runTransaction((tx) async {
      final snap = await tx.get(doc);
      if (!snap.exists) {
        throw RoomException('No existe una sala con ese código.');
      }
      final current = RoomState.fromMap(snap.id, snap.data()!);
      // Reingreso: el jugador ya tiene su lugar guardado.
      if (current.playerIndexFor(user.uid) != null) return current;
      if (current.status != RoomStatus.waiting) {
        throw RoomException('La partida ya empezó.');
      }
      if (current.isFull) {
        throw RoomException('La sala está llena.');
      }
      final taken = current.players.map((p) => p.color).toSet();
      final color =
          PlayerColor.values.firstWhere((c) => !taken.contains(c));
      final updated = current.copyWith(
        players: [
          ...current.players,
          _playerFromUser(user, color),
        ],
        version: current.version + 1,
        updatedAtMillis: DateTime.now().millisecondsSinceEpoch,
      );
      tx.set(doc, updated.toMap());
      return updated;
    });
  }

  /// El anfitrión empieza la partida (mínimo 2 jugadores).
  Future<RoomState> startGame({
    required String code,
    required String uid,
  }) async {
    final doc = _rooms.doc(code);
    return _firestore.runTransaction((tx) async {
      final snap = await tx.get(doc);
      if (!snap.exists) throw RoomException('La sala no existe.');
      final current = RoomState.fromMap(snap.id, snap.data()!);
      if (current.hostUid != uid) {
        throw RoomException('Solo el anfitrión puede empezar la partida.');
      }
      if (current.status != RoomStatus.waiting) {
        throw RoomException('La partida ya empezó.');
      }
      if (current.players.length < 2) {
        throw RoomException('Faltan jugadores (mínimo 2).');
      }
      final game = PoleanaGame.fromConfigs(current.playerConfigs);
      // Sorteo inicial (v3.3): el ganador del sorteo empieza.
      game.performFullDraw();
      final updated = current.copyWith(
        status: RoomStatus.playing,
        game: GameStateData.fromGame(game),
        lastAction: GameAction(
          type: GameActionType.start,
          playerIndex: game.currentPlayerIndex,
        ),
        log: [
          ...current.log,
          '¡Empezó la partida! Sorteo: empieza '
              '${game.currentPlayer.name}.',
        ],
        version: current.version + 1,
        updatedAtMillis: DateTime.now().millisecondsSinceEpoch,
      );
      tx.set(doc, updated.toMap());
      return updated;
    });
  }

  /// Cambios de la sala en tiempo real.
  Stream<RoomState> watchRoom(String code) {
    return _rooms.doc(code).snapshots().map((snap) {
      final data = snap.data();
      if (data == null) throw RoomException('La sala ya no existe.');
      return RoomState.fromMap(snap.id, data);
    });
  }

  /// Envía una jugada ya validada con el motor local.
  /// [baseVersion] es la versión del estado que se usó para
  /// validar; si el estado cambió desde entonces, se rechaza.
  Future<void> submitGameAction({
    required String code,
    required String uid,
    required int baseVersion,
    required GameStateData newGame,
    required GameAction action,
    required String logEntry,
  }) async {
    final doc = _rooms.doc(code);
    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(doc);
      if (!snap.exists) throw RoomException('La sala no existe.');
      final current = RoomState.fromMap(snap.id, snap.data()!);
      if (current.version != baseVersion) {
        throw RoomException(
          'El estado de la partida cambió, actualizando…',
        );
      }
      if (current.status != RoomStatus.playing) {
        throw RoomException('La partida no está en curso.');
      }
      final myIndex = current.playerIndexFor(uid);
      if (myIndex == null) {
        throw RoomException('No estás en esta sala.');
      }
      if (current.game == null ||
          current.game!.currentPlayerIndex != myIndex) {
        throw RoomException('No es tu turno.');
      }
      final newStatus = newGame.winnerIndex != null
          ? RoomStatus.finished
          : RoomStatus.playing;
      final log = [...current.log, logEntry];
      final updated = current.copyWith(
        game: newGame,
        lastAction: action,
        log: log.length > 20 ? log.sublist(log.length - 20) : log,
        status: newStatus,
        version: current.version + 1,
        updatedAtMillis: DateTime.now().millisecondsSinceEpoch,
      );
      tx.set(doc, updated.toMap());
    });
  }
}
