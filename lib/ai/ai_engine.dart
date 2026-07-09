import 'dart:math';

import '../core/apply_result.dart';
import '../core/board.dart';
import '../core/game_engine.dart';
import '../core/game_state.dart';
import '../core/move.dart';
import '../core/move_validator.dart';
import '../core/path_finder.dart';
import '../core/player.dart';
import '../core/wall.dart';
import '../core/wall_grid.dart';
import 'ai_level.dart';
import 'evaluation.dart';

/// One search result: the chosen move plus why (for eval logging / service).
class ScoredMove {
  final Move move;
  final int score;
  final int depth;

  const ScoredMove(this.move, this.score, this.depth);
}

/// Pure-Dart Quoridor AI (docs/lld-engine.md §4.2). Every returned move is
/// legal in [s]; deterministic for a fixed [seed].
class AiEngine {
  static const int _inf = Evaluator.win + 1;

  static Move chooseMove(
    GameState s,
    AiLevel level, {
    int seed = 0,
    int timeBudgetMs = 1000,
  }) => chooseScored(s, level, seed: seed, timeBudgetMs: timeBudgetMs).move;

  static ScoredMove chooseScored(
    GameState s,
    AiLevel level, {
    int seed = 0,
    int timeBudgetMs = 1000,
    Stopwatch? clock,
    int budgetOverrideMs = -1,
  }) {
    switch (level) {
      case AiLevel.easy:
        final m = _easy(s, Random(seed));
        return ScoredMove(m, Evaluator.score(s, s.toMove), 1);
      case AiLevel.medium:
        return _searchRoot(s, 2, Random(seed));
      case AiLevel.hard:
        return _iterativeDeepening(
          s,
          Random(seed),
          timeBudgetMs,
          clock ?? Stopwatch(),
        );
    }
  }

  // --- Easy -----------------------------------------------------------------

  static Move _easy(GameState s, Random rng) {
    final moves = GameEngine.allLegalMoves(s);
    if (rng.nextDouble() < 0.75) {
      final best = _bestGreedyPawnMove(s, moves);
      if (best != null) return best;
    }
    return moves[rng.nextInt(moves.length)];
  }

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

  // --- Medium / Hard shared search -----------------------------------------

  static ScoredMove _searchRoot(GameState s, int depth, Random rng) {
    final me = s.toMove;
    var alpha = -_inf;
    const beta = _inf;
    var bestScore = -_inf - 1;
    final best = <Move>[];
    for (final m in _orderedMoves(s)) {
      final child = (GameEngine.tryApply(s, m) as Applied).state;
      final score = child.winner != null
          ? (child.winner == me ? Evaluator.win : -Evaluator.win)
          : -_negamax(child, depth - 1, -beta, -alpha);
      if (score > bestScore) {
        bestScore = score;
        best
          ..clear()
          ..add(m);
      } else if (score == bestScore) {
        best.add(m);
      }
      if (bestScore > alpha) alpha = bestScore;
    }
    return ScoredMove(best[rng.nextInt(best.length)], bestScore, depth);
  }

  /// Negamax with alpha-beta. Value is from `s.toMove`'s perspective.
  /// Terminal children are scored directly (the engine keeps toMove == winner
  /// after a win, so we never recurse into terminal nodes).
  static int _negamax(GameState s, int depth, int alpha, int beta) {
    if (depth == 0) return Evaluator.score(s, s.toMove);
    final me = s.toMove;
    var best = -_inf - 1;
    for (final m in _orderedMoves(s)) {
      final child = (GameEngine.tryApply(s, m) as Applied).state;
      final score = child.winner != null
          ? (child.winner == me ? Evaluator.win : -Evaluator.win)
          : -_negamax(child, depth - 1, -beta, -alpha);
      if (score > best) best = score;
      if (best > alpha) alpha = best;
      if (alpha >= beta) break; // prune
    }
    return best;
  }

  /// Move ordering for alpha-beta: pawn moves nearest-goal-first, then the
  /// walls that most increase the opponent's shortest path. Non-blocking walls
  /// are pruned entirely — a standard Quoridor engine simplification that also
  /// bounds the branching factor to keep depth-2+ search fast.
  static List<Move> _orderedMoves(GameState s) {
    final grid = WallGrid.fromWalls(s.walls);
    final goal = GameState.goalOf(s.toMove);

    final pawns = <(PawnMove, int)>[];
    for (final c in MoveValidator.legalPawnDestinations(s, s.toMove)) {
      final d = PathFinder.shortestDistance(grid, c, goal);
      pawns.add((PawnMove(c), d < 0 ? kBoardSize * kBoardSize : d));
    }
    pawns.sort((a, b) => a.$2.compareTo(b.$2));

    final moves = <Move>[for (final p in pawns) p.$1];
    moves.addAll(_blockingWalls(s, grid));
    return moves;
  }

  static const int _wallShortlist = 12;

  static List<WallMove> _blockingWalls(GameState s, WallGrid grid) {
    if (s.playerById(s.toMove).wallsLeft <= 0) return const [];
    final opp = _opponent(s);
    final oppPawn = s.playerById(opp).pawn;
    final oppGoal = GameState.goalOf(opp);
    final baseDist = PathFinder.shortestDistance(grid, oppPawn, oppGoal);

    final scored = <(WallMove, int)>[];
    for (var x = 0; x <= kAnchorMax; x++) {
      for (var y = 0; y <= kAnchorMax; y++) {
        for (final o in WallOrientation.values) {
          final w = Wall(x, y, o);
          if (MoveValidator.checkWall(s, s.toMove, w) != null) continue;
          final newDist = PathFinder.shortestDistance(
            grid.withWall(w),
            oppPawn,
            oppGoal,
          );
          final delta = newDist - baseDist; // >= 0 (path always preserved)
          if (delta > 0) scored.add((WallMove(w), delta));
        }
      }
    }
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    return [for (final e in scored.take(_wallShortlist)) e.$1];
  }

  // --- Hard -----------------------------------------------------------------

  static ScoredMove _iterativeDeepening(
    GameState s,
    Random rng,
    int budgetMs,
    Stopwatch clock,
  ) {
    if (!clock.isRunning) clock.start();
    var result = _searchRoot(s, 2, Random(rng.nextInt(1 << 30)));
    for (var depth = 3; depth <= 6; depth++) {
      if (clock.elapsedMilliseconds >= budgetMs) break;
      result = _searchRoot(s, depth, Random(rng.nextInt(1 << 30)));
      if (result.score >= Evaluator.win) break; // proven win, stop early
    }
    return result;
  }

  static PlayerId _opponent(GameState s) =>
      s.config.seatOrder.firstWhere((id) => id != s.toMove);
}
