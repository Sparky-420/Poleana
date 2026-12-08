import 'package:flutter_test/flutter_test.dart';

import 'package:poleana/main.dart';

void main() {
  testWidgets('La pantalla de inicio muestra el menú',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PoleanaApp());

    expect(find.text('POLEANA'), findsOneWidget);
    expect(find.text('Iniciar partida'), findsOneWidget);
    expect(find.text('Opciones'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);
    expect(find.text('Jugar en línea'), findsOneWidget);
    expect(find.text('Cómo se juega'), findsOneWidget);
    expect(find.textContaining('Reglamento v3.3'), findsOneWidget);
  });

  testWidgets('Iniciar partida abre el setup con los modos de juego',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PoleanaApp());

    await tester.tap(find.text('Iniciar partida'));
    await tester.pump();

    expect(find.text('Elige tu equipo'), findsOneWidget);
    expect(find.text('Contra la CPU'), findsOneWidget);
    expect(find.text('Local entre amigos'), findsOneWidget);
    expect(find.text('Continuar'), findsOneWidget);
  });

  testWidgets('Se puede cambiar el número de jugadores',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PoleanaApp());

    await tester.tap(find.text('Iniciar partida'));
    await tester.pump();
    await tester.tap(find.text('4'));
    await tester.pump();

    // Con 4 jugadores, el selector de color muestra los 4 colores.
    expect(find.text('Tu color'), findsOneWidget);
    expect(find.text('Azul'), findsOneWidget);
    expect(find.text('Amarillo'), findsOneWidget);
    expect(find.text('Rojo'), findsOneWidget);
    expect(find.text('Verde'), findsOneWidget);
  });
}
