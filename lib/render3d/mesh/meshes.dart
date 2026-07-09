import 'dart:ui';

import '../../core/board.dart';
import '../../core/cell.dart';
import '../../core/player.dart';
import '../../core/wall.dart';
import '../../ui/theme.dart';
import '../coords.dart';
import '../math/vec3.dart';
import 'mesh.dart';

/// Static board geometry: felt mat, board frame, 81 checker-tinted tiles.
List<(Mesh, String)> boardMeshes(GameTheme theme) => [
  (
    Mesh.box(
      center: const Vec3(0, -0.65, 0),
      size: const Vec3(10.4, 0.3, 10.4),
      color: theme.felt,
    ),
    'felt',
  ),
  (
    Mesh.box(
      center: const Vec3(0, -0.25, 0),
      size: const Vec3(9.6, 0.5, 9.6),
      color: theme.boardBase,
    ),
    'base',
  ),
  for (var c = 0; c < kBoardSize; c++)
    for (var r = 0; r < kBoardSize; r++)
      (
        Mesh.box(
          center: worldOfCell(Cell(c, r)) + const Vec3(0, kTileTop / 2, 0),
          size: const Vec3(0.88, kTileTop, 0.88),
          color: (c + r).isEven ? theme.tileLight : theme.tileDark,
        ),
        'tile',
      ),
];

/// Wall block standing in its groove (docs/lld-renderer.md mesh table).
Mesh wallMesh(Wall w, GameTheme theme) {
  final size = w.o == WallOrientation.horizontal
      ? const Vec3(1.9, 0.9, 0.22)
      : const Vec3(0.22, 0.9, 1.9);
  return Mesh.box(
    center: worldOfAnchor(w.x, w.y) + const Vec3(0, 0.45, 0),
    size: size,
    color: theme.wall,
  );
}

Color pawnColorOf(PlayerId id, GameTheme theme) => switch (id) {
  PlayerId.p1 => theme.pawnRed,
  PlayerId.p2 => theme.pawnIvory,
  PlayerId.p3 => theme.pawnBlue,
  PlayerId.p4 => theme.pawnGreen,
};

/// Low-poly lathed pawn standing on its tile.
Mesh pawnMesh(PlayerId id, Cell at, GameTheme theme) =>
    pawnMeshAt(id, worldOfCell(at) + const Vec3(0, kTileTop, 0), theme);

/// Pawn with its base at an arbitrary world position (used for hop frames).
Mesh pawnMeshAt(PlayerId id, Vec3 base, GameTheme theme) => Mesh.lathe(
  profile: const [
    (0.30, 0.0),
    (0.32, 0.05),
    (0.24, 0.12),
    (0.14, 0.38),
    (0.19, 0.52),
    (0.23, 0.58),
    (0.11, 0.66),
    (0.15, 0.78),
    (0.10, 0.90),
    (0.0, 0.98),
  ],
  color: pawnColorOf(id, theme),
).translated(base);

/// Soft blob shadow under a pawn.
Mesh shadowMesh(Cell at, double radius, GameTheme theme) => Mesh.disc(
  center: worldOfCell(at) + const Vec3(0, kTileTop + 0.005, 0),
  radius: radius,
  color: theme.shadow,
);
