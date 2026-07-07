import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/move_validator.dart';
import 'package:wall_chess/core/player.dart';

import 'support/fixtures.dart';

void main() {
  test('R-8 opening: p1 at e1 can reach d1, e2, f1', () {
    final s = GameEngine.newGame(const GameConfig(playerCount: 2));
    expect(sortedCells(MoveValidator.legalPawnDestinations(s, PlayerId.p1)), [
      'd1',
      'e2',
      'f1',
    ]);
  });

  test('R-8 center pawn has four destinations', () {
    final s = stateWith(pawns: {PlayerId.p1: 'e5'});
    expect(sortedCells(MoveValidator.legalPawnDestinations(s, PlayerId.p1)), [
      'd5',
      'e4',
      'e6',
      'f5',
    ]);
  });

  test('E-1 occupied neighbor is never a simple destination', () {
    final s = stateWith(pawns: {PlayerId.p1: 'e1', PlayerId.p2: 'e2'});
    final dests = sortedCells(
      MoveValidator.legalPawnDestinations(s, PlayerId.p1),
    );
    expect(dests, isNot(contains('e2')));
    expect(dests, containsAll(['d1', 'f1']));
  });

  test('E-2 wall blocks the step through it', () {
    // e1h = H(4,0) blocks e1→e2.
    final s = stateWith(pawns: {PlayerId.p1: 'e1'}, walls: ['e1h']);
    expect(sortedCells(MoveValidator.legalPawnDestinations(s, PlayerId.p1)), [
      'd1',
      'f1',
    ]);
  });
}
