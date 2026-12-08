import 'package:flutter/material.dart';

/// Dado con puntos, sin imágenes externas.
class DiceWidget extends StatelessWidget {
  const DiceWidget({super.key, required this.value, this.size = 64});

  final int value;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF0F1B2D), width: 2),
        boxShadow: const [
          BoxShadow(
              color: Colors.black54, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: _pips(value),
    );
  }

  Widget _pips(int v) {
    // Posiciones en una cuadrícula 3x3.
    const positions = {
      1: [(1, 1)],
      2: [(0, 0), (2, 2)],
      3: [(0, 0), (1, 1), (2, 2)],
      4: [(0, 0), (0, 2), (2, 0), (2, 2)],
      5: [(0, 0), (0, 2), (1, 1), (2, 0), (2, 2)],
      6: [(0, 0), (0, 2), (1, 0), (1, 2), (2, 0), (2, 2)],
    };
    final dots = positions[v.clamp(1, 6)] ?? positions[1]!;
    return Stack(
      children: dots.map((pos) {
        return Align(
          alignment: Alignment(-0.6 + pos.$1 * 0.6, -0.6 + pos.$2 * 0.6),
          child: Container(
            width: size * 0.18,
            height: size * 0.18,
            decoration: const BoxDecoration(
              color: Colors.black87,
              shape: BoxShape.circle,
            ),
          ),
        );
      }).toList(),
    );
  }
}
