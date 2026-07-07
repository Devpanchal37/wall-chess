import 'applied_move.dart';
import 'apply_result.dart';
import 'board.dart';
import 'game_config.dart';
import 'game_state.dart';
import 'move.dart';
import 'move_validator.dart';
import 'player.dart';
import 'player_state.dart';
import 'reject_reason.dart';
import 'wall.dart';

/// Rule enforcement and state transitions. All methods are pure/static.
class GameEngine {
  /// R-1..R-4: fresh game.
  static GameState newGame(GameConfig config) {
    assert(config.seatOrder.contains(config.startingPlayer));
    return GameState(
      config: config,
      players: [
        for (final id in config.seatOrder)
          PlayerState(
            id: id,
            pawn: GameState.startOf(id),
            wallsLeft: config.wallsPerPlayer,
          ),
      ],
      walls: const {},
      toMove: config.startingPlayer,
      winner: null,
      history: const [],
    );
  }

  /// R-5..R-14: applies [m] for the player to move, or explains the refusal.
  /// Never mutates [s].
  static ApplyResult tryApply(GameState s, Move m) {
    if (s.winner != null) return const Rejected(RejectReason.gameOver); // R-14
    final mover = s.toMove;
    switch (m) {
      case PawnMove(:final to):
        if (!MoveValidator.legalPawnDestinations(s, mover).contains(to)) {
          return const Rejected(RejectReason.notALegalDestination);
        }
        final won = GameState.goalOf(mover).isGoal(to); // R-14
        return Applied(
          GameState(
            config: s.config,
            players: [
              for (final p in s.players)
                p.id == mover ? p.copyWith(pawn: to) : p,
            ],
            walls: s.walls,
            toMove: won ? mover : _nextSeat(s, mover),
            winner: won ? mover : null,
            history: [...s.history, AppliedMove(mover, m)],
          ),
        );
      case WallMove(:final wall):
        final reason = MoveValidator.checkWall(s, mover, wall);
        if (reason != null) return Rejected(reason);
        return Applied(
          GameState(
            config: s.config,
            players: [
              for (final p in s.players)
                p.id == mover ? p.copyWith(wallsLeft: p.wallsLeft - 1) : p,
            ],
            walls: {...s.walls, wall},
            toMove: _nextSeat(s, mover),
            winner: null,
            history: [...s.history, AppliedMove(mover, m)],
          ),
        );
    }
  }

  /// Every legal move for the player to move (empty once the game is over).
  static List<Move> allLegalMoves(GameState s) {
    if (s.winner != null) return const [];
    final mover = s.toMove;
    final moves = <Move>[
      for (final c in MoveValidator.legalPawnDestinations(s, mover))
        PawnMove(c),
    ];
    if (s.playerById(mover).wallsLeft > 0) {
      for (var x = 0; x <= kAnchorMax; x++) {
        for (var y = 0; y <= kAnchorMax; y++) {
          for (final o in WallOrientation.values) {
            final w = Wall(x, y, o);
            if (MoveValidator.checkWall(s, mover, w) == null) {
              moves.add(WallMove(w));
            }
          }
        }
      }
    }
    return moves;
  }

  /// R-16 (engine part): state as it was before the last applied move.
  /// No-op when the history is empty. Undo policy (how many times to call
  /// this) lives in the UI layer.
  static GameState undoOne(GameState s) {
    if (s.history.isEmpty) return s;
    var state = newGame(s.config);
    for (final am in s.history.sublist(0, s.history.length - 1)) {
      // History was produced by tryApply, so replay cannot be rejected.
      state = (tryApply(state, am.move) as Applied).state;
    }
    return state;
  }

  static PlayerId _nextSeat(GameState s, PlayerId cur) {
    final order = s.config.seatOrder;
    return order[(order.indexOf(cur) + 1) % order.length]; // R-4
  }
}
