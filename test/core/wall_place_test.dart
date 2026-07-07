import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/move_validator.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/core/reject_reason.dart';
import 'package:wall_chess/core/wall.dart';

import 'support/fixtures.dart';

RejectReason? check(dynamic s, String wall) =>
    MoveValidator.checkWall(s, s.toMove, Wall.parse(wall));

void main() {
  test('E-11 exact duplicate wall rejects with wallOverlap', () {
    final s = stateWith(walls: ['e4h']);
    expect(check(s, 'e4h'), RejectReason.wallOverlap);
    final sv = stateWith(walls: ['e4v']);
    expect(check(sv, 'e4v'), RejectReason.wallOverlap);
  });

  test('E-12 half-overlapping collinear neighbors reject', () {
    final s = stateWith(walls: ['d4h']);
    expect(check(s, 'e4h'), RejectReason.wallOverlap);
    expect(check(s, 'c4h'), RejectReason.wallOverlap);
    final sv = stateWith(walls: ['e4v']);
    expect(check(sv, 'e5v'), RejectReason.wallOverlap);
    expect(check(sv, 'e3v'), RejectReason.wallOverlap);
  });

  test('E-13 crossing at the same anchor rejects with wallCross', () {
    expect(check(stateWith(walls: ['e4h']), 'e4v'), RejectReason.wallCross);
    expect(check(stateWith(walls: ['e4v']), 'e4h'), RejectReason.wallCross);
  });

  test('E-14 corner-touching and parallel-adjacent walls are legal', () {
    final s = stateWith(walls: ['e4h']);
    for (final w in ['d4v', 'd3v', 'f5v', 'e3h', 'e5h', 'c4v', 'f4v']) {
      expect(check(s, w), isNull, reason: '$w should be legal beside e4h');
    }
  });

  test('E-18/E-20 out of walls rejects with noWallsLeft', () {
    final s = stateWith(wallsLeft: {PlayerId.p1: 0});
    expect(check(s, 'e4h'), RejectReason.noWallsLeft);
  });

  test('wall with off-board anchor rejects with wallOffBoard', () {
    final s = stateWith();
    expect(
      MoveValidator.checkWall(
        s,
        PlayerId.p1,
        const Wall(8, 0, WallOrientation.horizontal),
      ),
      RejectReason.wallOffBoard,
    );
    expect(
      MoveValidator.checkWall(
        s,
        PlayerId.p1,
        const Wall(0, -1, WallOrientation.vertical),
      ),
      RejectReason.wallOffBoard,
    );
  });

  test('E-25 extreme anchors are legal on an empty board', () {
    final s = stateWith();
    expect(check(s, 'a1h'), isNull);
    expect(check(s, 'h8v'), isNull);
  });
}
