import 'dart:math';

import '../core/game_engine.dart';
import '../core/game_state.dart';
import '../core/move.dart';
import '../core/path_finder.dart';
import '../core/wall_grid.dart';
import 'ai_level.dart';

/// Pure-Dart Quoridor AI (docs/lld-engine.md §4.2). Every returned move is
/// legal in [s]; deterministic for a fixed [seed].
class AiEngine {
  static Move chooseMove(
    GameState s,
    AiLevel level, {
    int seed = 0,
    int timeBudgetMs = 1000,
  }) {
    switch (level) {
      case AiLevel.easy:
        return _easy(s, Random(seed));
      case AiLevel.medium:
      case AiLevel.hard:
        // Filled in Tasks 3-4; Easy is a safe legal fallback until then.
        return _easy(s, Random(seed));
    }
  }

  /// Easy: usually step toward goal, occasionally a random legal move.
  static Move _easy(GameState s, Random rng) {
    final moves = GameEngine.allLegalMoves(s);
    if (rng.nextDouble() < 0.75) {
      final best = _bestGreedyPawnMove(s, moves);
      if (best != null) return best;
    }
    return moves[rng.nextInt(moves.length)];
  }

  /// The pawn move that most reduces the mover's shortest distance to goal,
  /// or null if no pawn move helps.
  static PawnMove? _bestGreedyPawnMove(GameState s, List<Move> moves) {
    final grid = WallGrid.fromWalls(s.walls);
    final goal = GameState.goalOf(s.toMove);
    final current = PathFinder.shortestDistance(
      grid,
      s.playerById(s.toMove).pawn,
      goal,
    );
    PawnMove? best;
    var bestDist = current;
    for (final m in moves.whereType<PawnMove>()) {
      final d = PathFinder.shortestDistance(grid, m.to, goal);
      if (d >= 0 && d < bestDist) {
        bestDist = d;
        best = m;
      }
    }
    return best;
  }
}
