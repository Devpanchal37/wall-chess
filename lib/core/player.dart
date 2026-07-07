import 'board.dart';
import 'cell.dart';

enum PlayerId { p1, p2, p3, p4 }

/// The edge a player must reach (docs/rules.md R-2). north == row 8.
enum GoalEdge { north, south, east, west }

extension GoalEdgeX on GoalEdge {
  bool isGoal(Cell cell) => switch (this) {
    GoalEdge.north => cell.r == kBoardSize - 1,
    GoalEdge.south => cell.r == 0,
    GoalEdge.east => cell.c == kBoardSize - 1,
    GoalEdge.west => cell.c == 0,
  };
}
