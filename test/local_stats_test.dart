import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poleana/game/local_stats.dart';
import 'package:poleana/game/poleana_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('guarda partidas y victorias solo para jugadores humanos', () async {
    final game = PoleanaGame(configs: const [
      PlayerConfig(name: 'Lucía', color: PlayerColor.blue),
      PlayerConfig(name: 'CPU Roja', color: PlayerColor.red, isCpu: true),
    ]);

    await LocalStats.recordGame(game.players, 0);

    final lucia = await LocalStats.forPlayer('Lucía');
    expect(lucia.games, 1);
    expect(lucia.wins, 1);
    expect((await LocalStats.leaderboard()).map((p) => p.name), ['Lucía']);
  });

  test('renombrar perfil conserva su historial', () async {
    final game = PoleanaGame(configs: const [
      PlayerConfig(name: 'Lucía', color: PlayerColor.blue),
      PlayerConfig(name: 'Mateo', color: PlayerColor.red),
    ]);
    await LocalStats.recordGame(game.players, 1);
    await LocalStats.renamePlayer('Lucía', 'Luz');

    final renamed = await LocalStats.forPlayer('Luz');
    expect(renamed.games, 1);
    expect(renamed.wins, 0);
    expect((await LocalStats.load()).containsKey('lucía'), isFalse);
  });
}
