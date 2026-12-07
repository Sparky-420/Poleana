// Tests de la geometría del tablero v3.3 (16x16).
//
// El perímetro (60 casillas) es el anillo exterior, las rectas son
// diagonales hacia el centro, los desvíos van junto a cada lado y
// las cárceles son cajas 2x2. Ninguna casilla se puede repetir entre
// perímetro, rectas, desvíos, metas y cárceles.
import 'package:flutter_test/flutter_test.dart';
import 'package:poleana/game/poleana_engine.dart';
import 'package:poleana/widgets/board_widget.dart';

void main() {
  test('el perímetro tiene 60 casillas distintas en el anillo', () {
    final cells = <String>{};
    for (var i = 0; i < circuitSize; i++) {
      final pos = circuitCell(i);
      expect(pos.col, inInclusiveRange(0, 15));
      expect(pos.row, inInclusiveRange(0, 15));
      expect(pos.col == 0 || pos.col == 15 || pos.row == 0 || pos.row == 15,
          isTrue,
          reason: 'la casilla $i debe estar en el borde');
      expect(cells.add('${pos.col},${pos.row}'), isTrue);
    }
    expect(cells.length, circuitSize);
  });

  test('el perímetro es continuo (celdas vecinas ortogonales)', () {
    for (var i = 0; i < circuitSize; i++) {
      final a = circuitCell(i);
      final b = circuitCell((i + 1) % circuitSize);
      final dist = (a.col - b.col).abs() + (a.row - b.row).abs();
      expect(dist, 1, reason: 'casillas $i y ${(i + 1) % circuitSize}');
    }
  });

  test('las casillas 9 son las esquinas y los 0 van 6 después', () {
    for (final color in PlayerColor.values) {
      final nine = circuitCell((color.startCell + 54) % circuitSize);
      expect(
        (nine.col == 0 || nine.col == 15) &&
            (nine.row == 0 || nine.row == 15),
        isTrue,
        reason: '${color.label}: su 9 debe ser una esquina',
      );
      expect(sideNumberFor(color.startCell), 0);
      expect(sideNumberFor(color.policeCell), 3);
      expect(sideNumberFor((color.startCell + 54) % circuitSize), 9);
    }
  });

  test('rectas, desvíos, metas y cárceles no se pisan entre sí', () {
    final used = <String, String>{};
    void claim(String what, int col, int row) {
      expect(col, inInclusiveRange(0, 15));
      expect(row, inInclusiveRange(0, 15));
      final key = '$col,$row';
      expect(used.containsKey(key), isFalse,
          reason: '$what pisa ${used[key]} en ($col,$row)');
      used[key] = what;
    }

    for (var i = 0; i < circuitSize; i++) {
      final pos = circuitCell(i);
      claim('perímetro $i', pos.col, pos.row);
    }
    for (final color in PlayerColor.values) {
      for (var progress = 55; progress <= 60; progress++) {
        final pos = straightCell(color, progress);
        claim('recta ${color.label} $progress', pos.col, pos.row);
      }
      final goal = goalCell(color);
      claim('meta ${color.label}', goal.col, goal.row);
      for (var step = 1; step <= 7; step++) {
        final pos = immunityCell(color, step);
        claim('inmunidad ${color.label} $step', pos.col, pos.row);
      }
      final box = jailBox(color);
      for (var dx = 0; dx < 2; dx++) {
        for (var dy = 0; dy < 2; dy++) {
          claim('cárcel ${color.label}', box.col + dx, box.row + dy);
        }
      }
    }
  });

  test('la meta de cada color está junto al final de su recta', () {
    for (final color in PlayerColor.values) {
      final last = straightCell(color, 60);
      final goal = goalCell(color);
      // Las rectas son diagonales: la meta es vecina en diagonal.
      final dist = [
        (last.col - goal.col).abs(),
        (last.row - goal.row).abs(),
      ].reduce((a, b) => a > b ? a : b);
      expect(dist, 1, reason: color.label);
    }
  });
}
