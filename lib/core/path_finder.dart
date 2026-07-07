import 'dart:collection';

import 'board.dart';
import 'cell.dart';
import 'player.dart';
import 'wall_grid.dart';

/// BFS over the 81 cells honoring walls only — pawns are ignored by design
/// (docs/rules.md R-13, E-24).
class PathFinder {
  static bool hasPath(WallGrid g, Cell from, GoalEdge goal) =>
      shortestDistance(g, from, goal) >= 0;

  /// Length of the shortest wall-respecting path from [from] to any cell of
  /// [goal], or -1 if unreachable.
  static int shortestDistance(WallGrid g, Cell from, GoalEdge goal) {
    if (goal.isGoal(from)) return 0;
    final dist = List<int>.filled(kBoardSize * kBoardSize, -1);
    int idx(Cell c) => c.r * kBoardSize + c.c;
    final queue = Queue<Cell>()..add(from);
    dist[idx(from)] = 0;
    while (queue.isNotEmpty) {
      final cur = queue.removeFirst();
      final d0 = dist[idx(cur)];
      for (final d in Dir.values) {
        if (!g.canStep(cur, d)) continue;
        final next = cur.step(d);
        if (dist[idx(next)] != -1) continue;
        if (goal.isGoal(next)) return d0 + 1;
        dist[idx(next)] = d0 + 1;
        queue.add(next);
      }
    }
    return -1;
  }
}
