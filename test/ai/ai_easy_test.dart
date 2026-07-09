import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/ai/ai_engine.dart';
import 'package:wall_chess/ai/ai_level.dart';
import 'package:wall_chess/core/apply_result.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/move.dart';
import 'package:wall_chess/core/path_finder.dart';
import 'package:wall_chess/core/game_state.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/core/wall_grid.dart';

import '../core/support/random_playout.dart';

void main() {
  test('deterministic: same state + seed → same move', () {
    final s = GameEngine.newGame(const GameConfig(playerCount: 2));
    for (var seed = 0; seed < 20; seed++) {
      expect(
        AiEngine.chooseMove(s, AiLevel.easy, seed: seed),
        AiEngine.chooseMove(s, AiLevel.easy, seed: seed),
      );
    }
  });

  test('never returns an illegal move (200 random states)', () {
    for (var i = 0; i < 200; i++) {
      // Play a random game to a random ply, then ask Easy for a move there.
      final target = randomPlayout(seed: 5000 + i, playerCount: 2);
      // Re-derive a mid-game state deterministically.
      var s = GameEngine.newGame(const GameConfig(playerCount: 2));
      final stop = (target.history.length / 2).floor();
      for (var k = 0; k < stop; k++) {
        s = (GameEngine.tryApply(s, target.history[k].move) as Applied).state;
      }
      if (s.winner != null) continue;
      final m = AiEngine.chooseMove(s, AiLevel.easy, seed: i);
      expect(
        GameEngine.tryApply(s, m),
        isA<Applied>(),
        reason: 'illegal Easy move at game $i',
      );
    }
  });

  test('mostly advances toward its own goal from the opening', () {
    final s = GameEngine.newGame(const GameConfig(playerCount: 2));
    final grid = WallGrid.fromWalls(s.walls);
    final startDist = PathFinder.shortestDistance(
      grid,
      s.playerById(PlayerId.p1).pawn,
      GameState.goalOf(PlayerId.p1),
    );
    var advances = 0;
    for (var seed = 0; seed < 50; seed++) {
      final m = AiEngine.chooseMove(s, AiLevel.easy, seed: seed);
      if (m is PawnMove) {
        final d = PathFinder.shortestDistance(
          grid,
          m.to,
          GameState.goalOf(PlayerId.p1),
        );
        if (d < startDist) advances++;
      }
    }
    expect(advances, greaterThanOrEqualTo(30), reason: '$advances/50 advanced');
  });
}
