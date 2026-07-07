import '../core/game_state.dart';
import 'mesh/mesh.dart';
import 'mesh/meshes.dart';

/// One drawable unit: a mesh plus draw-ordering hints.
/// [sortBias] dominates depth sorting (board < shadows < everything else);
/// [doubleSided] skips backface culling (flat shadow discs).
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

/// GameState → display list. Pure function of the state; never mutates it.
/// Board layers get strictly decreasing biases (felt < base < tiles) so the
/// big base quad can never overpaint tiles that lie beyond its centroid.
List<SceneObject> buildScene(GameState s) => [
  for (final (mesh, label) in boardMeshes())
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
      shadowMesh(p.pawn, 0.34),
      sortBias: -1e8,
      doubleSided: true,
      label: 'shadow',
    ),
  for (final w in s.walls) SceneObject(wallMesh(w), label: 'wall'),
  for (final p in s.players)
    SceneObject(pawnMesh(p.id, p.pawn), label: 'pawn:${p.id.name}'),
];
