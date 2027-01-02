// Geometría del tablero real de Poleana (cuadrícula 16x16), compartida
// con el módulo 3D (board3d/src/geometry.js).
// Coordenadas de borde 0..16: una celda (c, r) ocupa [c, c+1] x [r, r+1].
import 'poleana_engine.dart';

int sideOf(PlayerColor c) {
  switch (c) {
    case PlayerColor.red: return 0;
    case PlayerColor.blue: return 1;
    case PlayerColor.green: return 2;
    case PlayerColor.yellow: return 3;
  }
}

const sideLabels = <String?>[
  '9', '10', '11', '12', '13', '14', null, '1', '2', '3', '4', '5', '6', '7', '8',
];

({double c, double r}) _trackXY(int t) {
  if (t < 15) return (c: t.toDouble(), r: 15);
  if (t < 30) return (c: 15, r: (30 - t).toDouble());
  if (t < 45) return (c: (45 - t).toDouble(), r: 0);
  return (c: 0, r: (t - 45).toDouble());
}

/// Celda de la posición t (0..59) del circuito, con el escalón de 1-2-3.
({double c, double r}) trackCell(int t) {
  final p = _trackXY(t);
  final pos = t % 15;
  final side = t ~/ 15;
  const jog = 0.35;
  if (pos >= 7 && pos <= 9) {
    switch (side) {
      case 0:
        return (c: p.c, r: p.r - jog);
      case 1:
        return (c: p.c - jog, r: p.r);
      case 2:
        return (c: p.c, r: p.r + jog);
      default:
        return (c: p.c + jog, r: p.r);
    }
  }
  return p;
}

int circuitToT(int circuitIndex) => (circuitIndex + 6) % 60;

const stairs = [
  [[1, 14], [1, 13], [2, 14], [2, 13], [2, 12], [3, 13], [3, 12]],
  [[14, 14], [13, 14], [14, 13], [13, 13], [12, 13], [13, 12], [12, 12]],
  [[14, 1], [14, 2], [13, 1], [13, 2], [13, 3], [12, 2], [12, 3]],
  [[1, 1], [2, 1], [1, 2], [2, 2], [3, 2], [2, 3], [3, 3]],
];

const safeRows = [
  [[5, 14], [5.1, 13], [6.3, 13], [7.5, 13], [8.7, 13], [9.9, 13], [10, 14]],
  [[14, 10], [13, 9.9], [13, 8.7], [13, 7.5], [13, 6.3], [13, 5.1], [14, 5]],
  [[10, 1], [9.9, 2], [8.7, 2], [7.5, 2], [6.3, 2], [5.1, 2], [5, 1]],
  [[1, 5], [2, 5.1], [2, 6.3], [2, 7.5], [2, 8.7], [2, 9.9], [1, 10]],
];

const yards = [
  [[4, 10], [5, 10], [4, 11], [5, 11]],
  [[11, 10], [10, 10], [11, 11], [10, 11]],
  [[11, 5], [10, 5], [11, 4], [10, 4]],
  [[4, 5], [5, 5], [4, 4], [5, 4]],
];

const jailBlocks = [
  [[2.55, 9.2], [6, 9.2], [6, 15], [1, 15], [1, 10.55], [2.55, 10.55]],
  [[13.45, 9.2], [10, 9.2], [10, 15], [15, 15], [15, 10.55], [13.45, 10.55]],
  [[13.45, 6.8], [10, 6.8], [10, 1], [15, 1], [15, 5.45], [13.45, 5.45]],
  [[2.55, 6.8], [6, 6.8], [6, 1], [1, 1], [1, 5.45], [2.55, 5.45]],
];

const sideBars = [
  [5.55, 14, 4.9, 1],
  [14, 5.55, 1, 4.9],
  [5.55, 1, 4.9, 1],
  [1, 5.55, 1, 4.9],
];

const goalOuter = (5.9, 10.1);
const goalInner = (6.73, 9.27);
const _goalQ = [(-0.72, 0.72), (0.72, 0.72), (0.72, -0.72), (-0.72, -0.72)];

/// Centro (en coordenadas de borde) de la ficha según su progreso.
({double x, double y}) progressCenter(
    PlayerColor color, int progress, int pieceId, int freeIndex) {
  final side = sideOf(color);
  ({double x, double y}) cell(List<num> c) =>
      (x: c[0] + 0.5, y: c[1] + 0.5);
  if (progress < 0) return cell(yards[side][pieceId % 4]);
  if (progress >= finishProgress) {
    final q = _goalQ[side];
    return (
      x: 8 + q.$1 + (freeIndex.isEven ? -0.2 : 0.2),
      y: 8 + q.$2 + (freeIndex < 2 ? -0.2 : 0.2),
    );
  }
  if (progress <= 54) {
    final ci = (color.startCell + progress) % circuitSize;
    final t = trackCell(circuitToT(ci));
    return (x: t.c + 0.5, y: t.r + 0.5);
  }
  final k = progress - 55;
  if (k < 7) return cell(stairs[side][k.toInt()]);
  return cell(safeRows[side][(k - 7).toInt()]);
}
