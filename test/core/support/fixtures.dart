import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/cell.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_state.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/core/player_state.dart';
import 'package:wall_chess/core/wall.dart';

/// Builds an arbitrary mid-game GameState for rule tests.
/// Pawns default to their start cells; wallsLeft defaults to the config value.
GameState stateWith({
  int playerCount = 2,
  Map<PlayerId, String> pawns = const {},
  List<String> walls = const [],
  PlayerId toMove = PlayerId.p1,
  Map<PlayerId, int> wallsLeft = const {},
}) {
  final config = GameConfig(playerCount: playerCount);
  return GameState(
    config: config,
    players: [
      for (final id in config.seatOrder)
        PlayerState(
          id: id,
          pawn: pawns.containsKey(id)
              ? Cell.parse(pawns[id]!)
              : GameState.startOf(id),
          wallsLeft: wallsLeft[id] ?? config.wallsPerPlayer,
        ),
    ],
    walls: walls.map(Wall.parse).toSet(),
    toMove: toMove,
    winner: null,
    history: const [],
  );
}

/// Sorted algebraic form for order-independent destination comparison.
List<String> sortedCells(Iterable<Cell> cells) =>
    cells.map((c) => c.toString()).toList()..sort();

/// Field-by-field deep equality between two GameStates (lld-engine invariant 6).
void expectSameState(GameState actual, GameState expected) {
  expect(actual.config, expected.config);
  expect(actual.players, expected.players);
  expect(actual.walls, expected.walls);
  expect(actual.toMove, expected.toMove);
  expect(actual.winner, expected.winner);
  expect(actual.history, expected.history);
}
