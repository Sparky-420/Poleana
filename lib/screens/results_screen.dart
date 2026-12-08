// Resultados de la partida (pág. 19 del sistema UI de Canva).
//
// Solo datos reales del motor: ganador y meta x/4 por jugador.
// NO hay sistema de puntos en el motor, así que NO se muestran
// puntuaciones (los 840 / 720 / 610 / 570 del PDF son el ejemplo
// de Canva, no datos reales). "Compartir" copia el texto del
// resultado al portapapeles.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/poleana_engine.dart';
import '../widgets/poleana_theme.dart';
import '../widgets/poleana_ui.dart';

/// Una fila de la tabla: nombre, color y fichas en meta.
class ResultEntry {
  const ResultEntry({
    required this.name,
    required this.color,
    required this.freeCount,
  });

  final String name;
  final PlayerColor color;
  final int freeCount;
}

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({
    super.key,
    required this.winnerName,
    required this.entries,
  });

  final String winnerName;
  final List<ResultEntry> entries;

  String get _shareText {
    final buffer = StringBuffer('Poleana — Resultados\n');
    buffer.writeln('Ganador: $winnerName');
    for (var i = 0; i < entries.length; i++) {
      final e = entries[i];
      buffer.writeln('${i + 1}. ${e.name} — meta ${e.freeCount}/4');
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final sorted = [...entries]
      ..sort((a, b) => b.freeCount.compareTo(a.freeCount));
    return Scaffold(
      appBar: AppBar(title: const Text('Resultados')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            const Text(
              '¡VICTORIA!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: PoleanaColors.cream,
                fontSize: 36,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$winnerName ganó la partida',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: PoleanaColors.creamAlt,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 24),
            PoleanaPanel(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  for (var i = 0; i < sorted.length; i++) ...[
                    if (i > 0)
                      const Divider(color: PoleanaColors.border),
                    Padding(
                      padding:
                          const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          Text(
                            '${i + 1}',
                            style: const TextStyle(
                              color: PoleanaColors.muted,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 12),
                          PlayerDot(color: sorted[i].color, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              sorted[i].name,
                              style: const TextStyle(
                                color: PoleanaColors.cream,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Text(
                            'meta ${sorted[i].freeCount}/4',
                            style: const TextStyle(
                              color: PoleanaColors.creamAlt,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            PoleanaButton(
              label: 'Jugar de nuevo',
              variant: PoleanaButtonVariant.success,
              onPressed: () => Navigator.pop(context, true),
            ),
            const SizedBox(height: 12),
            PoleanaButton(
              label: 'Volver al menú',
              variant: PoleanaButtonVariant.primary,
              onPressed: () => Navigator.pop(context, false),
            ),
            const SizedBox(height: 12),
            PoleanaButton(
              label: 'Compartir',
              variant: PoleanaButtonVariant.ghost,
              icon: Icons.share,
              height: 60,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: _shareText));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Resultado copiado al portapapeles')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
