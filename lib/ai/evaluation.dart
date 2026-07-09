import '../core/board.dart';
import '../core/game_state.dart';
import '../core/path_finder.dart';
import '../core/player.dart';
import '../core/wall_grid.dart';

/// Static position evaluation for the 2-player game (docs/lld-engine.md §4.2):
/// score is from [forPlayer]'s perspective, higher is better.
class Evaluator {
  static const int win = 1 << 30;
  static const int _unreachable = kBoardSize * kBoardSize; // sealed guard

  /// (oppDist - myDist) * 10 + (myWalls - oppWalls) * 2, with win/loss sentinels.
  static int score(GameState s, PlayerId forPlayer) {
    final opp = _opponentOf(s, forPlayer);
    if (s.winner == forPlayer) return win;
    if (s.winner == opp) return -win;

    final grid = WallGrid.fromWalls(s.walls);
    final me = s.playerById(forPlayer);
    final other = s.playerById(opp);
    final myDist = _dist(grid, s, forPlayer);
    final oppDist = _dist(grid, s, opp);

    return (oppDist - myDist) * 10 + (me.wallsLeft - other.wallsLeft) * 2;
  }

  static int _dist(WallGrid grid, GameState s, PlayerId id) {
    final d = PathFinder.shortestDistance(
      grid,
      s.playerById(id).pawn,
      GameState.goalOf(id),
    );
    return d < 0 ? _unreachable : d;
  }

  static PlayerId _opponentOf(GameState s, PlayerId p) =>
      s.config.seatOrder.firstWhere((id) => id != p);
}
