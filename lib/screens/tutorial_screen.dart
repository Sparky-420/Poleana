// Aprende jugando (pág. 17 del sistema UI de Canva).
//
// Los 2 pasos del PDF, con navegación Anterior / Siguiente, y enlace
// al texto completo del Reglamento v3.3 existente.
import 'package:flutter/material.dart';

import '../game/rules_text.dart';
import '../widgets/poleana_theme.dart';
import '../widgets/poleana_ui.dart';

class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key});

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  int _step = 0;

  static const _steps = [
    (
      title: '1. Lanza los dados',
      body: 'Avanza por la ruta de tu color. Elige con claridad qué '
          'ficha mover: la salida y la captura son obligatorias, y '
          'si puedes jugar los dos dados, debes jugarlos.',
    ),
    (
      title: '2. Captura y escapa',
      body: 'Usa las reglas especiales para llegar antes a la '
          'libertad: comer una ficha te da +10 para una sola pieza, '
          'y la policía (casilla 3) tumba a una rival que esté sola.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final step = _steps[_step];
    return Scaffold(
      appBar: AppBar(title: const Text('Aprende jugando')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: PoleanaPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.title,
                      style: const TextStyle(
                        color: PoleanaColors.cream,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      step.body,
                      style: const TextStyle(
                        color: PoleanaColors.creamAlt,
                        fontSize: 17,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_steps.length, (i) {
                        return Container(
                          width: 10,
                          height: 10,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == _step
                                ? PoleanaColors.blue
                                : PoleanaColors.disabled,
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: PoleanaButton(
                    label: 'Anterior',
                    variant: PoleanaButtonVariant.ghost,
                    height: 60,
                    fontSize: 18,
                    onPressed: _step > 0
                        ? () => setState(() => _step--)
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PoleanaButton(
                    label: 'Siguiente',
                    variant: PoleanaButtonVariant.primary,
                    height: 60,
                    fontSize: 18,
                    onPressed: _step < _steps.length - 1
                        ? () => setState(() => _step++)
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            PoleanaButton(
              label: 'Ver reglas completas (v3.3)',
              variant: PoleanaButtonVariant.ghost,
              icon: Icons.menu_book,
              height: 60,
              fontSize: 18,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const _FullRulesScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FullRulesScreen extends StatelessWidget {
  const _FullRulesScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reglamento v3.3')),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Text(
          rulesText,
          style: TextStyle(
            color: PoleanaColors.creamAlt,
            fontSize: 16,
            height: 1.5,
          ),
        ),
      ),
    );
  }
}
