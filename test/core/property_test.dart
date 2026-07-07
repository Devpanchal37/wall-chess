import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/game_state.dart';
import 'package:wall_chess/core/move_validator.dart';
import 'package:wall_chess/core/game_codec.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/path_finder.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/core/wall_grid.dart';

import 'support/fixtures.dart';
import 'support/random_playout.dart';

const int kGamesPerMode = 200; // docs/test-plan.md §3

void main() {
  for (final playerCount in [2, 4]) {
    test('invariants hold over $kGamesPerMode random ${playerCount}P playouts '
        '(R-13, E-17, invariants 1-7)', () {
      var wallApplyMicros = 0;
      var wallApplyCount = 0;
      final sw = Stopwatch();

      for (var i = 0; i < kGamesPerMode; i++) {
        final seed = 1000 + i;

        void check(bool cond, String what, GameState st, int ply) {
          if (!cond) {
            fail(
              '$what — seed=$seed ply=$ply playerCount=$playerCount\n'
              'record: ${recordOf(st)}',
            );
          }
        }

        final finalState = randomPlayout(
          seed: seed,
          playerCount: playerCount,
          onPly: (prev, next, ply) {
            final grid = WallGrid.fromWalls(next.walls);
            // Invariant 1 (R-13 preserved) + 2 + 3.
            var wallsUsed = 0;
            final seen = <String>{};
            for (final p in next.players) {
              check(
                PathFinder.hasPath(grid, p.pawn, GameState.goalOf(p.id)),
                '${p.id.name} lost their path',
                next,
                ply,
              );
              check(p.wallsLeft >= 0, 'negative walls', next, ply);
              wallsUsed += next.config.wallsPerPlayer - p.wallsLeft;
              check(p.pawn.onBoard, 'pawn off board', next, ply);
              check(
                seen.add(p.pawn.toString()),
                'two pawns share a cell',
                next,
                ply,
              );
            }
            check(
              wallsUsed == next.walls.length,
              'wall count mismatch',
              next,
              ply,
            );
            // Invariant 4 (both directions).
            if (next.winner == null) {
              for (final p in next.players) {
                check(
                  !GameState.goalOf(p.id).isGoal(p.pawn),
                  'pawn on goal but no winner',
                  next,
                  ply,
                );
              }
              // Invariant 7 / E-17: mover always has a pawn move available.
              check(
                MoveValidator.legalPawnDestinations(
                  next,
                  next.toMove,
                ).isNotEmpty,
                'active player has no pawn move',
                next,
                ply,
              );
            } else {
              final w = next.playerById(next.winner!);
              check(
                GameState.goalOf(w.id).isGoal(w.pawn),
                'winner not on goal edge',
                next,
                ply,
              );
            }
            // Invariants 5+6 and E-23 spot checks (plies 10 and 30).
            if (ply == 10 || ply == 30) {
              expectSameState(GameCodec.fromJson(GameCodec.toJson(next)), next);
              expectSameState(GameEngine.undoOne(next), prev);
            }
            // Perf sample: re-apply the recorded move once, timed.
            if (ply == 20 && prev.winner == null) {
              final m = next.history.last.move;
              sw
                ..reset()
                ..start();
              GameEngine.tryApply(prev, m);
              sw.stop();
              wallApplyMicros += sw.elapsedMicroseconds;
              wallApplyCount++;
            }
          },
        );

        expect(
          finalState.winner,
          isNotNull,
          reason:
              'seed $seed did not terminate within 2000 plies\n'
              'record: ${recordOf(finalState)}',
        );
      }

      // docs/test-plan.md §7: tryApply incl. R-13 check < 1ms.
      final avgMicros = wallApplyMicros / wallApplyCount;
      expect(
        avgMicros,
        lessThan(1000),
        reason: 'tryApply too slow: avg ${avgMicros.toStringAsFixed(1)}µs',
      );
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
