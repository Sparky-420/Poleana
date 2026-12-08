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

// Conversión explícita entre el progreso v3.3 y la geometría histórica 3D.
// El color de ruta puede ser distinto al color de la ficha durante el desvío.
class BoardPosition {
  const BoardPosition(this.progress, this.routeColor);
  final int progress;
  final String routeColor;
}

String _geometryCircuitColor(PlayerColor color) {
  // Correspondencia entre los colores del motor y los lados físicos
  // del tablero 16x16: Azul arriba, Rojo a la derecha,
  // Amarillo abajo y Verde a la izquierda.
  switch (color) {
    case PlayerColor.blue: return 'green';
    case PlayerColor.yellow: return 'red';
    case PlayerColor.red: return 'yellow';
    case PlayerColor.green: return 'blue';
  }
}

String _geometryHomeColor(PlayerColor color) {
  // Cada reo conserva su propia recta, escalera y meta:
  // Azul arriba-izquierda, Rojo arriba-derecha,
  // Amarillo abajo-derecha y Verde abajo-izquierda.
  switch (color) {
    case PlayerColor.blue: return 'blue';
    case PlayerColor.yellow: return 'yellow';
    case PlayerColor.red: return 'green';
    case PlayerColor.green: return 'red';
  }
}

BoardPosition boardPositionFor(Player player, int progress) {
  final circuitRoute = _geometryCircuitColor(player.color);
  if (progress < 0) return BoardPosition(-1, _geometryHomeColor(player.color));
  if (progress < 55) {
    final displayProgress = (3 - progress + 60) % 60;
    return BoardPosition(displayProgress, circuitRoute);
  }
  if (progress < finishProgress) {
    return BoardPosition(55 + progress - 55, _geometryHomeColor(player.color));
  }
  if (progress == finishProgress) {
    return BoardPosition(69, _geometryHomeColor(player.color));
  }
  final baseColor = gameDetourBaseColor(player, progress);
  final step = (progress - 100) % 10;
  return BoardPosition(61 + step, _geometryHomeColor(baseColor));
}

// La misma regla de base que el motor v3.3: cada bloque del desvío
// corresponde a la siguiente base, en el orden Azul-Amarillo-Rojo-Verde.
PlayerColor gameDetourBaseColor(Player player, int progress) {
  final block = (progress - 100) ~/ 10;
  final baseIndex = (player.color.index + 1 + block) %
      PlayerColor.values.length;
  return PlayerColor.values[baseIndex];
}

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
        'color': boardPositionFor(
          game.currentPlayer, m.targetProgress).routeColor,
        'progress': boardPositionFor(
          game.currentPlayer, m.targetProgress).progress,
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
          {
            'p': p.playerIndex,
            'id': piece.id,
            'progress': boardPositionFor(p, piece.progress).progress,
            'routeColor': boardPositionFor(p, piece.progress).routeColor,
          },
    ],
    'legalPieces': legal.toList(),
    'selected': interactive ? selectedKey : null,
    'targets': targets,
    'dice': game.lastDie1 != null && game.lastDie2 != null
        ? [game.lastDie1, game.lastDie2]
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
  if (move.kind == MoveKind.police) {
    final rival = game.players[move.capturedPlayerIndex!];
    final victim = rival.pieces[move.capturedPieceId!];
    final victimJail = boardPositionFor(rival, -1);
    return {
      'type': 'move',
      'kind': 'police',
      'id': id,
      'player': player.playerIndex,
      'color': player.color.name,
      'pieceIds': <int>[],
      'from': -1,
      'to': -1,
      'path': <Map<String, dynamic>>[],
      'reachesGoal': false,
      'captured': {
        'p': rival.playerIndex,
        'id': victim.id,
        'color': rival.color.name,
        'routeColor': victimJail.routeColor,
      },
    };
  }
  if (move.pieceIds.isEmpty) {
    return {
      'type': 'move',
      'id': id,
      'player': player.playerIndex,
      'color': player.color.name,
      'pieceIds': move.pieceIds,
      'from': -1,
      'to': -1,
      'path': <Map<String, dynamic>>[],
      'reachesGoal': false,
      'captured': null,
    };
  }
  final from = player.pieces[move.pieceIds.first].progress;
  // El motor conserva la rama exacta elegida (directa o desvío).
  // No reconstruirla por orden: dos rutas pueden llegar a estados distintos.
  final route = move.routePath ??
      (from < 0 ? <int>[move.targetProgress] : <int>[move.targetProgress]);
  final path = route.map((progress) {
    final pos = boardPositionFor(player, progress);
    return {'progress': pos.progress, 'color': pos.routeColor};
  }).toList();
  final start = boardPositionFor(player, from);
  final end = boardPositionFor(player, move.targetProgress);
  Map<String, dynamic>? captured;
  if (move.isCapture) {
    final rival = game.players[move.capturedPlayerIndex!];
    captured = {
      'p': rival.playerIndex,
      'id': move.capturedPieceId,
      'color': rival.color.name,
      'routeColor': boardPositionFor(rival, -1).routeColor,
    };
  }
  return {
    'type': 'move',
    'kind': move.kind.name,
    'captureBySum': move.isCapture &&
        move.kind == MoveKind.move &&
        game.remainingDice.length == 2 &&
        move.steps == game.remainingDice[0] + game.remainingDice[1],
    'id': id,
    'player': player.playerIndex,
    'color': player.color.name,
    'pieceIds': move.pieceIds,
    'from': start.progress,
    'fromColor': start.routeColor,
    'to': end.progress,
    'toColor': end.routeColor,
    'path': path,
    'reachesGoal': move.targetProgress == finishProgress,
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
    case MoveKind.bonus:
      label = 'Bonus +10';
    case MoveKind.police:
      label = 'Policía · dado ${m.steps} · tumbar';
    case MoveKind.move:
      final dice = game.remainingDice;
      final isSum = dice.length == 2 &&
          m.steps == dice[0] + dice[1] &&
          !dice.contains(m.steps);
      label = isSum ? 'Suma ${m.steps}' : 'Mover ${m.steps} · dado';
  }
  if (m.pieceIds.length == 2) {
    label += ' · torre';
  }
  if (m.isCapture && m.kind != MoveKind.police) label += ' · come';
  if (m.kind == MoveKind.move || m.kind == MoveKind.bonus) {
    final path = m.routePath ?? const <int>[];
    final takesSafeDetour = path.any((p) => p >= 100);
    final startsAtGate = m.pieceIds.isNotEmpty &&
        const [14, 29, 44].contains(
          game.currentPlayer.pieces[m.pieceIds.first].progress,
        );
    final gateIndex = path.indexWhere(
      (p) => p == 14 || p == 29 || p == 44,
    );
    final hasDirectRiskChoice = startsAtGate ||
        (gateIndex >= 0 && gateIndex < path.length - 1);
    if (takesSafeDetour) {
      label += ' · por arriba, seguro';
    } else if (hasDirectRiskChoice) {
      label += ' · por abajo, con riesgo';
    }
  }
  if (m.targetProgress == finishProgress) label += ' · ¡libre!';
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
