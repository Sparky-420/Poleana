import 'package:flutter_test/flutter_test.dart';

import 'package:poleana/main.dart';

void main() {
  testWidgets('La pantalla de inicio muestra los modos de juego',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PoleanaApp());

    expect(find.text('Poleana'), findsWidgets);
    expect(find.text('JUGAR'), findsOneWidget);
    expect(find.text('Jugar en línea'), findsOneWidget);
    expect(find.text('Cómo se juega'), findsOneWidget);
    expect(find.text('Contra la CPU'), findsOneWidget);
    expect(find.text('Local entre amigos'), findsOneWidget);
  });

  testWidgets('Se puede cambiar el número de jugadores',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PoleanaApp());

    await tester.tap(find.text('4'));
    await tester.pump();

    // Con 4 jugadores, el selector de pieza muestra las 4 piezas.
    expect(find.text('Tu pieza'), findsOneWidget);
    expect(find.textContaining('Caballos'), findsWidgets);
  });
}
