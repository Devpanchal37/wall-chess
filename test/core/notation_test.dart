import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/board.dart';
import 'package:wall_chess/core/cell.dart';
import 'package:wall_chess/core/move.dart';
import 'package:wall_chess/core/notation.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/core/wall.dart';

void main() {
  group('Cell', () {
    test('§1 e1 is (4,0), a1 is (0,0), i9 is (8,8)', () {
      expect(Cell.parse('e1'), const Cell(4, 0));
      expect(Cell.parse('a1'), const Cell(0, 0));
      expect(Cell.parse('i9'), const Cell(8, 8));
      expect(const Cell(4, 0).toString(), 'e1');
    });

    test('§1 round-trip all 81 cells', () {
      for (var c = 0; c < kBoardSize; c++) {
        for (var r = 0; r < kBoardSize; r++) {
          final cell = Cell(c, r);
          expect(Cell.parse(cell.toString()), cell);
        }
      }
    });

    test('§1 invalid cells throw', () {
      for (final s in ['j1', 'e0', 'e10', '', 'e', '1e', 'ee']) {
        expect(() => Cell.parse(s), throwsFormatException, reason: s);
      }
    });

    test('step() moves per Dir table', () {
      expect(const Cell(4, 4).step(Dir.north), const Cell(4, 5));
      expect(const Cell(4, 4).step(Dir.south), const Cell(4, 3));
      expect(const Cell(4, 4).step(Dir.east), const Cell(5, 4));
      expect(const Cell(4, 4).step(Dir.west), const Cell(3, 4));
    });

    test('onBoard edges', () {
      expect(const Cell(0, 0).onBoard, isTrue);
      expect(const Cell(8, 8).onBoard, isTrue);
      expect(const Cell(-1, 0).onBoard, isFalse);
      expect(const Cell(0, 9).onBoard, isFalse);
    });
  });

  group('Dir', () {
    test('perpendicular pairs', () {
      expect(Dir.north.perpendicular, [Dir.east, Dir.west]);
      expect(Dir.south.perpendicular, [Dir.east, Dir.west]);
      expect(Dir.east.perpendicular, [Dir.north, Dir.south]);
      expect(Dir.west.perpendicular, [Dir.north, Dir.south]);
    });
  });

  group('Wall', () {
    test('§1 e3h is H(4,2); a1v is V(0,0); h8h is H(7,7)', () {
      expect(Wall.parse('e3h'), const Wall(4, 2, WallOrientation.horizontal));
      expect(Wall.parse('a1v'), const Wall(0, 0, WallOrientation.vertical));
      expect(Wall.parse('h8h'), const Wall(7, 7, WallOrientation.horizontal));
      expect(const Wall(4, 2, WallOrientation.horizontal).toString(), 'e3h');
    });

    test('§1 invalid walls throw', () {
      for (final s in ['i1h', 'a9v', 'e3x', 'e3', 'e3hh']) {
        expect(() => Wall.parse(s), throwsFormatException, reason: s);
      }
    });
  });

  group('Notation moves', () {
    test('§1 pawn move e2 / wall move e3h round-trip', () {
      expect(Notation.parseMove('e2'), const PawnMove(Cell(4, 1)));
      expect(
        Notation.parseMove('e3h'),
        const WallMove(Wall(4, 2, WallOrientation.horizontal)),
      );
      expect(Notation.moveToString(const PawnMove(Cell(4, 1))), 'e2');
      expect(
        Notation.moveToString(
          const WallMove(Wall(4, 2, WallOrientation.horizontal)),
        ),
        'e3h',
      );
    });
  });

  group('GoalEdge', () {
    test('R-2 goal predicates', () {
      expect(GoalEdge.north.isGoal(const Cell(3, 8)), isTrue);
      expect(GoalEdge.south.isGoal(const Cell(3, 0)), isTrue);
      expect(GoalEdge.east.isGoal(const Cell(8, 3)), isTrue);
      expect(GoalEdge.west.isGoal(const Cell(0, 3)), isTrue);
      expect(GoalEdge.north.isGoal(const Cell(3, 7)), isFalse);
    });
  });
}
