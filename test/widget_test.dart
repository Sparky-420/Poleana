import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:poleana/screens/home_screen.dart';
import 'package:poleana/theme/wood_theme.dart';

void main() {
  testWidgets('inicio -> partida local 2D -> tirar los dados', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    await tester.pumpWidget(MaterialApp(
      theme: Wood.theme(),
      home: const HomeScreen(allow3d: false),
    ));

    expect(find.text('Poleana'), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('mode-local-button')), 260);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mode-local-button')));
    await tester.pump();
    await tester.drag(find.byType(ListView).first, const Offset(0, 1100));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('start-game-button')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Turno · Jugador 1'), findsOneWidget);
    expect(find.text('Sin tirar'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('roll-dice-button')));
    // Animación 2D de los dados + posible paso de turno.
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.byKey(const ValueKey('history-button')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Jugador 1 tiró'), findsWidgets,
        reason: 'la tirada queda en el historial');
    await tester.pump(const Duration(seconds: 2));
  });
}
