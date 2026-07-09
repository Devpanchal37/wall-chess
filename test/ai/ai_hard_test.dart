@Tags(['slow'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/ai/ai_engine.dart';
import 'package:wall_chess/ai/ai_level.dart';
import 'package:wall_chess/core/apply_result.dart';
import 'package:wall_chess/core/cell.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/move.dart';
import 'package:wall_chess/core/player.dart';

import '../core/support/fixtures.dart';
import '../core/support/random_playout.dart';

void main() {
  test('deterministic at a fixed depth', () {
    final s = GameEngine.newGame(const GameConfig(playerCount: 2));
    for (var seed = 0; seed < 6; seed++) {
      expect(
        AiEngine.chooseScored(s, AiLevel.hard, seed: seed, maxDepth: 3).move,
        AiEngine.chooseScored(s, AiLevel.hard, seed: seed, maxDepth: 3).move,
      );
    }
  });

  test('never returns an illegal move (60 random states)', () {
    for (var i = 0; i < 60; i++) {
      final target = randomPlayout(seed: 7000 + i, playerCount: 2);
      var s = GameEngine.newGame(const GameConfig(playerCount: 2));
      final stop = (target.history.length / 2).floor();
      for (var k = 0; k < stop; k++) {
        s = (GameEngine.tryApply(s, target.history[k].move) as Applied).state;
      }
      if (s.winner != null) continue;
      final m = AiEngine.chooseMove(
        s,
        AiLevel.hard,
        seed: i,
        timeBudgetMs: 200,
      );
      expect(GameEngine.tryApply(s, m), isA<Applied>(), reason: 'game $i');
    }
  });

  test('takes a free win', () {
    final s = stateWith(pawns: {PlayerId.p1: 'd8'});
    expect(AiEngine.chooseMove(s, AiLevel.hard), const PawnMove(Cell(3, 8)));
  });

  test('depth-2 fallback equals Medium on the same fixture', () {
    final s = stateWith(pawns: {PlayerId.p1: 'e6', PlayerId.p2: 'e2'});
    for (var seed = 0; seed < 4; seed++) {
      final hard = AiEngine.chooseScored(
        s,
        AiLevel.hard,
        seed: seed,
        maxDepth: 2,
      ).move;
      final medium = AiEngine.chooseMove(s, AiLevel.medium, seed: seed);
      expect(hard, medium, reason: 'seed $seed');
    }
  });

  test('respects the time budget (real clock)', () {
    final s = GameEngine.newGame(const GameConfig(playerCount: 2));
    final sw = Stopwatch()..start();
    AiEngine.chooseMove(s, AiLevel.hard, timeBudgetMs: 300);
    sw.stop();
    expect(
      sw.elapsedMilliseconds,
      lessThan(900),
      reason: 'took ${sw.elapsedMilliseconds}ms for a 300ms budget',
    );
  });
}
