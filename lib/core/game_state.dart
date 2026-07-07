import 'applied_move.dart';
import 'cell.dart';
import 'game_config.dart';
import 'player.dart';
import 'player_state.dart';
import 'wall.dart';

/// Immutable snapshot of a game. Produced only by GameEngine; collections are
/// wrapped unmodifiable at construction.
class GameState {
  final GameConfig config;
  final List<PlayerState> players; // in seat (turn) order
  final Set<Wall> walls;
  final PlayerId toMove;
  final PlayerId? winner;
  final List<AppliedMove> history;

  GameState({
    required this.config,
    required List<PlayerState> players,
    required Set<Wall> walls,
    required this.toMove,
    required this.winner,
    required List<AppliedMove> history,
  }) : players = List.unmodifiable(players),
       walls = Set.unmodifiable(walls),
       history = List.unmodifiable(history);

  PlayerState playerById(PlayerId id) => players.firstWhere((p) => p.id == id);

  PlayerId? pawnAt(Cell c) {
    for (final p in players) {
      if (p.pawn == c) return p.id;
    }
    return null;
  }

  bool cellOccupied(Cell c) => pawnAt(c) != null;

  /// R-2: which edge each player must reach.
  static GoalEdge goalOf(PlayerId id) => switch (id) {
    PlayerId.p1 => GoalEdge.north,
    PlayerId.p2 => GoalEdge.south,
    PlayerId.p3 => GoalEdge.east,
    PlayerId.p4 => GoalEdge.west,
  };

  /// R-1: starting cells.
  static Cell startOf(PlayerId id) => switch (id) {
    PlayerId.p1 => const Cell(4, 0), // e1
    PlayerId.p2 => const Cell(4, 8), // e9
    PlayerId.p3 => const Cell(0, 4), // a5
    PlayerId.p4 => const Cell(8, 4), // i5
  };
}
