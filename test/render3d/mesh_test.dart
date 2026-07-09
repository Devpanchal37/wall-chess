import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/apply_result.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/game_state.dart';
import 'package:wall_chess/core/notation.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/core/wall.dart';
import 'package:wall_chess/render3d/math/vec3.dart';
import 'package:wall_chess/render3d/mesh/mesh.dart';
import 'package:wall_chess/render3d/mesh/meshes.dart';
import 'package:wall_chess/render3d/scene.dart';
import 'package:wall_chess/ui/theme.dart';

/// Signed volume via divergence theorem: positive iff triangles wind outward.
double signedVolume(Mesh m) {
  var v = 0.0;
  for (final (ia, ib, ic) in m.tris) {
    final a = m.verts[ia], b = m.verts[ib], c = m.verts[ic];
    v += a.dot(b.cross(c)) / 6.0;
  }
  return v;
}

GameState demoState() {
  var s = GameEngine.newGame(const GameConfig(playerCount: 2));
  for (final t in ['e4h', 'c6v']) {
    s = (GameEngine.tryApply(s, Notation.parseMove(t)) as Applied).state;
  }
  return s;
}

void main() {
  test('box: 8 verts, 12 tris, outward winding (positive volume)', () {
    final b = Mesh.box(
      center: const Vec3(1, 2, 3),
      size: const Vec3(2, 4, 6),
      color: GameTheme.wood.wall,
    );
    expect(b.verts.length, 8);
    expect(b.tris.length, 12);
    expect(signedVolume(b), closeTo(2 * 4 * 6, 1e-9));
  });

  test('lathe: closed solid with outward winding and finite verts', () {
    final p = Mesh.lathe(
      profile: const [
        (0.3, 0.0),
        (0.2, 0.3),
        (0.25, 0.5),
        (0.1, 0.7),
        (0.0, 0.9),
      ],
      color: GameTheme.wood.pawnRed,
    );
    expect(p.tris.length, greaterThan(80));
    for (final v in p.verts) {
      expect(v.x.isFinite && v.y.isFinite && v.z.isFinite, isTrue);
    }
    expect(signedVolume(p), greaterThan(0));
  });

  test('wall mesh extent follows orientation', () {
    double extent(Mesh m, Vec3 Function(Vec3) axis) {
      final vals = m.verts.map((v) => axis(v).x + axis(v).y + axis(v).z);
      return vals.reduce((a, b) => a > b ? a : b) -
          vals.reduce((a, b) => a < b ? a : b);
    }

    final h = wallMesh(Wall.parse('e4h'), GameTheme.wood);
    final v = wallMesh(Wall.parse('e4v'), GameTheme.wood);
    expect(
      extent(h, (p) => Vec3(p.x, 0, 0)),
      greaterThan(extent(h, (p) => Vec3(0, 0, p.z))),
    );
    expect(
      extent(v, (p) => Vec3(0, 0, p.z)),
      greaterThan(extent(v, (p) => Vec3(p.x, 0, 0))),
    );
  });

  test('pawn colors by seat', () {
    expect(pawnColorOf(PlayerId.p1, GameTheme.wood), GameTheme.wood.pawnRed);
    expect(pawnColorOf(PlayerId.p2, GameTheme.wood), GameTheme.wood.pawnIvory);
    expect(pawnColorOf(PlayerId.p3, GameTheme.wood), GameTheme.wood.pawnBlue);
    expect(pawnColorOf(PlayerId.p4, GameTheme.wood), GameTheme.wood.pawnGreen);
  });

  test('buildScene: felt+base+81 tiles+2 walls+2 pawns+2 shadows', () {
    final objs = buildScene(demoState());
    int count(String prefix) =>
        objs.where((o) => o.label.startsWith(prefix)).length;
    expect(count('felt'), 1);
    expect(count('base'), 1);
    expect(count('tile'), 81);
    expect(count('wall'), 2);
    expect(count('pawn'), 2);
    expect(count('shadow'), 2);
    expect(objs.length, 89);
    // board + shadows draw first via strongly negative sort bias
    expect(objs.where((o) => o.sortBias < 0).length, 85);
  });
}
