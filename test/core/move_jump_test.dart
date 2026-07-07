import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/move_validator.dart';
import 'package:wall_chess/core/player.dart';

import 'support/fixtures.dart';

List<String> destsOf(dynamic s) =>
    sortedCells(MoveValidator.legalPawnDestinations(s, PlayerId.p1));

void main() {
  test('E-3/E-6 straight jump over adjacent pawn; diagonals NOT offered', () {
    final s = stateWith(pawns: {PlayerId.p1: 'e5', PlayerId.p2: 'e6'});
    final dests = destsOf(s);
    expect(dests, ['d5', 'e4', 'e7', 'f5']);
    expect(dests, isNot(contains('e6'))); // E-1 refresher
    expect(dests, isNot(contains('d6'))); // E-6
    expect(dests, isNot(contains('f6'))); // E-6
  });

  test(
    'E-4 wall behind opponent blocks straight jump, opens both diagonals',
    () {
      // e6h = H(4,5) blocks e6→e7.
      final s = stateWith(
        pawns: {PlayerId.p1: 'e5', PlayerId.p2: 'e6'},
        walls: ['e6h'],
      );
      expect(destsOf(s), ['d5', 'd6', 'e4', 'f5', 'f6']);
    },
  );

  test('E-7 wall also blocking one diagonal leaves only the other', () {
    // d6v = V(3,5) blocks e6→d6.
    final s = stateWith(
      pawns: {PlayerId.p1: 'e5', PlayerId.p2: 'e6'},
      walls: ['e6h', 'd6v'],
    );
    final dests = destsOf(s);
    expect(dests, isNot(contains('d6')));
    expect(dests, contains('f6'));
  });

  test('E-5 board edge behind opponent opens diagonals', () {
    final s = stateWith(pawns: {PlayerId.p1: 'e8', PlayerId.p2: 'e9'});
    final dests = destsOf(s);
    expect(dests, isNot(contains('e9')));
    expect(dests, containsAll(['d9', 'f9']));
  });

  test('E-8 corner: only the on-board diagonal is offered', () {
    final s = stateWith(pawns: {PlayerId.p1: 'h9', PlayerId.p2: 'i9'});
    final dests = destsOf(s);
    expect(dests, contains('i8'));
    expect(dests, containsAll(['g9', 'h8']));
    expect(dests.length, 3);
  });

  test('E-9/R-11 two pawns in a line: no double jump, diagonals open', () {
    final s = stateWith(
      playerCount: 4,
      pawns: {PlayerId.p1: 'e4', PlayerId.p2: 'e5', PlayerId.p3: 'e6'},
    );
    final dests = destsOf(s);
    expect(dests, isNot(contains('e6')));
    expect(dests, isNot(contains('e7')));
    expect(dests, containsAll(['d5', 'f5']));
  });

  test('E-10 diagonal occupied by a third pawn is not offered', () {
    final s = stateWith(
      playerCount: 4,
      pawns: {
        PlayerId.p1: 'e4',
        PlayerId.p2: 'e5',
        PlayerId.p3: 'e6',
        PlayerId.p4: 'd5',
      },
    );
    final dests = destsOf(s);
    expect(dests, isNot(contains('d5')));
    expect(dests, contains('f5'));
  });

  test('dedup: same diagonal reachable via two neighbors appears once', () {
    // p2 at e6 (jump N blocked by e6h → diagonals d6, f6) and
    // p3 at f5 (jump E blocked by f5v → diagonals f6, f4): f6 arrives twice.
    final s = stateWith(
      playerCount: 4,
      pawns: {PlayerId.p1: 'e5', PlayerId.p2: 'e6', PlayerId.p3: 'f5'},
      walls: ['e6h', 'f5v'],
    );
    final dests = destsOf(s);
    expect(dests, ['d5', 'd6', 'e4', 'f4', 'f6']);
    expect(dests.toSet().length, dests.length, reason: 'no duplicates');
  });
}
