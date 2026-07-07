import 'cell.dart';
import 'board.dart';
import 'game_state.dart';
import 'path_finder.dart';
import 'player.dart';
import 'reject_reason.dart';
import 'wall.dart';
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

  /// R-6, R-12a-c, R-13: full wall-placement legality for [p].
  /// Returns null when legal, else the (first, cheapest-to-detect) reason.
  static RejectReason? checkWall(GameState s, PlayerId p, Wall w) {
    if (!w.onBoard) return RejectReason.wallOffBoard; // R-12a
    if (s.playerById(p).wallsLeft <= 0) return RejectReason.noWallsLeft; // R-6

    bool has(int x, int y, WallOrientation o) =>
        x >= 0 &&
        x <= kAnchorMax &&
        y >= 0 &&
        y <= kAnchorMax &&
        s.walls.contains(Wall(x, y, o));

    const h = WallOrientation.horizontal;
    const v = WallOrientation.vertical;
    if (w.o == h) {
      // R-12b overlap: collinear neighbors sharing a segment.
      if (has(w.x - 1, w.y, h) || has(w.x, w.y, h) || has(w.x + 1, w.y, h)) {
        return RejectReason.wallOverlap;
      }
      if (has(w.x, w.y, v)) return RejectReason.wallCross; // R-12c
    } else {
      if (has(w.x, w.y - 1, v) || has(w.x, w.y, v) || has(w.x, w.y + 1, v)) {
        return RejectReason.wallOverlap;
      }
      if (has(w.x, w.y, h)) return RejectReason.wallCross;
    }

    // R-13 golden rule: every player keeps a path to their goal.
    final grid = WallGrid.fromWalls(s.walls).withWall(w);
    for (final ps in s.players) {
      if (!PathFinder.hasPath(grid, ps.pawn, GameState.goalOf(ps.id))) {
        return RejectReason.wallSealsPlayer;
      }
    }
    return null;
  }
}
