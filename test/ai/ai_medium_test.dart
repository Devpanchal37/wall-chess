import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/ai/ai_engine.dart';
import 'package:wall_chess/ai/ai_level.dart';
import 'package:wall_chess/core/apply_result.dart';
import 'package:wall_chess/core/cell.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/game_state.dart';
import 'package:wall_chess/core/move.dart';
import 'package:wall_chess/core/path_finder.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/core/wall_grid.dart';

import '../core/support/fixtures.dart';
import '../core/support/random_playout.dart';

GameState apply(GameState s, Move m) =>
    (GameEngine.tryApply(s, m) as Applied).state;

void main() {
  test('deterministic: same state + seed → same move', () {
    final s = GameEngine.newGame(const GameConfig(playerCount: 2));
    for (var seed = 0; seed < 10; seed++) {
      expect(
        AiEngine.chooseMove(s, AiLevel.medium, seed: seed),
        AiEngine.chooseMove(s, AiLevel.medium, seed: seed),
      );
    }
  });

  test('never returns an illegal move (120 random states)', () {
    for (var i = 0; i < 120; i++) {
      final target = randomPlayout(seed: 6000 + i, playerCount: 2);
      var s = GameEngine.newGame(const GameConfig(playerCount: 2));
      final stop = (target.history.length / 2).floor();
      for (var k = 0; k < stop; k++) {
        s = apply(s, target.history[k].move);
      }
      if (s.winner != null) continue;
      final m = AiEngine.chooseMove(s, AiLevel.medium, seed: i);
      expect(GameEngine.tryApply(s, m), isA<Applied>(), reason: 'game $i');
    }
  });

  test('takes a free win (mate in one)', () {
    final s = stateWith(pawns: {PlayerId.p1: 'd8'});
    final m = AiEngine.chooseMove(s, AiLevel.medium);
    expect(m, const PawnMove(Cell(3, 8))); // d9
  });

  test('blocks an immediate winning threat', () {
    // p1 (to move) is far; p2 sits at e2, one step from its south goal (e1).
    // Medium must stop the immediate loss, not race.
    final s = stateWith(pawns: {PlayerId.p1: 'e6', PlayerId.p2: 'e2'});
    final after = apply(s, AiEngine.chooseMove(s, AiLevel.medium));
    final grid = WallGrid.fromWalls(after.walls);
    final p2Dist = PathFinder.shortestDistance(
      grid,
      after.playerById(PlayerId.p2).pawn,
      GameState.goalOf(PlayerId.p2),
    );
    expect(
      p2Dist,
      greaterThanOrEqualTo(2),
      reason: 'p2 should no longer be one step from winning',
    );
  });

  test('does not walk into an immediate loss when a safe move exists', () {
    final s = stateWith(pawns: {PlayerId.p1: 'e6', PlayerId.p2: 'e2'});
    final after = apply(s, AiEngine.chooseMove(s, AiLevel.medium));
    // p2 to move now; it must NOT have a one-step win available.
    final grid = WallGrid.fromWalls(after.walls);
    final p2Dist = PathFinder.shortestDistance(
      grid,
      after.playerById(PlayerId.p2).pawn,
      GameState.goalOf(PlayerId.p2),
    );
    expect(p2Dist, greaterThan(1));
  });
}
