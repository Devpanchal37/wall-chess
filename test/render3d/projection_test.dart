import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/board.dart';
import 'package:wall_chess/core/cell.dart';
import 'package:wall_chess/render3d/camera.dart';
import 'package:wall_chess/render3d/coords.dart';
import 'package:wall_chess/render3d/math/vec3.dart';

const size = Size(800, 1200);

Vec3 tileCenterOf(Cell c) {
  final w = worldOfCell(c);
  return Vec3(w.x, kTileTop, w.z);
}

void main() {
  test('all 81 tile centers project inside the viewport at default pose', () {
    final cam = OrbitCamera();
    for (var c = 0; c < kBoardSize; c++) {
      for (var r = 0; r < kBoardSize; r++) {
        final p = cam.project(tileCenterOf(Cell(c, r)), size);
        expect(p, isNotNull, reason: 'cell ($c,$r) behind camera');
        expect(p!.dx, inInclusiveRange(0, size.width), reason: 'cell ($c,$r)');
        expect(p.dy, inInclusiveRange(0, size.height), reason: 'cell ($c,$r)');
      }
    }
  });

  test('orientation: north is up, west is left (default pose)', () {
    final cam = OrbitCamera();
    final e1 = cam.project(tileCenterOf(Cell.parse('e1')), size)!;
    final e9 = cam.project(tileCenterOf(Cell.parse('e9')), size)!;
    final a5 = cam.project(tileCenterOf(Cell.parse('a5')), size)!;
    final i5 = cam.project(tileCenterOf(Cell.parse('i5')), size)!;
    expect(e9.dy, lessThan(e1.dy));
    expect(a5.dx, lessThan(i5.dx));
  });

  test('clamps: elevation 20-70, radius 9-20, azimuth wraps', () {
    final cam = OrbitCamera();
    cam.orbitBy(0, 100);
    expect(cam.elevationDeg, 70);
    cam.orbitBy(0, -300);
    expect(cam.elevationDeg, 20);
    cam.zoomBy(0.01);
    expect(cam.radius, 9);
    cam.zoomBy(100);
    expect(cam.radius, 20);
    cam.orbitBy(365, 0);
    expect(cam.azimuthDeg, inInclusiveRange(0, 360));
    cam.reset();
    expect(cam.azimuthDeg, 0);
    expect(cam.elevationDeg, 42);
    expect(cam.radius, 15);
  });

  test('ray round-trip: project then unproject hits the same world point', () {
    for (final pose in [(0.0, 0.0), (137.0, 15.0)]) {
      final cam = OrbitCamera()..orbitBy(pose.$1, pose.$2);
      for (final name in ['e1', 'e5', 'a1', 'i9']) {
        final world = tileCenterOf(Cell.parse(name));
        final screen = cam.project(world, size)!;
        final ray = cam.rayThrough(screen, size);
        // Intersect with plane y = kTileTop.
        final t = (kTileTop - ray.origin.y) / ray.dir.y;
        expect(t, greaterThan(0), reason: '$name pose $pose');
        final hit = ray.origin + ray.dir.scale(t);
        expect(
          (hit - world).length,
          lessThan(1e-6),
          reason: '$name pose $pose hit $hit vs $world',
        );
      }
    }
  });
}
