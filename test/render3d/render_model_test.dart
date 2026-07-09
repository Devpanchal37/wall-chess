import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/cell.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/core/wall.dart';
import 'package:wall_chess/render3d/camera.dart';
import 'package:wall_chess/render3d/coords.dart';
import 'package:wall_chess/render3d/render_model.dart';
import 'package:wall_chess/render3d/scene.dart';
import 'package:wall_chess/render3d/scene_painter.dart';
import 'package:wall_chess/ui/theme.dart';

import '../core/support/fixtures.dart';

void main() {
  test('highlights become one glow disc per cell at the right position', () {
    final m = RenderModel(
      state: stateWith(),
      highlights: [Cell.parse('d1'), Cell.parse('e2'), Cell.parse('f1')],
    );
    final objs = buildSceneFrom(m);
    final hl = objs.where((o) => o.label == 'highlight').toList();
    expect(hl.length, 3);
    final e2 = worldOfCell(Cell.parse('e2'));
    expect(
      hl.any(
        (o) =>
            (o.mesh.centroid.x - e2.x).abs() < 1e-6 &&
            (o.mesh.centroid.z - e2.z).abs() < 1e-6,
      ),
      isTrue,
    );
    expect(hl.first.mesh.color, GameTheme.wood.highlight);
  });

  test('ghost wall: color by validity, drawn last', () {
    final ok = buildSceneFrom(
      RenderModel(state: stateWith(), ghost: (Wall.parse('e4h'), true)),
    );
    final bad = buildSceneFrom(
      RenderModel(state: stateWith(), ghost: (Wall.parse('e4h'), false)),
    );
    expect(
      ok.singleWhere((o) => o.label == 'ghost').mesh.color,
      GameTheme.wood.ghostOk,
    );
    expect(
      bad.singleWhere((o) => o.label == 'ghost').mesh.color,
      GameTheme.wood.ghostBad,
    );
    final sorted = sortedByDepth(ok, OrbitCamera());
    expect(sorted.last.label, 'ghost');
  });

  test('hop draws the moving pawn midway and airborne at progress 0.5', () {
    final standing = buildSceneFrom(
      RenderModel(state: stateWith(pawns: {PlayerId.p1: 'e2'})),
    );
    final hopping = buildSceneFrom(
      RenderModel(
        state: stateWith(pawns: {PlayerId.p1: 'e2'}),
        hop: PawnHop(
          player: PlayerId.p1,
          from: Cell.parse('e1'),
          to: Cell.parse('e2'),
          progress: 0.5,
        ),
      ),
    );
    Iterable<dynamic> pawns(List<SceneObject> objs) =>
        objs.where((o) => o.label == 'pawn:p1');
    expect(pawns(hopping).length, 1, reason: 'hop replaces, not duplicates');
    final still = pawns(standing).single.mesh.centroid;
    final air = pawns(hopping).single.mesh.centroid;
    final zFrom = worldOfCell(Cell.parse('e1')).z;
    final zTo = worldOfCell(Cell.parse('e2')).z;
    expect(air.z, closeTo((zFrom + zTo) / 2, 1e-6));
    expect(air.y, greaterThan(still.y + 0.3), reason: 'arc peak at t=0.5');
    // total pawn count unchanged
    expect(hopping.where((o) => o.label.startsWith('pawn')).length, 2);
  });

  test('rise scales the placed wall vertically', () {
    final m = RenderModel(
      state: stateWith(walls: ['e4h']),
      rise: WallRise(wall: Wall.parse('e4h'), progress: 0.5),
    );
    final wall = buildSceneFrom(m).singleWhere((o) => o.label == 'wall').mesh;
    final maxY = wall.verts.map((v) => v.y).reduce((a, b) => a > b ? a : b);
    expect(maxY, closeTo(0.45, 0.05));
  });

  test('plain buildScene still produces the P2 scene (regression)', () {
    final objs = buildScene(stateWith(walls: ['e4h', 'c6v']));
    expect(objs.where((o) => o.label == 'tile').length, 81);
    expect(objs.where((o) => o.label == 'wall').length, 2);
    expect(objs.where((o) => o.label == 'highlight'), isEmpty);
    expect(objs.where((o) => o.label == 'ghost'), isEmpty);
  });
}
