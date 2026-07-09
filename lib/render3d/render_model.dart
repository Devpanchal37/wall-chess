import '../core/cell.dart';
import '../core/game_state.dart';
import '../core/player.dart';
import '../core/wall.dart';
import '../ui/theme.dart';

/// The moving player's pawn is drawn interpolated from → to along an arc
/// instead of at its state position (docs/lld-renderer.md PawnHop).
class PawnHop {
  final PlayerId player;
  final Cell from;
  final Cell to;
  final double progress; // 0..1

  const PawnHop({
    required this.player,
    required this.from,
    required this.to,
    required this.progress,
  });
}

/// The named wall (already in state) is drawn growing out of its groove.
class WallRise {
  final Wall wall;
  final double progress; // 0..1

  const WallRise({required this.wall, required this.progress});
}

/// Everything the renderer needs for one frame beyond the raw GameState.
/// Pure data — built by the UI layer, consumed by buildSceneFrom.
class RenderModel {
  final GameState state;
  final List<Cell> highlights; // legal-move glow discs
  final (Wall, bool)? ghost; // candidate wall + is-legal
  final PawnHop? hop;
  final WallRise? rise;
  final GameTheme theme;

  const RenderModel({
    required this.state,
    this.highlights = const [],
    this.ghost,
    this.hop,
    this.rise,
    this.theme = GameTheme.wood,
  });
}
