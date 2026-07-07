import 'dart:math' as math;
import 'dart:ui';

import '../math/vec3.dart';

/// Triangle mesh with one base color (flat-shaded low-poly style).
/// All builders produce outward-wound triangles: (b−a)×(c−a) points out of
/// the solid, so signed volume is positive and backface culling works.
class Mesh {
  final List<Vec3> verts;
  final List<(int, int, int)> tris;
  final Color color;

  const Mesh(this.verts, this.tris, this.color);

  Mesh translated(Vec3 d) => Mesh([for (final v in verts) v + d], tris, color);

  Mesh mapVerts(Vec3 Function(Vec3) f) =>
      Mesh([for (final v in verts) f(v)], tris, color);

  Mesh withColor(Color c) => Mesh(verts, tris, c);

  Vec3 get centroid {
    var sum = const Vec3(0, 0, 0);
    for (final v in verts) {
      sum = sum + v;
    }
    return sum.scale(1 / verts.length);
  }

  static Mesh box({
    required Vec3 center,
    required Vec3 size,
    required Color color,
  }) {
    final hx = size.x / 2, hy = size.y / 2, hz = size.z / 2;
    final v = [
      center + Vec3(-hx, -hy, -hz), // 0
      center + Vec3(hx, -hy, -hz), // 1
      center + Vec3(hx, hy, -hz), // 2
      center + Vec3(-hx, hy, -hz), // 3
      center + Vec3(-hx, -hy, hz), // 4
      center + Vec3(hx, -hy, hz), // 5
      center + Vec3(hx, hy, hz), // 6
      center + Vec3(-hx, hy, hz), // 7
    ];
    const t = [
      (4, 5, 6), (4, 6, 7), // front  +z
      (1, 0, 3), (1, 3, 2), // back   -z
      (5, 1, 2), (5, 2, 6), // right  +x
      (0, 4, 7), (0, 7, 3), // left   -x
      (7, 6, 2), (7, 2, 3), // top    +y
      (0, 1, 5), (0, 5, 4), // bottom -y
    ];
    return Mesh(v, t, color);
  }

  /// Surface of revolution around the Y axis. [profile] is (radius, y) pairs
  /// from bottom to top; a bottom cap is added when the first radius > 0 and
  /// a top cap when the last radius > 0.
  static Mesh lathe({
    required List<(double, double)> profile,
    int segments = 12,
    required Color color,
  }) {
    final verts = <Vec3>[];
    final tris = <(int, int, int)>[];
    for (final (r, y) in profile) {
      for (var s = 0; s < segments; s++) {
        final a = 2 * math.pi * s / segments;
        verts.add(Vec3(r * math.cos(a), y, r * math.sin(a)));
      }
    }
    int at(int ring, int seg) => ring * segments + (seg % segments);
    for (var i = 0; i < profile.length - 1; i++) {
      for (var s = 0; s < segments; s++) {
        // Outward winding: (up, around) tangent order.
        tris.add((at(i, s), at(i + 1, s), at(i, s + 1)));
        tris.add((at(i, s + 1), at(i + 1, s), at(i + 1, s + 1)));
      }
    }
    if (profile.first.$1 > 0) {
      final center = verts.length;
      verts.add(Vec3(0, profile.first.$2, 0));
      for (var s = 0; s < segments; s++) {
        tris.add((center, at(0, s), at(0, s + 1))); // faces -y
      }
    }
    if (profile.last.$1 > 0) {
      final center = verts.length;
      verts.add(Vec3(0, profile.last.$2, 0));
      final top = profile.length - 1;
      for (var s = 0; s < segments; s++) {
        tris.add((center, at(top, s + 1), at(top, s))); // faces +y
      }
    }
    return Mesh(verts, tris, color);
  }

  /// Flat horizontal disc facing +Y (used for blob shadows).
  static Mesh disc({
    required Vec3 center,
    required double radius,
    int segments = 16,
    required Color color,
  }) {
    final verts = <Vec3>[center];
    final tris = <(int, int, int)>[];
    for (var s = 0; s < segments; s++) {
      final a = 2 * math.pi * s / segments;
      verts.add(center + Vec3(radius * math.cos(a), 0, radius * math.sin(a)));
    }
    for (var s = 0; s < segments; s++) {
      tris.add((0, 1 + (s + 1) % segments, 1 + s)); // faces +y
    }
    return Mesh(verts, tris, color);
  }
}
