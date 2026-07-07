import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/apply_result.dart';
import 'package:wall_chess/core/cell.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/game_state.dart';
import 'package:wall_chess/core/move.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/core/reject_reason.dart';
import 'package:wall_chess/core/wall.dart';

import 'support/fixtures.dart';

GameState applied(ApplyResult r) => (r as Applied).state;

void main() {
  test('R-5 pawn move applies; input state is untouched', () {
    final s0 = GameEngine.newGame(const GameConfig(playerCount: 2));
    final r = GameEngine.tryApply(s0, PawnMove(Cell.parse('e2')));
    final s1 = applied(r);
    expect(s1.playerById(PlayerId.p1).pawn, Cell.parse('e2'));
    expect(s1.toMove, PlayerId.p2);
    expect(s1.history.length, 1);
    // immutability of the input:
    expect(s0.playerById(PlayerId.p1).pawn, Cell.parse('e1'));
    expect(s0.history, isEmpty);
    expect(s0.toMove, PlayerId.p1);
  });

  test('R-5 wall move applies: wall added, count decremented, turn passes', () {
    final s0 = GameEngine.newGame(const GameConfig(playerCount: 2));
    final s1 = applied(GameEngine.tryApply(s0, WallMove(Wall.parse('e4h'))));
    expect(s1.walls, contains(Wall.parse('e4h')));
    expect(s1.playerById(PlayerId.p1).wallsLeft, 9);
    expect(s1.toMove, PlayerId.p2);
    expect(s0.walls, isEmpty);
  });

  test('illegal pawn destination rejects with notALegalDestination', () {
    final s0 = GameEngine.newGame(const GameConfig(playerCount: 2));
    final r = GameEngine.tryApply(s0, PawnMove(Cell.parse('e5')));
    expect((r as Rejected).reason, RejectReason.notALegalDestination);
  });

  test('wall rejection reasons pass through', () {
    final s = stateWith(walls: ['e4h']);
    final r = GameEngine.tryApply(s, WallMove(Wall.parse('e4h')));
    expect((r as Rejected).reason, RejectReason.wallOverlap);
  });

  test('R-6 out of walls: wall rejected, pawn moves still offered', () {
    final s = stateWith(wallsLeft: {PlayerId.p1: 0});
    final r = GameEngine.tryApply(s, WallMove(Wall.parse('e4h')));
    expect((r as Rejected).reason, RejectReason.noWallsLeft);
    final moves = GameEngine.allLegalMoves(s);
    expect(moves, isNotEmpty);
    expect(moves.whereType<WallMove>(), isEmpty);
    expect(moves.whereType<PawnMove>(), isNotEmpty);
  });

  test('R-14 reaching the goal row wins and ends the game (E-21)', () {
    final s = stateWith(pawns: {PlayerId.p1: 'd8'});
    final s1 = applied(GameEngine.tryApply(s, PawnMove(Cell.parse('d9'))));
    expect(s1.winner, PlayerId.p1);
    final after = GameEngine.tryApply(s1, PawnMove(Cell.parse('e8')));
    expect((after as Rejected).reason, RejectReason.gameOver);
    expect(GameEngine.allLegalMoves(s1), isEmpty);
  });

  test('E-19 winning by diagonal jump onto the goal row', () {
    final s = stateWith(pawns: {PlayerId.p1: 'e8', PlayerId.p2: 'e9'});
    final s1 = applied(GameEngine.tryApply(s, PawnMove(Cell.parse('d9'))));
    expect(s1.winner, PlayerId.p1);
  });

  test('R-4 4P turn cycle p1→p3→p2→p4→p1', () {
    var s = GameEngine.newGame(const GameConfig(playerCount: 4));
    expect(s.toMove, PlayerId.p1);
    s = applied(GameEngine.tryApply(s, PawnMove(Cell.parse('e2'))));
    expect(s.toMove, PlayerId.p3);
    s = applied(GameEngine.tryApply(s, PawnMove(Cell.parse('b5'))));
    expect(s.toMove, PlayerId.p2);
    s = applied(GameEngine.tryApply(s, PawnMove(Cell.parse('e8'))));
    expect(s.toMove, PlayerId.p4);
    s = applied(GameEngine.tryApply(s, PawnMove(Cell.parse('h5'))));
    expect(s.toMove, PlayerId.p1);
  });

  test('allLegalMoves opening 2P: 3 pawn moves + 128 walls', () {
    final s = GameEngine.newGame(const GameConfig(playerCount: 2));
    final moves = GameEngine.allLegalMoves(s);
    expect(moves.whereType<PawnMove>().length, 3);
    expect(moves.whereType<WallMove>().length, 128);
  });
}
