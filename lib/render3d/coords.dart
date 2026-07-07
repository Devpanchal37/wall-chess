import '../core/cell.dart';
import 'math/vec3.dart';

/// World-space mapping (docs/lld-renderer.md): board on the XZ plane, Y up,
/// centered at the origin. Cell (c,r) center → ((c-4)·S, 0, -(r-4)·S).
const double kCellSize = 1.0;

/// Y of the walkable tile surface (base top 0 + tile height).
const double kTileTop = 0.12;

Vec3 worldOfCell(Cell c) =>
    Vec3((c.c - 4) * kCellSize, 0, -(c.r - 4) * kCellSize);

Vec3 worldOfAnchor(int x, int y) =>
    Vec3((x - 3.5) * kCellSize, 0, -(y - 3.5) * kCellSize);
