import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../ui/theme.dart';
import 'camera.dart';
import 'scene.dart';

/// Painter's-algorithm draw order: farthest object first. [SceneObject.sortBias]
/// dominates (board −1e9, shadows −1e8) so the static base never occludes.
List<SceneObject> sortedByDepth(List<SceneObject> objs, OrbitCamera cam) {
  final keyed = [
    for (final o in objs) (o, cam.viewDepth(o.mesh.centroid) - o.sortBias),
  ];
  keyed.sort((a, b) => b.$2.compareTo(a.$2)); // descending: far → near
  return [for (final k in keyed) k.$1];
}

/// Software 3D pipeline (docs/lld-renderer.md frame pipeline): backface cull →
/// project → flat Lambert shade → one drawVertices call per object.
class ScenePainter extends CustomPainter {
  final List<SceneObject> objects;
  final OrbitCamera camera;
  final GameTheme theme;

  ScenePainter({
    required this.objects,
    required this.camera,
    this.theme = GameTheme.wood,
  }) : super(repaint: camera);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, [
          theme.bgTop,
          theme.bgBottom,
        ]),
    );

    final eye = camera.eye;
    for (final obj in sortedByDepth(objects, camera)) {
      final mesh = obj.mesh;
      final screen = [for (final v in mesh.verts) camera.project(v, size)];
      final positions = <double>[];
      final colors = <int>[];
      for (final (ia, ib, ic) in mesh.tris) {
        final a = mesh.verts[ia], b = mesh.verts[ib], c = mesh.verts[ic];
        final n = (b - a).cross(c - a);
        if (!obj.doubleSided && n.dot(eye - a) <= 0) continue; // backface
        final pa = screen[ia], pb = screen[ib], pc = screen[ic];
        if (pa == null || pb == null || pc == null) continue;
        final lambert =
            (Shading.ambient +
                    Shading.diffuse *
                        math.max(0.0, n.normalized.dot(Shading.lightDir)))
                .clamp(0.0, 1.0);
        final argb = mesh.color.toARGB32();
        final shaded =
            (argb & 0xFF000000) |
            (((argb >> 16 & 0xFF) * lambert).round() << 16) |
            (((argb >> 8 & 0xFF) * lambert).round() << 8) |
            ((argb & 0xFF) * lambert).round();
        positions.addAll([pa.dx, pa.dy, pb.dx, pb.dy, pc.dx, pc.dy]);
        colors.addAll([shaded, shaded, shaded]);
      }
      if (positions.isEmpty) continue;
      canvas.drawVertices(
        ui.Vertices.raw(
          ui.VertexMode.triangles,
          Float32List.fromList(positions),
          colors: Int32List.fromList(colors),
        ),
        BlendMode.srcOver,
        Paint(),
      );
    }
  }

  @override
  bool shouldRepaint(covariant ScenePainter old) =>
      old.objects != objects || old.camera != camera || old.theme != theme;
}
