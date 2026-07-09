import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/ai/evaluation.dart';
import 'package:wall_chess/core/apply_result.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/game_state.dart';
import 'package:wall_chess/core/notation.dart';
import 'package:wall_chess/core/player.dart';

import '../core/support/fixtures.dart';

GameState playTokens(GameState s, List<String> tokens) {
  var st = s;
  for (final t in tokens) {
    st = (GameEngine.tryApply(st, Notation.parseMove(t)) as Applied).state;
  }
  return st;
}

void main() {
  test('shorter own path scores higher for the mover', () {
    final near = stateWith(pawns: {PlayerId.p1: 'e8'}); // dist 1
    final far = stateWith(pawns: {PlayerId.p1: 'e2'}); // dist 7
    expect(
      Evaluator.score(near, PlayerId.p1),
      greaterThan(Evaluator.score(far, PlayerId.p1)),
    );
  });

  test('winning terminal is the max score; loss is the min', () {
    final won = playTokens(stateWith(pawns: {PlayerId.p1: 'd8'}), ['d9']);
    expect(Evaluator.score(won, PlayerId.p1), Evaluator.win);
    expect(Evaluator.score(won, PlayerId.p2), -Evaluator.win);
  });

  test('more walls in hand is better, all else equal', () {
    final more = stateWith(wallsLeft: {PlayerId.p1: 10, PlayerId.p2: 3});
    final less = stateWith(wallsLeft: {PlayerId.p1: 10, PlayerId.p2: 9});
    expect(
      Evaluator.score(more, PlayerId.p1),
      greaterThan(Evaluator.score(less, PlayerId.p1)),
    );
  });

  test('start position is symmetric between the two players', () {
    final s = GameEngine.newGame(const GameConfig(playerCount: 2));
    expect(Evaluator.score(s, PlayerId.p1), Evaluator.score(s, PlayerId.p2));
  });

  test('score favors whoever is closer to goal', () {
    // p1 one step from north (dist 1); p2 six steps from south (dist 6).
    final s = stateWith(pawns: {PlayerId.p1: 'e8', PlayerId.p2: 'e7'});
    expect(Evaluator.score(s, PlayerId.p1), greaterThan(0));
    expect(Evaluator.score(s, PlayerId.p2), lessThan(0));
  });
}
