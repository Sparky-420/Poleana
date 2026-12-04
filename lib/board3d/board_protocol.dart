// Protocolo Flutter <-> tablero 3D (sin dependencias de Flutter).
//
// Flutter manda: el motor v1 decide tiradas, jugadas legales y turnos.
// El tablero 3D solo muestra el estado y devuelve lo que toca el jugador.
//
// Flutter -> 3D:  setup, state, roll, move, options, camera
// 3D -> Flutter:  ready, error, pieceTap, chooseMove, animDone
import 'dart:convert';

import '../game/poleana_engine.dart';

const pieceTypeLabel = {
  PlayerColor.red: 'Peón',
  PlayerColor.blue: 'Torre',
  PlayerColor.green: 'Alfil',
  PlayerColor.yellow: 'Caballo',
};

String pieceKey(int playerIndex, int pieceId) => '$playerIndex-$pieceId';

Map<String, dynamic> encodeSetup(
  PoleanaGame game, {
  required PlayerColor viewer,
  required bool followTurn,
  required bool sound,
}) {
  return {
    'type': 'setup',
    'players': [
      for (final p in game.players)
        {
          'index': p.playerIndex,
          'color': p.color.name,
          'name': p.name,
          'isCpu': p.isCpu,
        },
    ],
    'viewerColor': viewer.name,
    'followTurn': followTurn,
    'sound': sound,
  };
}

/// Estado completo para el tablero. [moves] es la lista exacta de
/// jugadas que Flutter acepta ahora; los índices de `targets` apuntan
/// a esa lista y vuelven en el evento `chooseMove`.
Map<String, dynamic> encodeState(
  PoleanaGame game, {
  required List<Move> moves,
  required bool interactive,
  String? selectedKey,
}) {
  final current = game.currentPlayerIndex;
  final legal = <String>{};
  if (interactive) {
    for (final m in moves) {
      for (final id in m.pieceIds) {
        legal.add(pieceKey(current, id));
      }
    }
  }
  final targets = <Map<String, dynamic>>[];
  if (interactive && selectedKey != null) {
    final selectedId = int.parse(selectedKey.split('-')[1]);
    for (var i = 0; i < moves.length; i++) {
      final m = moves[i];
      if (!m.pieceIds.contains(selectedId)) continue;
      targets.add({
        'move': i,
        'player': current,
        'color': game.currentPlayer.color.name,
        'progress': m.targetProgress,
        'capture': m.isCapture,
      });
    }
  }
  return {
    'type': 'state',
    'current': current,
    'pieces': [
      for (final p in game.players)
        for (final piece in p.pieces)
          {'p': p.playerIndex, 'id': piece.id, 'progress': piece.progress},
    ],
    'legalPieces': legal.toList(),
    'selected': interactive ? selectedKey : null,
    'targets': targets,
    'dice': game.die1 != null && game.die2 != null
        ? [game.die1, game.die2]
        : null,
    'interactive': interactive,
    'winner': game.winnerIndex,
  };
}

Map<String, dynamic> encodeRoll(int id, int d1, int d2) =>
    {'type': 'roll', 'id': id, 'd1': d1, 'd2': d2};

/// Animación de una jugada. Se codifica ANTES de aplicarla al motor
/// para conocer el progreso de salida.
Map<String, dynamic> encodeMove(int id, PoleanaGame game, Move move) {
  final player = game.currentPlayer;
  final from = player.pieces[move.pieceIds.first].progress;
  Map<String, dynamic>? captured;
  if (move.isCapture) {
    final rival = game.players[move.capturedPlayerIndex!];
    captured = {
      'p': rival.playerIndex,
      'id': move.capturedPieceId,
      'color': rival.color.name,
    };
  }
  return {
    'type': 'move',
    'id': id,
    'player': player.playerIndex,
    'color': player.color.name,
    'pieceIds': move.pieceIds,
    'from': from,
    'to': move.targetProgress,
    'captured': captured,
  };
}

/// Texto del botón de una jugada.
String moveChipLabel(PoleanaGame game, Move m) {
  String label;
  switch (m.kind) {
    case MoveKind.exitStart:
      label = 'Salir a la casilla 0';
    case MoveKind.exitThree:
      label = 'Salir a la casilla 3';
    case MoveKind.exitSix:
      label = 'Salir a la casilla 6';
    case MoveKind.exitTower:
      label = 'Torre a la 0';
    case MoveKind.bonus:
      label = 'Bonus +10';
    case MoveKind.move:
      final dice = game.remainingDice;
      final isSum = dice.length == 2 &&
          m.steps == dice[0] + dice[1] &&
          !dice.contains(m.steps);
      label = isSum ? 'Suma ${m.steps}' : 'Mover ${m.steps} · dado';
  }
  if (m.pieceIds.length == 2 && m.kind != MoveKind.exitTower) {
    label += ' · torre';
  }
  if (m.isCapture) label += ' · come';
  if (m.targetProgress == PoleanaGame.finishProgress) label += ' · ¡libre!';
  return label;
}

sealed class BoardEvent {
  const BoardEvent();
}

class BoardReady extends BoardEvent {
  const BoardReady();
}

class BoardError extends BoardEvent {
  const BoardError(this.reason);
  final String reason;
}

class BoardPieceTap extends BoardEvent {
  const BoardPieceTap(this.playerIndex, this.pieceId);
  final int playerIndex;
  final int pieceId;
}

class BoardChooseMove extends BoardEvent {
  const BoardChooseMove(this.moveIndex);
  final int moveIndex;
}

class BoardAnimDone extends BoardEvent {
  const BoardAnimDone(this.id);
  final int id;
}

class BoardUnknown extends BoardEvent {
  const BoardUnknown(this.raw);
  final String raw;
}

BoardEvent decodeBoardEvent(String raw) {
  try {
    final data = jsonDecode(raw);
    if (data is! Map) return BoardUnknown(raw);
    int? asInt(Object? v) => v is num ? v.toInt() : null;
    switch (data['type']) {
      case 'ready':
        return const BoardReady();
      case 'error':
        return BoardError('${data['reason'] ?? 'desconocido'}');
      case 'pieceTap':
        final p = asInt(data['p']);
        final id = asInt(data['id']);
        if (p == null || id == null) return BoardUnknown(raw);
        return BoardPieceTap(p, id);
      case 'chooseMove':
        final i = asInt(data['move']);
        return i == null ? BoardUnknown(raw) : BoardChooseMove(i);
      case 'animDone':
        final id = asInt(data['id']);
        return id == null ? BoardUnknown(raw) : BoardAnimDone(id);
    }
  } catch (_) {
    // JSON inválido.
  }
  return BoardUnknown(raw);
}

/// Llamada JS que entrega un mensaje al tablero.
String jsCallFor(Map<String, dynamic> msg) =>
    'window.Board3D&&window.Board3D.receive(${jsonEncode(jsonEncode(msg))});';
