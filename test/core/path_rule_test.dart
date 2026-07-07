import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/move_validator.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/core/reject_reason.dart';
import 'package:wall_chess/core/wall.dart';

import 'support/fixtures.dart';

void main() {
  // Corridor: a1h,c1h,e1h,g1h block all northward steps from row 1 except
  // through column i. p1 (e1) can only reach the north edge via i1→i9.
  const corridor = ['a1h', 'c1h', 'e1h', 'g1h'];

  test('R-13/E-15 wall sealing the last corridor is rejected', () {
    final s = stateWith(walls: corridor);
    // h1v = V(7,0) blocks e1's only exit east into column i → seals p1.
    expect(
      MoveValidator.checkWall(s, PlayerId.p1, Wall.parse('h1v')),
      RejectReason.wallSealsPlayer,
    );
  });

  test('R-13 harmless wall in the same position is legal', () {
    final s = stateWith(walls: corridor);
    expect(MoveValidator.checkWall(s, PlayerId.p1, Wall.parse('a8h')), isNull);
    expect(MoveValidator.checkWall(s, PlayerId.p1, Wall.parse('h3v')), isNull);
  });

  test('E-16 4P: sealing any single player is rejected', () {
    // Pocket walls around e5 minus its east side; p3 sits inside at e5.
    // e5v completes the seal → p3 (goal: east) is trapped.
    final s = stateWith(
      playerCount: 4,
      pawns: {PlayerId.p3: 'e5'},
      walls: ['d5h', 'd4h', 'd5v'],
    );
    expect(
      MoveValidator.checkWall(s, PlayerId.p1, Wall.parse('e5v')),
      RejectReason.wallSealsPlayer,
    );
    // Same wall with p3 elsewhere is legal.
    final s2 = stateWith(
      playerCount: 4,
      pawns: {PlayerId.p3: 'b5'},
      walls: ['d5h', 'd4h', 'd5v'],
    );
    expect(MoveValidator.checkWall(s2, PlayerId.p1, Wall.parse('e5v')), isNull);
  });

  test(
    'E-24 path check ignores pawns: occupied corridor cell still counts',
    () {
      // p2 parked on i1 — the only cell of p1's remaining route north.
      final s = stateWith(pawns: {PlayerId.p2: 'i1'}, walls: corridor);
      expect(
        MoveValidator.checkWall(s, PlayerId.p1, Wall.parse('a8h')),
        isNull,
      );
    },
  );
}
