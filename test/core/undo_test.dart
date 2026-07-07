import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/apply_result.dart';
import 'package:wall_chess/core/cell.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/game_state.dart';
import 'package:wall_chess/core/move.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/core/wall.dart';

import 'support/fixtures.dart';

GameState apply(GameState s, Move m) =>
    (GameEngine.tryApply(s, m) as Applied).state;

void main() {
  test('invariant-6 undo of a pawn move restores the previous state', () {
    final s0 = GameEngine.newGame(const GameConfig(playerCount: 2));
    final s1 = apply(s0, PawnMove(Cell.parse('e2')));
    expectSameState(GameEngine.undoOne(s1), s0);
  });

  test('invariant-6 undo of a wall move restores the previous state', () {
    final s0 = GameEngine.newGame(const GameConfig(playerCount: 2));
    final s1 = apply(s0, WallMove(Wall.parse('e4h')));
    expectSameState(GameEngine.undoOne(s1), s0);
  });

  test('three moves, three undos, back to the start', () {
    final s0 = GameEngine.newGame(const GameConfig(playerCount: 2));
    final s1 = apply(s0, PawnMove(Cell.parse('e2')));
    final s2 = apply(s1, PawnMove(Cell.parse('e8')));
    final s3 = apply(s2, WallMove(Wall.parse('c6v')));
    var u = GameEngine.undoOne(s3);
    expectSameState(u, s2);
    u = GameEngine.undoOne(u);
    expectSameState(u, s1);
    u = GameEngine.undoOne(u);
    expectSameState(u, s0);
  });

  test('E-22 undo with empty history is a no-op', () {
    final s0 = GameEngine.newGame(const GameConfig(playerCount: 2));
    expectSameState(GameEngine.undoOne(s0), s0);
  });

  test('undo after a win clears the winner and re-enables play', () {
    final s = stateWith(pawns: {PlayerId.p1: 'd8'});
    final won = apply(s, PawnMove(Cell.parse('d9')));
    expect(won.winner, PlayerId.p1);
    final undone = GameEngine.undoOne(won);
    expect(undone.winner, isNull);
    expect(GameEngine.allLegalMoves(undone), isNotEmpty);
  });
}
