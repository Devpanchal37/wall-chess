import 'cell.dart';
import 'board.dart';
import 'game_state.dart';
import 'player.dart';
import 'wall_grid.dart';

/// Pawn-move and wall-placement legality (docs/rules.md R-8..R-13).
class MoveValidator {
  /// R-8..R-11: simple moves, straight jumps, diagonal jumps.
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
        continue;
      }
      // R-9 straight jump: legal iff the cell beyond is reachable and free.
      final c = b.step(d);
      if (grid.canStep(b, d) && !s.cellOccupied(c)) {
        out.add(c);
      } else {
        // R-10 diagonal jump — triggers when the straight landing is blocked
        // by wall, board edge, or a third pawn (4P decision, rules §4).
        // R-11 (no double jump) falls out: we never look past c.
        for (final perp in d.perpendicular) {
          final e = b.step(perp);
          if (grid.canStep(b, perp) && !s.cellOccupied(e)) out.add(e);
        }
      }
    }
    return out.toList();
  }
}
