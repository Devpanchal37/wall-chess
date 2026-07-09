import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/render3d/camera.dart';
import 'package:wall_chess/render3d/math/vec3.dart';
import 'package:wall_chess/render3d/mesh/mesh.dart';
import 'package:wall_chess/render3d/scene.dart';
import 'package:wall_chess/render3d/scene_painter.dart';
import 'package:wall_chess/ui/theme.dart';

SceneObject triAt(double x, double z, String label, {double bias = 0}) =>
    SceneObject(
      Mesh(
        [Vec3(x, 0.5, z), Vec3(x + 1, 0.5, z), Vec3(x, 1.5, z)],
        const [(0, 1, 2)],
        GameTheme.wood.wall,
      ),
      sortBias: bias,
      label: label,
    );

void main() {
  test('nearer object is drawn last from all 8 azimuths', () {
    for (var az = 0; az < 360; az += 45) {
      final cam = OrbitCamera()..orbitBy(az.toDouble(), 0);
      final a = triAt(0, 2, 'a');
      final b = triAt(0, -2, 'b');
      final sorted = sortedByDepth([a, b], cam);
      final distA = (a.mesh.centroid - cam.eye).length;
      final distB = (b.mesh.centroid - cam.eye).length;
      final nearest = distA < distB ? 'a' : 'b';
      expect(sorted.last.label, nearest, reason: 'azimuth $az');
      expect(sorted.length, 2);
    }
  });

  test('sortBias dominates: board always first regardless of pose', () {
    for (var az = 0; az < 360; az += 45) {
      final cam = OrbitCamera()..orbitBy(az.toDouble(), 10);
      final objs = [
        triAt(0, 2, 'a'),
        triAt(3, 3, 'board', bias: -1e9),
        triAt(0, -2, 'b'),
        triAt(-3, 1, 'shadow', bias: -1e8),
      ];
      final sorted = sortedByDepth(objs, cam);
      expect(sorted.first.label, 'board', reason: 'azimuth $az');
      expect(sorted[1].label, 'shadow', reason: 'azimuth $az');
    }
  });
}
