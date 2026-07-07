import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/board.dart';
import 'package:wall_chess/core/cell.dart';
import 'package:wall_chess/core/path_finder.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/core/wall.dart';
import 'package:wall_chess/core/wall_grid.dart';

WallGrid gridOf(List<String> walls) =>
    WallGrid.fromWalls(walls.map(Wall.parse));

void main() {
  test('open board: e1 to north edge is 8 moves', () {
    const g = WallGrid(0, 0);
    expect(PathFinder.shortestDistance(g, Cell.parse('e1'), GoalEdge.north), 8);
    expect(PathFinder.hasPath(g, Cell.parse('e1'), GoalEdge.north), isTrue);
  });

  test('already on goal edge: distance 0', () {
    const g = WallGrid(0, 0);
    expect(PathFinder.shortestDistance(g, Cell.parse('e1'), GoalEdge.south), 0);
    expect(PathFinder.shortestDistance(g, Cell.parse('i5'), GoalEdge.east), 0);
  });

  test('single-gap wall row: detour east then north (4 + 8 = 12)', () {
    // H(0,0),H(2,0),H(4,0),H(6,0) block northward steps from cols 0..7 at r=0;
    // the only gap is col 8.
    final g = gridOf(['a1h', 'c1h', 'e1h', 'g1h']);
    expect(PathFinder.hasPath(g, Cell.parse('e1'), GoalEdge.north), isTrue);
    expect(
      PathFinder.shortestDistance(g, Cell.parse('e1'), GoalEdge.north),
      12,
    );
  });

  test('fully sealed pocket: no path, distance -1', () {
    // Seals e5 = (4,4) on all four sides. The four canStep asserts make this
    // fixture self-verifying against the rules §1 blocking table.
    final g = gridOf(['d5h', 'd4h', 'd5v', 'e5v']);
    const e5 = Cell(4, 4);
    for (final d in Dir.values) {
      expect(g.canStep(e5, d), isFalse, reason: 'seal leaks toward $d');
    }
    expect(PathFinder.hasPath(g, e5, GoalEdge.north), isFalse);
    expect(PathFinder.shortestDistance(g, e5, GoalEdge.north), -1);
  });

  test('sealed pocket does not affect cells outside it', () {
    final g = gridOf(['d5h', 'd4h', 'd5v', 'e5v']);
    expect(PathFinder.hasPath(g, Cell.parse('a1'), GoalEdge.north), isTrue);
  });
}
