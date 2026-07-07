import 'dart:ui';

import '../core/cell.dart';
import '../core/wall.dart';
import 'camera.dart';
import 'coords.dart';
import 'math/vec3.dart';

/// Touch → board coordinates (docs/lld-renderer.md Picking section).
/// Both pickers cast a ray onto the tile-top plane y = kTileTop.
class Picking {
  static const double _hysteresis = 0.15; // world units, orientation stickiness
  static const double _edgeSlack = 0.6; // accept radius beyond outer anchors

  static Vec3? _hitTilePlane(OrbitCamera cam, Offset screen, Size size) {
    final ray = cam.rayThrough(screen, size);
    if (ray.dir.y.abs() < 1e-9) return null;
    final t = (kTileTop - ray.origin.y) / ray.dir.y;
    if (t <= 0) return null;
    return ray.origin + ray.dir.scale(t);
  }

  /// Cell under the touch, or null when the ray misses the board.
  static Cell? pickCell(OrbitCamera cam, Offset screen, Size size) {
    final hit = _hitTilePlane(cam, screen, size);
    if (hit == null) return null;
    final cell = Cell(
      (hit.x / kCellSize + 4).round(),
      (4 - hit.z / kCellSize).round(),
    );
    return cell.onBoard ? cell : null;
  }

  /// Nearest groove anchor + orientation. [previous] adds hysteresis so the
  /// ghost wall does not flicker between orientations near the anchor point.
  static Wall? pickWall(
    OrbitCamera cam,
    Offset screen,
    Size size, {
    WallOrientation? previous,
  }) {
    final hit = _hitTilePlane(cam, screen, size);
    if (hit == null) return null;
    final wx = hit.x / kCellSize + 3.5;
    final wy = 3.5 - hit.z / kCellSize;
    if (wx < -_edgeSlack ||
        wx > 7 + _edgeSlack ||
        wy < -_edgeSlack ||
        wy > 7 + _edgeSlack) {
      return null;
    }
    final dV = (wx - wx.round()).abs(); // distance to a vertical groove line
    final dH = (wy - wy.round()).abs(); // distance to a horizontal groove line
    var o = dH < dV ? WallOrientation.horizontal : WallOrientation.vertical;
    if (previous != null && (dH - dV).abs() < _hysteresis) o = previous;
    return Wall(wx.round().clamp(0, 7), wy.round().clamp(0, 7), o);
  }
}
