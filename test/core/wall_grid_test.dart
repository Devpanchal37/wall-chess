import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/board.dart';
import 'package:wall_chess/core/cell.dart';
import 'package:wall_chess/core/wall.dart';
import 'package:wall_chess/core/wall_grid.dart';

WallGrid gridOf(List<String> walls) =>
    WallGrid.fromWalls(walls.map(Wall.parse));

void main() {
  group('rules §1 blocking table', () {
    test('§1 north from e4 blocked by H(3,3)=d4h and H(4,3)=e4h only', () {
      const from = Cell(4, 3); // e4
      expect(gridOf(['d4h']).canStep(from, Dir.north), isFalse);
      expect(gridOf(['e4h']).canStep(from, Dir.north), isFalse);
      expect(gridOf(['c4h', 'f4h']).canStep(from, Dir.north), isTrue);
    });

    test('§1 south from e5 blocked by H(3,3)=d4h and H(4,3)=e4h only', () {
      const from = Cell(4, 4); // e5
      expect(gridOf(['d4h']).canStep(from, Dir.south), isFalse);
      expect(gridOf(['e4h']).canStep(from, Dir.south), isFalse);
      expect(gridOf(['c4h', 'f4h']).canStep(from, Dir.south), isTrue);
    });

    test('§1 east from e5 blocked by V(4,3)=e4v and V(4,4)=e5v only', () {
      const from = Cell(4, 4); // e5
      expect(gridOf(['e4v']).canStep(from, Dir.east), isFalse);
      expect(gridOf(['e5v']).canStep(from, Dir.east), isFalse);
      expect(gridOf(['e3v', 'e6v']).canStep(from, Dir.east), isTrue);
    });

    test('§1 west from e5 blocked by V(3,3)=d4v and V(3,4)=d5v only', () {
      const from = Cell(4, 4); // e5
      expect(gridOf(['d4v']).canStep(from, Dir.west), isFalse);
      expect(gridOf(['d5v']).canStep(from, Dir.west), isFalse);
      expect(gridOf(['d3v', 'd6v']).canStep(from, Dir.west), isTrue);
    });

    test('walls do not block parallel movement', () {
      // A horizontal wall never blocks east/west; vertical never north/south.
      expect(gridOf(['e4h']).canStep(const Cell(4, 3), Dir.east), isTrue);
      expect(gridOf(['e4h']).canStep(const Cell(4, 3), Dir.west), isTrue);
      expect(gridOf(['e4v']).canStep(const Cell(4, 4), Dir.north), isTrue);
      expect(gridOf(['e4v']).canStep(const Cell(4, 4), Dir.south), isTrue);
    });
  });

  test('canStep off board is false (empty grid)', () {
    const g = WallGrid(0, 0);
    expect(g.canStep(const Cell(4, 8), Dir.north), isFalse);
    expect(g.canStep(const Cell(4, 0), Dir.south), isFalse);
    expect(g.canStep(const Cell(8, 4), Dir.east), isFalse);
    expect(g.canStep(const Cell(0, 4), Dir.west), isFalse);
  });

  test('E-25 anchors at (0,0)/(7,7) block correct edge steps', () {
    final g = gridOf(['a1h', 'h8v']);
    expect(g.canStep(const Cell(0, 0), Dir.north), isFalse);
    expect(g.canStep(const Cell(1, 0), Dir.north), isFalse);
    expect(g.canStep(const Cell(2, 0), Dir.north), isTrue);
    expect(g.canStep(const Cell(7, 7), Dir.east), isFalse);
    expect(g.canStep(const Cell(7, 8), Dir.east), isFalse);
    expect(g.canStep(const Cell(7, 6), Dir.east), isTrue);
  });

  test('withWall adds; hasWallAt out-of-range is false', () {
    const empty = WallGrid(0, 0);
    final g = empty.withWall(Wall.parse('e4h'));
    expect(g.hasWallAt(4, 3, WallOrientation.horizontal), isTrue);
    expect(g.hasWallAt(4, 3, WallOrientation.vertical), isFalse);
    expect(
      empty.hasWallAt(4, 3, WallOrientation.horizontal),
      isFalse,
      reason: 'withWall must not mutate the receiver',
    );
    expect(g.hasWallAt(-1, 0, WallOrientation.horizontal), isFalse);
    expect(g.hasWallAt(0, 8, WallOrientation.vertical), isFalse);
  });

  test('fromWalls matches repeated withWall', () {
    final walls = ['a1h', 'e4v', 'h8h'].map(Wall.parse).toList();
    var acc = const WallGrid(0, 0);
    for (final w in walls) {
      acc = acc.withWall(w);
    }
    final direct = WallGrid.fromWalls(walls);
    expect(acc.hBits, direct.hBits);
    expect(acc.vBits, direct.vBits);
  });
}
