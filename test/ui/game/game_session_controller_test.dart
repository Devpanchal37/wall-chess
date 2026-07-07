import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/cell.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/game_state.dart';
import 'package:wall_chess/core/move_validator.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/core/wall.dart';
import 'package:wall_chess/persistence/save_game_store.dart';
import 'package:wall_chess/ui/game/game_session_controller.dart';

import '../../core/support/fixtures.dart';

class CountingStore extends SaveGameStore {
  int saves = 0;
  GameState? lastSaved;

  @override
  Future<void> save(GameState s) async {
    saves++;
    lastSaved = s;
  }
}

GameSessionController fresh({GameState? initial, SaveGameStore? store}) =>
    GameSessionController(
      initial: initial ?? GameEngine.newGame(const GameConfig(playerCount: 2)),
      store: store,
    );

void main() {
  test('initial: moveIdle, no undo, no dests, no ghost', () {
    final c = fresh();
    expect(c.phase, SessionPhase.moveIdle);
    expect(c.canUndo, isFalse);
    expect(c.legalDests, isEmpty);
    expect(c.ghost, isNull);
    expect(c.animSeq, 0);
  });

  test('tap own pawn selects and exposes exactly the legal destinations', () {
    final c = fresh();
    c.tapCell(Cell.parse('e1'));
    expect(c.phase, SessionPhase.moveSelecting);
    expect(sortedCells(c.legalDests), ['d1', 'e2', 'f1']);
  });

  test(
    'tap a legal destination applies the move (R-5) and auto-saves (R-17)',
    () {
      final store = CountingStore();
      final c = fresh(store: store);
      c.tapCell(Cell.parse('e1'));
      c.tapCell(Cell.parse('e2'));
      expect(c.state.playerById(PlayerId.p1).pawn, Cell.parse('e2'));
      expect(c.state.toMove, PlayerId.p2);
      expect(c.phase, SessionPhase.moveIdle);
      expect(c.animSeq, 1);
      expect(c.lastApplied!.player, PlayerId.p1);
      expect(store.saves, 1);
    },
  );

  test('tap a non-destination deselects without applying', () {
    final c = fresh();
    c.tapCell(Cell.parse('e1'));
    c.tapCell(Cell.parse('a8'));
    expect(c.phase, SessionPhase.moveIdle);
    expect(c.state.history, isEmpty);
  });

  test('tapping empty or opponent cells in moveIdle does nothing', () {
    final c = fresh();
    c.tapCell(Cell.parse('e5'));
    c.tapCell(Cell.parse('e9'));
    expect(c.phase, SessionPhase.moveIdle);
  });

  test('wall mode: centered legal ghost; move, invalid overlap, confirm', () {
    final c = fresh(initial: stateWith(walls: ['e4h']));
    c.enterWallMode();
    expect(c.phase, SessionPhase.wallGhost);
    expect(c.ghost, isNotNull);
    // overlap with existing e4h → invalid (E-11)
    c.moveGhost(Wall.parse('e4h'));
    expect(c.ghost!.$2, isFalse);
    expect(c.confirmGhost(), isFalse);
    expect(c.phase, SessionPhase.wallGhost, reason: 'stays for correction');
    // legal spot → confirm applies, decrements, exits wall mode
    c.moveGhost(Wall.parse('b2h'));
    expect(c.ghost!.$2, isTrue);
    expect(c.confirmGhost(), isTrue);
    expect(c.state.walls, contains(Wall.parse('b2h')));
    expect(c.state.playerById(PlayerId.p1).wallsLeft, 9);
    expect(c.phase, SessionPhase.moveIdle);
  });

  test('R-13 ghost over a sealing wall is invalid', () {
    final c = fresh(initial: stateWith(walls: ['a1h', 'c1h', 'e1h', 'g1h']));
    c.enterWallMode();
    c.moveGhost(Wall.parse('h1v')); // seals p1 (path_rule_test fixture)
    expect(c.ghost!.$2, isFalse);
  });

  test('exitWallMode cancels the ghost', () {
    final c = fresh();
    c.enterWallMode();
    c.exitWallMode();
    expect(c.phase, SessionPhase.moveIdle);
    expect(c.ghost, isNull);
  });

  test('R-16 unlimited undo back to the start; saves on each undo', () {
    final store = CountingStore();
    final c = fresh(store: store);
    final initial = c.state;
    c.tapCell(Cell.parse('e1'));
    c.tapCell(Cell.parse('e2'));
    c.enterWallMode();
    c.moveGhost(Wall.parse('c6v'));
    c.confirmGhost();
    c.tapCell(Cell.parse('e2'));
    c.tapCell(Cell.parse('e3'));
    expect(store.saves, 3);
    c.undo();
    c.undo();
    c.undo();
    expectSameState(c.state, initial);
    expect(store.saves, 6);
    c.undo(); // E-22: no-op at start
    expect(store.saves, 6);
    expect(c.canUndo, isFalse);
  });

  test(
    'winning move → gameOver; inputs ignored; undo revives (R-14, R-16)',
    () {
      final c = fresh(initial: stateWith(pawns: {PlayerId.p1: 'd8'}));
      c.tapCell(Cell.parse('d8'));
      c.tapCell(Cell.parse('d9'));
      expect(c.state.winner, PlayerId.p1);
      expect(c.phase, SessionPhase.gameOver);
      c.tapCell(Cell.parse('d9'));
      c.enterWallMode();
      expect(c.phase, SessionPhase.gameOver, reason: 'inputs ignored');
      c.undo();
      expect(c.state.winner, isNull);
      expect(c.phase, SessionPhase.moveIdle);
    },
  );

  test('rematch resets to a fresh game with the same config', () {
    final c = fresh(initial: stateWith(pawns: {PlayerId.p1: 'd8'}));
    c.tapCell(Cell.parse('d8'));
    c.tapCell(Cell.parse('d9'));
    c.rematch();
    expect(c.phase, SessionPhase.moveIdle);
    expect(c.animSeq, 0);
    expectSameState(
      c.state,
      GameEngine.newGame(const GameConfig(playerCount: 2)),
    );
  });

  test('selection mirrors MoveValidator exactly in a jump position', () {
    final c = fresh(
      initial: stateWith(
        pawns: {PlayerId.p1: 'e5', PlayerId.p2: 'e6'},
        walls: ['e6h'],
      ),
    );
    c.tapCell(Cell.parse('e5'));
    expect(
      sortedCells(c.legalDests),
      sortedCells(MoveValidator.legalPawnDestinations(c.state, PlayerId.p1)),
    ); // E-4 diagonals included
  });
}
