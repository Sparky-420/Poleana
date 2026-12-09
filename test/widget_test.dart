import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:poleana/screens/home_screen.dart';
import 'package:poleana/theme/wood_theme.dart';

void main() {
  testWidgets('menú -> selección de equipo -> partida 2D -> tirar los dados', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    await tester.pumpWidget(MaterialApp(
      theme: Wood.theme(),
      home: const HomeScreen(allow3d: false),
    ));

    expect(find.text('POLEANA'), findsNWidgets(2));
    await tester.tap(find.byKey(const ValueKey('start-game-button')));
    await tester.pumpAndSettle();

    expect(find.text('Elige tu equipo'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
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

  testWidgets('permite configurar una partida local de cuatro jugadores', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    await tester.pumpWidget(MaterialApp(
      theme: Wood.theme(),
      home: const HomeScreen(allow3d: false),
    ));

    await tester.tap(find.byKey(const ValueKey('start-game-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('4'));
    await tester.tap(find.text('Local'));
    await tester.pumpAndSettle();
    expect(find.text('4 jugadores · Partida local'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('score-red')), findsOneWidget);
    expect(find.byKey(const ValueKey('score-blue')), findsOneWidget);
    for (final color in ['green', 'yellow']) {
      final score = find.byKey(ValueKey('score-$color'));
      await tester.ensureVisible(score);
      await tester.pumpAndSettle();
      expect(score, findsOneWidget);
    }
  });
}
