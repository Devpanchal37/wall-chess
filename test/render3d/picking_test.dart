import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/board.dart';
import 'package:wall_chess/core/cell.dart';
import 'package:wall_chess/core/wall.dart';
import 'package:wall_chess/render3d/camera.dart';
import 'package:wall_chess/render3d/coords.dart';
import 'package:wall_chess/render3d/math/vec3.dart';
import 'package:wall_chess/render3d/picking.dart';

const size = Size(800, 1200);

void main() {
  test('pickCell round-trips all 81 cells at two poses', () {
    for (final pose in [(0.0, 0.0), (137.0, 15.0)]) {
      final cam = OrbitCamera()..orbitBy(pose.$1, pose.$2);
      for (var c = 0; c < kBoardSize; c++) {
        for (var r = 0; r < kBoardSize; r++) {
          final cell = Cell(c, r);
          final w = worldOfCell(cell);
          final screen = cam.project(Vec3(w.x, kTileTop, w.z), size)!;
          expect(
            Picking.pickCell(cam, screen, size),
            cell,
            reason: 'cell $cell pose $pose',
          );
        }
      }
    }
  });

  test('pickWall snaps to nearest groove and orientation', () {
    final cam = OrbitCamera();
    // Anchor (2,3) world = (-1.5, 0, 0.5). Offset 0.3 along the H groove.
    final hPoint = cam.project(const Vec3(-1.2, kTileTop, 0.5), size)!;
    expect(Picking.pickWall(cam, hPoint, size), Wall.parse('c4h'));
    // Offset 0.3 along the V groove (wy = 3.3).
    final vPoint = cam.project(const Vec3(-1.5, kTileTop, 0.2), size)!;
    expect(Picking.pickWall(cam, vPoint, size), Wall.parse('c4v'));
  });

  test('hysteresis: near-tie keeps the previous orientation', () {
    final cam = OrbitCamera();
    // dH = 0.10, dV = 0.15 → naturally horizontal, but the 0.05 gap is
    // inside the 0.15 hysteresis band.
    final p = cam.project(const Vec3(-1.35, kTileTop, 0.4), size)!;
    expect(Picking.pickWall(cam, p, size)!.o, WallOrientation.horizontal);
    expect(
      Picking.pickWall(cam, p, size, previous: WallOrientation.vertical)!.o,
      WallOrientation.vertical,
    );
  });

  test('far-off-board taps return null', () {
    final cam = OrbitCamera();
    expect(Picking.pickCell(cam, const Offset(2, 2), size), isNull);
    expect(Picking.pickWall(cam, const Offset(2, 2), size), isNull);
  });
}
