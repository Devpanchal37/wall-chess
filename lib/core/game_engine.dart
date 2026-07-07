import 'game_config.dart';
import 'game_state.dart';
import 'player_state.dart';

/// Rule enforcement and state transitions. All methods are pure/static.
class GameEngine {
  /// R-1..R-4: fresh game.
  static GameState newGame(GameConfig config) {
    assert(config.seatOrder.contains(config.startingPlayer));
    return GameState(
      config: config,
      players: [
        for (final id in config.seatOrder)
          PlayerState(
            id: id,
            pawn: GameState.startOf(id),
            wallsLeft: config.wallsPerPlayer,
          ),
      ],
      walls: const {},
      toMove: config.startingPlayer,
      winner: null,
      history: const [],
    );
  }
}
