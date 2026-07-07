import 'apply_result.dart';
import 'game_config.dart';
import 'game_engine.dart';
import 'game_state.dart';
import 'notation.dart';
import 'player.dart';

/// GameState ⇄ JSON (docs/lld-engine.md save schema v1). Saves store only the
/// config and move history; loading replays every move through the engine, so
/// a save can never smuggle in an illegal state (R-17, E-23).
class GameCodec {
  static const int schemaVersion = 1;

  static Map<String, Object?> toJson(GameState s) => {
    'schemaVersion': schemaVersion,
    'config': {
      'playerCount': s.config.playerCount,
      'startingPlayer': s.config.startingPlayer.name,
    },
    'history': [for (final am in s.history) Notation.moveToString(am.move)],
  };

  static GameState fromJson(Map<String, Object?> json) {
    if (json['schemaVersion'] != schemaVersion) {
      throw FormatException(
        'Unsupported schemaVersion: ${json['schemaVersion']}',
      );
    }
    final configJson = json['config'];
    if (configJson is! Map) throw const FormatException('Missing config');
    final playerCount = configJson['playerCount'];
    if (playerCount != 2 && playerCount != 4) {
      throw FormatException('Bad playerCount: $playerCount');
    }
    final spName = configJson['startingPlayer'];
    PlayerId? startingPlayer;
    for (final p in PlayerId.values) {
      if (p.name == spName) startingPlayer = p;
    }
    if (startingPlayer == null) {
      throw FormatException('Bad startingPlayer: $spName');
    }
    final config = GameConfig(
      playerCount: playerCount as int,
      startingPlayer: startingPlayer,
    );
    if (!config.seatOrder.contains(startingPlayer)) {
      throw FormatException('startingPlayer $spName not seated');
    }
    final historyJson = json['history'];
    if (historyJson is! List) throw const FormatException('Missing history');
    var state = GameEngine.newGame(config);
    for (final token in historyJson) {
      if (token is! String) throw FormatException('Bad move token: $token');
      final result = GameEngine.tryApply(state, Notation.parseMove(token));
      if (result is! Applied) {
        throw FormatException('Illegal move in history: $token');
      }
      state = result.state;
    }
    return state;
  }
}
