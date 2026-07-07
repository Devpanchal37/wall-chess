import 'board.dart';
import 'cell.dart';
import 'wall.dart';

/// O(1) wall-blocking lookups over two 64-bit bitboards (bit = y*8+x).
/// Implements the movement-blocking table of docs/rules.md §1 exactly.
class WallGrid {
  final int hBits;
  final int vBits;

  const WallGrid(this.hBits, this.vBits);

  factory WallGrid.fromWalls(Iterable<Wall> walls) {
    var h = 0;
    var v = 0;
    for (final w in walls) {
      final bit = 1 << (w.y * 8 + w.x);
      if (w.o == WallOrientation.horizontal) {
        h |= bit;
      } else {
        v |= bit;
      }
    }
    return WallGrid(h, v);
  }

  WallGrid withWall(Wall w) {
    final bit = 1 << (w.y * 8 + w.x);
    return w.o == WallOrientation.horizontal
        ? WallGrid(hBits | bit, vBits)
        : WallGrid(hBits, vBits | bit);
  }

  bool hasWallAt(int x, int y, WallOrientation o) {
    if (x < 0 || x > kAnchorMax || y < 0 || y > kAnchorMax) return false;
    final bit = 1 << (y * 8 + x);
    final bits = o == WallOrientation.horizontal ? hBits : vBits;
    return (bits & bit) != 0;
  }

  /// True iff `from` and `from.step(d)` are on board and no wall blocks the
  /// step (docs/rules.md §1 table; out-of-range anchors never block).
  bool canStep(Cell from, Dir d) {
    if (!from.onBoard || !from.step(d).onBoard) return false;
    const h = WallOrientation.horizontal;
    const v = WallOrientation.vertical;
    final c = from.c;
    final r = from.r;
    return switch (d) {
      Dir.north => !hasWallAt(c - 1, r, h) && !hasWallAt(c, r, h),
      Dir.south => !hasWallAt(c - 1, r - 1, h) && !hasWallAt(c, r - 1, h),
      Dir.east => !hasWallAt(c, r - 1, v) && !hasWallAt(c, r, v),
      Dir.west => !hasWallAt(c - 1, r - 1, v) && !hasWallAt(c - 1, r, v),
    };
  }
}
