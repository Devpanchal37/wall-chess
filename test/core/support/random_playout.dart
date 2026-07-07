import 'dart:math';

import 'package:wall_chess/core/apply_result.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/game_state.dart';
import 'package:wall_chess/core/move.dart';
import 'package:wall_chess/core/notation.dart';
import 'package:wall_chess/core/path_finder.dart';
import 'package:wall_chess/core/wall_grid.dart';

/// Plays random-but-plausible games until someone wins or [maxPlies] is hit.
///
/// Policy: with probability [greediness] take the legal pawn move that most
/// shortens the mover's path to goal; otherwise a uniformly random legal move
/// (including walls and jumps). Purely uniform play is NOT used because the
/// rules permit endless repetition (R-15), so uniform random walks legitimately
/// exceed any ply bound — observed with seed 1015. Greedy bias models real
/// play and guarantees fast termination while still covering every rule path.
GameState randomPlayout({
  required int seed,
  required int playerCount,
  int maxPlies = 2000,
  double greediness = 0.5,
  void Function(GameState prev, GameState next, int ply)? onPly,
}) {
  final rng = Random(seed);
  var s = GameEngine.newGame(GameConfig(playerCount: playerCount));
  for (var ply = 0; ply < maxPlies && s.winner == null; ply++) {
    final moves = GameEngine.allLegalMoves(s);
    Move m = moves[rng.nextInt(moves.length)];
    if (rng.nextDouble() < greediness) {
      final goal = GameState.goalOf(s.toMove);
      final grid = WallGrid.fromWalls(s.walls);
      PawnMove? best;
      var bestDist = 1 << 30;
      for (final mv in moves.whereType<PawnMove>()) {
        final d = PathFinder.shortestDistance(grid, mv.to, goal);
        if (d >= 0 && d < bestDist) {
          bestDist = d;
          best = mv;
        }
      }
      m = best ?? m;
    }
    final next = (GameEngine.tryApply(s, m) as Applied).state;
    onPly?.call(s, next, ply);
    s = next;
  }
  return s;
}

/// Replayable move record for failure messages.
String recordOf(GameState s) =>
    s.history.map((am) => Notation.moveToString(am.move)).join(' ');
