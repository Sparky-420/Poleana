import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'poleana_engine.dart';

class LocalPlayerStats {
  const LocalPlayerStats({
    required this.name,
    required this.games,
    required this.wins,
  });

  final String name;
  final int games;
  final int wins;

  double get winRate => games == 0 ? 0 : wins / games;

  Map<String, Object> toJson() => {'name': name, 'games': games, 'wins': wins};

  factory LocalPlayerStats.fromJson(Map<String, dynamic> json) => LocalPlayerStats(
    name: json['name'] as String? ?? 'Jugador',
    games: json['games'] as int? ?? 0,
    wins: json['wins'] as int? ?? 0,
  );
}

class LocalStats {
  static const _storageKey = 'poleana.local_stats.v1';
  static String _key(String name) => name.trim().toLowerCase();

  static Future<Map<String, LocalPlayerStats>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((key, value) => MapEntry(
        key,
        LocalPlayerStats.fromJson(Map<String, dynamic>.from(value as Map)),
      ));
    } catch (_) {
      return {};
    }
  }

  static Future<void> recordGame(List<Player> players, int winnerIndex) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await load();
    for (final player in players) {
      if (player.isCpu) continue;
      final key = _key(player.name);
      final old = current[key] ?? LocalPlayerStats(name: player.name, games: 0, wins: 0);
      current[key] = LocalPlayerStats(
        name: player.name,
        games: old.games + 1,
        wins: old.wins + (player.playerIndex == winnerIndex ? 1 : 0),
      );
    }
    await prefs.setString(
      _storageKey,
      jsonEncode(current.map((key, value) => MapEntry(key, value.toJson()))),
    );
  }

  static Future<void> renamePlayer(String oldName, String newName) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await load();
    final oldKey = _key(oldName);
    final newKey = _key(newName);
    if (oldKey == newKey || !current.containsKey(oldKey)) return;
    final old = current.remove(oldKey)!;
    final existing = current[newKey];
    current[newKey] = LocalPlayerStats(
      name: newName,
      games: old.games + (existing?.games ?? 0),
      wins: old.wins + (existing?.wins ?? 0),
    );
    await prefs.setString(
      _storageKey,
      jsonEncode(current.map((key, value) => MapEntry(key, value.toJson()))),
    );
  }

  static Future<List<LocalPlayerStats>> leaderboard() async {
    final stats = (await load()).values.toList();
    stats.sort((a, b) {
      final wins = b.wins.compareTo(a.wins);
      return wins != 0 ? wins : b.games.compareTo(a.games);
    });
    return stats;
  }

  static Future<LocalPlayerStats> forPlayer(String name) async {
    final stats = await load();
    return stats[_key(name)] ?? LocalPlayerStats(name: name, games: 0, wins: 0);
  }
}
