@Tags(['slow'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/ai/ai_engine.dart';
import 'package:wall_chess/ai/ai_level.dart';
import 'package:wall_chess/core/apply_result.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/player.dart';

/// Plays one game; returns the winner. [levels] maps each seat to a level.
/// Hard is given a small fixed budget so the suite stays bounded.
PlayerId _play(Map<PlayerId, AiLevel> levels, int seed) {
  var s = GameEngine.newGame(const GameConfig(playerCount: 2));
  for (var ply = 0; ply < 300 && s.winner == null; ply++) {
    final level = levels[s.toMove]!;
    final move = AiEngine.chooseMove(
      s,
      level,
      seed: seed * 1000 + ply,
      timeBudgetMs: 120,
    );
    s = (GameEngine.tryApply(s, move) as Applied).state;
  }
  return s.winner ?? PlayerId.p1;
}

/// Win rate of [a] against [b] over [games] games, alternating who starts.
double _winRate(AiLevel a, AiLevel b, int games) {
  var wins = 0;
  for (var g = 0; g < games; g++) {
    final aIsP1 = g.isEven;
    final levels = aIsP1
        ? {PlayerId.p1: a, PlayerId.p2: b}
        : {PlayerId.p1: b, PlayerId.p2: a};
    final winner = _play(levels, 1 + g);
    final aWon = (winner == PlayerId.p1) == aIsP1;
    if (aWon) wins++;
  }
  return wins / games;
}

void main() {
  const games = 30;

  test(
    'Hard > Medium > Easy strength ordering (docs/test-plan §2)',
    () {
      final hardVsEasy = _winRate(AiLevel.hard, AiLevel.easy, games);
      final mediumVsEasy = _winRate(AiLevel.medium, AiLevel.easy, games);
      final hardVsMedium = _winRate(AiLevel.hard, AiLevel.medium, games);

      // ignore: avoid_print
      print(
        'Strength over $games games each:\n'
        '  Hard vs Easy    ${(hardVsEasy * 100).toStringAsFixed(0)}%\n'
        '  Medium vs Easy  ${(mediumVsEasy * 100).toStringAsFixed(0)}%\n'
        '  Hard vs Medium  ${(hardVsMedium * 100).toStringAsFixed(0)}%',
      );

      expect(hardVsEasy, greaterThanOrEqualTo(0.80));
      expect(mediumVsEasy, greaterThanOrEqualTo(0.65));
      expect(hardVsMedium, greaterThanOrEqualTo(0.50));
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );
}
