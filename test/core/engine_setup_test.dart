import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/cell.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/game_state.dart';
import 'package:wall_chess/core/player.dart';

void main() {
  group('R-1..R-4 newGame 2P', () {
    final s = GameEngine.newGame(const GameConfig(playerCount: 2));

    test('R-1 start cells', () {
      expect(s.playerById(PlayerId.p1).pawn, Cell.parse('e1'));
      expect(s.playerById(PlayerId.p2).pawn, Cell.parse('e9'));
    });

    test('R-3 ten walls each', () {
      expect(s.players.map((p) => p.wallsLeft), everyElement(10));
    });

    test('R-4 seat order p1,p2 and p1 to move', () {
      expect(s.players.map((p) => p.id), [PlayerId.p1, PlayerId.p2]);
      expect(s.toMove, PlayerId.p1);
    });

    test('fresh game: no winner, no walls, empty history', () {
      expect(s.winner, isNull);
      expect(s.walls, isEmpty);
      expect(s.history, isEmpty);
    });
  });

  group('R-1..R-4 newGame 4P', () {
    final s = GameEngine.newGame(const GameConfig(playerCount: 4));

    test('R-1 start cells', () {
      expect(s.playerById(PlayerId.p1).pawn, Cell.parse('e1'));
      expect(s.playerById(PlayerId.p2).pawn, Cell.parse('e9'));
      expect(s.playerById(PlayerId.p3).pawn, Cell.parse('a5'));
      expect(s.playerById(PlayerId.p4).pawn, Cell.parse('i5'));
    });

    test('R-3 five walls each', () {
      expect(s.players.map((p) => p.wallsLeft), everyElement(5));
    });

    test('R-4 clockwise seat order p1,p3,p2,p4', () {
      expect(s.players.map((p) => p.id), [
        PlayerId.p1,
        PlayerId.p3,
        PlayerId.p2,
        PlayerId.p4,
      ]);
    });
  });

  test('startingPlayer is honored', () {
    final s = GameEngine.newGame(
      const GameConfig(playerCount: 2, startingPlayer: PlayerId.p2),
    );
    expect(s.toMove, PlayerId.p2);
  });

  test('R-2 goalOf table', () {
    expect(GameState.goalOf(PlayerId.p1), GoalEdge.north);
    expect(GameState.goalOf(PlayerId.p2), GoalEdge.south);
    expect(GameState.goalOf(PlayerId.p3), GoalEdge.east);
    expect(GameState.goalOf(PlayerId.p4), GoalEdge.west);
  });

  test('pawnAt / cellOccupied', () {
    final s = GameEngine.newGame(const GameConfig(playerCount: 2));
    expect(s.pawnAt(Cell.parse('e1')), PlayerId.p1);
    expect(s.pawnAt(Cell.parse('e5')), isNull);
    expect(s.cellOccupied(Cell.parse('e9')), isTrue);
    expect(s.cellOccupied(Cell.parse('a1')), isFalse);
  });
}
