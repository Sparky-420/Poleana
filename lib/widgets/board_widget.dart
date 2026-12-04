import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../game/board_geometry.dart';
import '../game/poleana_engine.dart';

Color colorFor(PlayerColor c) {
  switch (c) {
    case PlayerColor.red:
      return const Color(0xFFC62828);
    case PlayerColor.blue:
      return const Color(0xFF1565C0);
    case PlayerColor.green:
      return const Color(0xFF2E7D32);
    case PlayerColor.yellow:
      return const Color(0xFFF2B705);
  }
}

const _ivory = Color(0xFFF8EFDB);
const _ink = Color(0xFF16130F);
const _wood = Color(0xFFECD9A8);
const _jailWood = Color(0xFFE2C98D);
const _markWood = Color(0xFFD9BD7F);

/// Tablero 2D de respaldo con la misma distribución que el tablero real
/// (y que el tablero 3D): circuito de 60, escaleras en zigzag, zona
/// segura blanca, cárceles de color y hueco central.
class BoardWidget extends StatelessWidget {
  const BoardWidget({
    super.key,
    required this.game,
    required this.legalPieceKeys,
    required this.selectedKey,
    required this.onPieceTap,
  });

  final PoleanaGame game;
  final Set<String> legalPieceKeys;
  final String? selectedKey;
  final void Function(int playerIndex, int pieceId) onPieceTap;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(builder: (context, constraints) {
        final size = constraints.maxWidth;
        final u = size / 17; // 16 casillas + marco de media casilla por lado
        return Container(
          decoration: BoxDecoration(
            color: _wood,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF6B3F1D), width: 4),
          ),
          child: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _BoardPainter(u))),
              ..._pieces(u),
            ],
          ),
        );
      }),
    );
  }

  List<Widget> _pieces(double u) {
    final groups = <String, List<Piece>>{};
    final freeIdx = <String, int>{};
    for (final p in game.players) {
      var f = 0;
      for (final piece in p.pieces) {
        String key;
        if (piece.inJail) {
          key = 'j${p.playerIndex}-${piece.id}';
        } else if (piece.isFree) {
          freeIdx['${p.playerIndex}-${piece.id}'] = f;
          key = 'f${p.playerIndex}-${f++}';
        } else if (piece.onCircuit) {
          key = 'c${game.circuitIndexFor(p, piece.progress)}';
        } else {
          key = 'l${p.playerIndex}_${piece.progress}';
        }
        groups.putIfAbsent(key, () => []).add(piece);
      }
    }
    final widgets = <Widget>[];
    for (final list in groups.values) {
      for (var sub = 0; sub < list.length; sub++) {
        final piece = list[sub];
        final player = game.players[piece.playerIndex];
        final key = '${piece.playerIndex}-${piece.id}';
        final c = progressCenter(
            player.color, piece.progress, piece.id, freeIdx[key] ?? 0);
        final many = list.length > 1;
        final d = u * (piece.isFree ? 0.42 : many ? 0.55 : 0.8);
        var dx = 0.0, dy = 0.0;
        if (many) {
          dx = (sub.isEven ? -0.22 : 0.22) * u;
          dy = (sub < 2 ? -0.22 : 0.22) * u;
        }
        final isLegal = legalPieceKeys.contains(key);
        final isSelected = selectedKey == key;
        widgets.add(Positioned(
          left: (c.x + 0.5) * u + dx - d / 2,
          top: (c.y + 0.5) * u + dy - d / 2,
          width: d,
          height: d,
          child: GestureDetector(
            key: ValueKey('piece-2d-$key'),
            onTap: () => onPieceTap(piece.playerIndex, piece.id),
            child: Container(
              decoration: BoxDecoration(
                color: colorFor(player.color),
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? Colors.black
                      : isLegal
                          ? const Color(0xFFE8A33D)
                          : Colors.white,
                  width: isSelected || isLegal ? 3 : 2,
                ),
                boxShadow: const [
                  BoxShadow(
                      color: Colors.black45,
                      blurRadius: 3,
                      offset: Offset(0, 1)),
                ],
              ),
              alignment: Alignment.center,
              child: Text('${piece.id + 1}',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: d * 0.42)),
            ),
          ),
        ));
      }
    }
    return widgets;
  }
}

class _BoardPainter extends CustomPainter {
  _BoardPainter(this.u);

  final double u;

  double e(num v) => (v + 0.5) * u;

  static const _rot = [0.0, -math.pi / 2, math.pi, math.pi / 2];

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * 0.04
      ..color = _ink.withValues(alpha: 0.85);

    void tile(double cx, double cy, double w, double h, Color fill,
        String? label, int side, Color labelColor) {
      const m = 0.045;
      final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(e(cx + m), e(cy + m), (w - 2 * m) * u, (h - 2 * m) * u),
          Radius.circular(u * 0.07));
      canvas.drawRRect(r, Paint()..color = fill);
      canvas.drawRRect(r, stroke);
      if (label == null) return;
      final tp = TextPainter(
        text: TextSpan(
            text: label,
            style: TextStyle(
                color: labelColor,
                fontWeight: FontWeight.w800,
                fontSize: u * (label.length > 1 ? 0.42 : 0.5))),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(e(cx + w / 2), e(cy + h / 2));
      canvas.rotate(_rot[side]);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    for (var side = 0; side < 4; side++) {
      final color = colorFor(PlayerColor.values[side]);
      final path = Path();
      final pts = jailBlocks[side];
      path.moveTo(e(pts[0][0]), e(pts[0][1]));
      for (final p in pts.skip(1)) {
        path.lineTo(e(p[0]), e(p[1]));
      }
      path.close();
      canvas.drawPath(path, Paint()..color = _jailWood);
      canvas.drawPath(path, stroke);
      for (final y in yards[side]) {
        final o = Offset(e(y[0] + 0.5), e(y[1] + 0.5));
        canvas.drawCircle(o, u * 0.36, Paint()..color = const Color(0x473C240C));
        canvas.drawCircle(
            o,
            u * 0.36,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = u * 0.05
              ..color = color);
      }
      final b = sideBars[side];
      final rect = Rect.fromLTWH(e(b[0]), e(b[1]), b[2] * u, b[3] * u);
      canvas.drawRect(rect, Paint()..color = _markWood);
      canvas.drawRect(rect, stroke);
    }
    for (var side = 0; side < 4; side++) {
      for (var k = 0; k < 7; k++) {
        final s = stairs[side][k];
        tile(s[0].toDouble(), s[1].toDouble(), 1, 1, _ivory, '${k + 1}', side,
            _ink);
      }
      final horiz = side == 0 || side == 2;
      for (var k = 0; k < 7; k++) {
        final r = safeRows[side][k];
        final wide = k >= 1 && k <= 5;
        final w = wide && horiz ? 1.24 : 1.0;
        final h = wide && !horiz ? 1.24 : 1.0;
        tile(r[0] + 0.5 - w / 2, r[1] + 0.5 - h / 2, w, h, _ivory, '${k + 1}',
            side, _ink);
      }
    }
    for (var t = 0; t < 60; t++) {
      final c = trackCell(t);
      final pos = t % 15;
      final side = t ~/ 15;
      final label = sideLabels[pos];
      final colored = label == null || pos == 0 || pos == 9;
      tile(c.c, c.r, 1, 1, colored ? _markWood : _ivory, label, side, _ink);
    }
    final o = goalOuter, i = goalInner;
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTRB(e(o.$1), e(o.$1), e(o.$2), e(o.$2)),
            Radius.circular(u * 0.22)),
        Paint()..color = const Color(0xFFC9A86A));
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTRB(e(i.$1), e(i.$1), e(i.$2), e(i.$2)),
            Radius.circular(u * 0.12)),
        Paint()..color = const Color(0xFF241708));
  }

  @override
  bool shouldRepaint(_BoardPainter old) => old.u != u;
}
