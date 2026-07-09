import 'package:flutter/foundation.dart';

import '../../ai/ai_level.dart';
import '../../ai/ai_service.dart';
import '../../core/applied_move.dart';
import '../../core/apply_result.dart';
import '../../core/cell.dart';
import '../../core/game_engine.dart';
import '../../core/game_state.dart';
import '../../core/move.dart';
import '../../core/move_validator.dart';
import '../../core/player.dart';
import '../../core/wall.dart';
import '../../persistence/save_game_store.dart';

enum SessionPhase { moveIdle, moveSelecting, wallGhost, gameOver }

/// Supplies the AI's move for a state. Injected in tests; defaults to the
/// isolate-backed [AiService].
typedef AiMoveProvider =
    Future<AiMoveResult> Function(
      GameState state,
      AiLevel level, {
      int seed,
      int timeBudgetMs,
    });

/// Single writer of game state (docs/architecture-hld.md): translates UI
/// intents into engine calls, owns the interaction phase, applies the R-16
/// undo policy, auto-saves after every change (R-17), and — in vs-AI mode —
/// drives the AI's turn off the UI thread.
class GameSessionController extends ChangeNotifier {
  GameSessionController({required GameState initial, SaveGameStore? store})
    : this._(initial: initial, store: store);

  GameSessionController.vsAi({
    required GameState initial,
    required AiLevel aiLevel,
    required PlayerId aiSeat,
    SaveGameStore? store,
    int seed = 0,
    AiMoveProvider? aiMoveProvider,
  }) : this._(
         initial: initial,
         store: store,
         isVsAi: true,
         aiLevel: aiLevel,
         aiSeat: aiSeat,
         seed: seed,
         aiMoveProvider: aiMoveProvider,
       );

  GameSessionController._({
    required GameState initial,
    this.store,
    this.isVsAi = false,
    this.aiLevel = AiLevel.medium,
    this.aiSeat,
    this.seed = 0,
    AiMoveProvider? aiMoveProvider,
  }) : _state = initial,
       _ownedService = (isVsAi && aiMoveProvider == null) ? AiService() : null {
    // Only wire a provider in vs-AI mode; pass-and-play never reads it.
    if (aiMoveProvider != null) {
      _aiMoveProvider = aiMoveProvider;
    } else if (_ownedService != null) {
      _aiMoveProvider = _ownedService.request;
    }
    _phase = initial.winner != null
        ? SessionPhase.gameOver
        : SessionPhase.moveIdle;
    _maybeTriggerAi();
  }

  final SaveGameStore? store;
  final bool isVsAi;
  final AiLevel aiLevel;
  final PlayerId? aiSeat;
  final int seed;
  final AiService? _ownedService;
  late final AiMoveProvider _aiMoveProvider;

  GameState _state;
  SessionPhase _phase = SessionPhase.moveIdle;
  List<Cell> _legalDests = const [];
  (Wall, bool)? _ghost;
  AppliedMove? _lastApplied;
  Cell? _lastPawnFrom; // origin of the last applied pawn move (for the hop)
  int _animSeq = 0;
  bool _thinking = false;

  GameState get state => _state;
  SessionPhase get phase => _phase;
  List<Cell> get legalDests => _legalDests;
  (Wall, bool)? get ghost => _ghost;
  AppliedMove? get lastApplied => _lastApplied;
  Cell? get lastPawnFrom => _lastPawnFrom;
  int get animSeq => _animSeq;
  bool get thinking => _thinking;
  bool get canUndo => _state.history.isNotEmpty && !_thinking;

  void tapCell(Cell c) {
    if (_thinking) return;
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
    if (_thinking || _phase == SessionPhase.gameOver) return;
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
    if (_thinking || _phase != SessionPhase.wallGhost || g == null || !g.$2) {
      return false;
    }
    _apply(WallMove(g.$1));
    return true;
  }

  void undo() {
    if (_thinking || _state.history.isEmpty) return;
    var next = GameEngine.undoOne(_state);
    // R-16 vs-AI: revert a full round — keep undoing through the AI's reply
    // until it is the human's turn again (or the game is back to the start).
    if (isVsAi) {
      while (next.history.isNotEmpty && next.toMove == aiSeat) {
        next = GameEngine.undoOne(next);
      }
    }
    _state = next;
    _legalDests = const [];
    _ghost = null;
    _phase = _state.winner != null
        ? SessionPhase.gameOver
        : SessionPhase.moveIdle;
    store?.save(_state);
    notifyListeners();
    _maybeTriggerAi(); // resume AI-first games undone to the very start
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
    _maybeTriggerAi();
  }

  @override
  void dispose() {
    _ownedService?.dispose();
    super.dispose();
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
    _maybeTriggerAi();
  }

  void _maybeTriggerAi() {
    if (!isVsAi || _thinking) return;
    if (_state.winner != null || _state.toMove != aiSeat) return;
    _runAiTurn();
  }

  Future<void> _runAiTurn() async {
    _thinking = true;
    notifyListeners();
    try {
      final result = await _aiMoveProvider(
        _state,
        aiLevel,
        seed: seed + _state.history.length,
      );
      final applied = GameEngine.tryApply(_state, result.move);
      if (applied is Applied) {
        _lastPawnFrom = result.move is PawnMove
            ? _state.playerById(aiSeat!).pawn
            : null;
        _state = applied.state;
        _lastApplied = _state.history.last;
        _animSeq++;
        _phase = _state.winner != null
            ? SessionPhase.gameOver
            : SessionPhase.moveIdle;
        store?.save(_state);
      }
    } finally {
      _thinking = false;
      notifyListeners();
    }
  }
}
