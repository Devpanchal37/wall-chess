import 'package:flutter/foundation.dart';

import '../../core/applied_move.dart';
import '../../core/apply_result.dart';
import '../../core/cell.dart';
import '../../core/game_engine.dart';
import '../../core/game_state.dart';
import '../../core/move.dart';
import '../../core/move_validator.dart';
import '../../core/wall.dart';
import '../../persistence/save_game_store.dart';

enum SessionPhase { moveIdle, moveSelecting, wallGhost, gameOver }

/// Single writer of game state (docs/architecture-hld.md): translates UI
/// intents into engine calls, owns the interaction phase, applies the R-16
/// pass-and-play undo policy, and auto-saves after every state change (R-17).
class GameSessionController extends ChangeNotifier {
  GameSessionController({required GameState initial, this.store})
    : _state = initial {
    _phase = initial.winner != null
        ? SessionPhase.gameOver
        : SessionPhase.moveIdle;
  }

  final SaveGameStore? store;

  GameState _state;
  SessionPhase _phase = SessionPhase.moveIdle;
  List<Cell> _legalDests = const [];
  (Wall, bool)? _ghost;
  AppliedMove? _lastApplied;
  Cell? _lastPawnFrom; // origin of the last applied pawn move (for the hop)
  int _animSeq = 0;

  GameState get state => _state;
  SessionPhase get phase => _phase;
  List<Cell> get legalDests => _legalDests;
  (Wall, bool)? get ghost => _ghost;
  AppliedMove? get lastApplied => _lastApplied;
  Cell? get lastPawnFrom => _lastPawnFrom;
  int get animSeq => _animSeq;
  bool get canUndo => _state.history.isNotEmpty;

  void tapCell(Cell c) {
    switch (_phase) {
      case SessionPhase.moveIdle:
        if (_state.playerById(_state.toMove).pawn == c) {
          _legalDests = MoveValidator.legalPawnDestinations(
            _state,
            _state.toMove,
          );
          _phase = SessionPhase.moveSelecting;
          notifyListeners();
        }
      case SessionPhase.moveSelecting:
        if (_legalDests.contains(c)) {
          _apply(PawnMove(c));
        } else {
          _legalDests = const [];
          _phase = SessionPhase.moveIdle;
          notifyListeners();
        }
      case SessionPhase.wallGhost:
      case SessionPhase.gameOver:
        break; // board taps are meaningless here
    }
  }

  void enterWallMode() {
    if (_phase == SessionPhase.gameOver) return;
    _legalDests = const [];
    _phase = SessionPhase.wallGhost;
    _setGhost(const Wall(3, 3, WallOrientation.horizontal)); // board center
  }

  void moveGhost(Wall w) {
    if (_phase != SessionPhase.wallGhost) return;
    _setGhost(w);
  }

  void exitWallMode() {
    if (_phase != SessionPhase.wallGhost) return;
    _ghost = null;
    _phase = SessionPhase.moveIdle;
    notifyListeners();
  }

  /// True when the ghost was legal and got placed (two-step confirm, UX spec).
  bool confirmGhost() {
    final g = _ghost;
    if (_phase != SessionPhase.wallGhost || g == null || !g.$2) return false;
    _apply(WallMove(g.$1));
    return true;
  }

  void undo() {
    if (_state.history.isEmpty) return;
    _state = GameEngine.undoOne(_state);
    _legalDests = const [];
    _ghost = null;
    _phase = _state.winner != null
        ? SessionPhase.gameOver
        : SessionPhase.moveIdle;
    store?.save(_state);
    notifyListeners();
  }

  void rematch() {
    _state = GameEngine.newGame(_state.config);
    _legalDests = const [];
    _ghost = null;
    _lastApplied = null;
    _animSeq = 0;
    _phase = SessionPhase.moveIdle;
    store?.save(_state);
    notifyListeners();
  }

  void _setGhost(Wall w) {
    _ghost = (w, MoveValidator.checkWall(_state, _state.toMove, w) == null);
    notifyListeners();
  }

  void _apply(Move m) {
    final mover = _state.toMove;
    final result = GameEngine.tryApply(_state, m);
    if (result is! Applied) return; // UI paths only offer legal moves
    _lastPawnFrom = m is PawnMove ? _state.playerById(mover).pawn : null;
    _state = result.state;
    _lastApplied = _state.history.last;
    _animSeq++;
    _legalDests = const [];
    _ghost = null;
    _phase = _state.winner != null
        ? SessionPhase.gameOver
        : SessionPhase.moveIdle;
    store?.save(_state);
    notifyListeners();
  }
}
