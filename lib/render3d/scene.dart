import 'dart:math' as math;

import '../core/game_state.dart';
import '../core/player_state.dart';
import '../core/wall.dart';
import '../ui/theme.dart';
import 'coords.dart';
import 'math/vec3.dart';
import 'mesh/mesh.dart';
import 'mesh/meshes.dart';
import 'render_model.dart';

/// One drawable unit: a mesh plus draw-ordering hints.
/// [sortBias] dominates depth sorting (board < shadows < pieces < ghost);
/// [doubleSided] skips backface culling (flat discs).
class SceneObject {
  final Mesh mesh;
  final double sortBias;
  final bool doubleSided;
  final String label;

  const SceneObject(
    this.mesh, {
    this.sortBias = 0,
    this.doubleSided = false,
    required this.label,
  });
}

/// P2-compatible entry point: a bare state renders the static scene.
List<SceneObject> buildScene(GameState s) =>
    buildSceneFrom(RenderModel(state: s));

/// RenderModel → display list. Pure function; never mutates game data.
/// Board layers get strictly decreasing biases (felt < base < tiles) so the
/// big base quad can never overpaint tiles that lie beyond its centroid.
List<SceneObject> buildSceneFrom(RenderModel m) {
  final s = m.state;
  final theme = m.theme;
  return [
    for (final (mesh, label) in boardMeshes(theme))
      SceneObject(
        mesh,
        sortBias: switch (label) {
          'felt' => -3e9,
          'base' => -2e9,
          _ => -1e9, // tiles
        },
        label: label,
      ),
    for (final p in s.players)
      SceneObject(
        shadowMesh(p.pawn, 0.34, theme),
        sortBias: -1e8,
        doubleSided: true,
        label: 'shadow',
      ),
    for (final c in m.highlights)
      SceneObject(
        Mesh.disc(
          center: worldOfCell(c) + const Vec3(0, kTileTop + 0.006, 0),
          radius: 0.38,
          color: theme.highlight,
        ),
        sortBias: -9e7,
        doubleSided: true,
        label: 'highlight',
      ),
    for (final w in s.walls)
      SceneObject(_wallMeshFor(w, m.rise, theme), label: 'wall'),
    for (final p in s.players)
      SceneObject(_pawnMeshFor(p, m.hop, theme), label: 'pawn:${p.id.name}'),
    if (m.ghost != null)
      SceneObject(
        wallMesh(
          m.ghost!.$1,
          theme,
        ).withColor(m.ghost!.$2 ? theme.ghostOk : theme.ghostBad),
        sortBias: 1e9,
        label: 'ghost',
      ),
  ];
}

Mesh _wallMeshFor(Wall w, WallRise? rise, GameTheme theme) {
  var mesh = wallMesh(w, theme);
  if (rise != null && rise.wall == w) {
    final t = rise.progress.clamp(0.02, 1.0);
    mesh = mesh.mapVerts((v) => Vec3(v.x, v.y * t, v.z));
  }
  return mesh;
}

Mesh _pawnMeshFor(PlayerState p, PawnHop? hop, GameTheme theme) {
  if (hop == null || hop.player != p.id) return pawnMesh(p.id, p.pawn, theme);
  final t = hop.progress.clamp(0.0, 1.0);
  final a = worldOfCell(hop.from);
  final b = worldOfCell(hop.to);
  final base = Vec3(
    a.x + (b.x - a.x) * t,
    kTileTop + 0.45 * math.sin(math.pi * t), // arc (lld-renderer PawnHop)
    a.z + (b.z - a.z) * t,
  );
  var mesh = pawnMeshAt(p.id, base, theme);
  if (t > 0.85) {
    // landing squash, recovering by t=1
    final sy = 1 - 0.15 * math.sin(math.pi * (t - 0.85) / 0.15);
    mesh = mesh.mapVerts((v) => Vec3(v.x, base.y + (v.y - base.y) * sy, v.z));
  }
  return mesh;
}
