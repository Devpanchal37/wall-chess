import 'cell.dart';
import 'board.dart';
import 'game_state.dart';
import 'player.dart';
import 'wall_grid.dart';

/// Pawn-move and wall-placement legality (docs/rules.md R-8..R-13).
class MoveValidator {
  /// R-8 simple moves. Jump rules R-9..R-11 arrive with move_jump_test.
  /// Returns deduplicated destinations in unspecified order.
  static List<Cell> legalPawnDestinations(GameState s, PlayerId p) {
    final grid = WallGrid.fromWalls(s.walls);
    final a = s.playerById(p).pawn;
    final out = <Cell>{};
    for (final d in Dir.values) {
      if (!grid.canStep(a, d)) continue;
      final b = a.step(d);
      if (!s.cellOccupied(b)) {
        out.add(b); // R-8
      }
    }
    return out.toList();
  }
}
