import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/ai/ai_level.dart';
import 'package:wall_chess/ai/ai_service.dart';
import 'package:wall_chess/core/cell.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/game_state.dart';
import 'package:wall_chess/core/move.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/ui/game/game_session_controller.dart';

import '../../core/support/fixtures.dart';

/// Fake provider that plays a real (legal) Easy move, synchronously resolved.
Future<AiMoveResult> easyProvider(
  GameState s,
  AiLevel level, {
  int seed = 0,
  int timeBudgetMs = 1000,
}) async => AiService.computeInline(s, AiLevel.easy, seed: seed);

void main() {
  GameSessionController vsAi({
    GameState? initial,
    PlayerId aiSeat = PlayerId.p2,
    AiMoveProvider provider = easyProvider,
  }) => GameSessionController.vsAi(
    initial: initial ?? GameEngine.newGame(const GameConfig(playerCount: 2)),
    aiLevel: AiLevel.easy,
    aiSeat: aiSeat,
    aiMoveProvider: provider,
  );

  test(
    'after a human move the AI replies; turn returns to the human',
    () async {
      final c = vsAi();
      c.tapCell(Cell.parse('e1'));
      c.tapCell(Cell.parse('e2'));
      expect(c.thinking, isTrue, reason: 'AI turn kicks off immediately');
      await pumpEventQueue();
      expect(c.thinking, isFalse);
      expect(c.state.toMove, PlayerId.p1);
      expect(c.state.history.length, 2);
      expect(c.animSeq, 2);
    },
  );

  test('the AI is never asked when the human move already wins', () async {
    var asked = false;
    Future<AiMoveResult> spy(
      GameState s,
      AiLevel l, {
      int seed = 0,
      int timeBudgetMs = 1000,
    }) async {
      asked = true;
      return AiService.computeInline(s, AiLevel.easy);
    }

    final c = vsAi(
      initial: stateWith(pawns: {PlayerId.p1: 'd8'}),
      provider: spy,
    );
    c.tapCell(Cell.parse('d8'));
    c.tapCell(Cell.parse('d9'));
    await pumpEventQueue();
    expect(c.state.winner, PlayerId.p1);
    expect(asked, isFalse);
  });

  test('round undo reverts the AI reply and the human move together', () async {
    final c = vsAi();
    final initial = c.state;
    c.tapCell(Cell.parse('e1'));
    c.tapCell(Cell.parse('e2'));
    await pumpEventQueue();
    expect(c.state.history.length, 2);
    c.undo();
    expect(c.state.toMove, PlayerId.p1, reason: 'back to the human turn');
    expectSameState(c.state, initial);
  });

  test('an illegal AI move is rejected without crashing', () async {
    Future<AiMoveResult> bad(
      GameState s,
      AiLevel l, {
      int seed = 0,
      int timeBudgetMs = 1000,
    }) async =>
        const AiMoveResult(PawnMove(Cell(0, 8)), 0, 1, 0); // a8: illegal for p2
    final c = vsAi(provider: bad);
    c.tapCell(Cell.parse('e1'));
    c.tapCell(Cell.parse('e2'));
    await pumpEventQueue();
    expect(c.thinking, isFalse);
    expect(c.state.history.length, 1, reason: 'AI move not applied');
    expect(c.state.toMove, PlayerId.p2, reason: 'still the AI turn');
  });

  test('AI moves first when it holds the starting seat', () async {
    final c = GameSessionController.vsAi(
      initial: GameEngine.newGame(const GameConfig(playerCount: 2)),
      aiLevel: AiLevel.easy,
      aiSeat: PlayerId.p1, // == startingPlayer
      aiMoveProvider: easyProvider,
    );
    expect(c.thinking, isTrue);
    await pumpEventQueue();
    expect(c.thinking, isFalse);
    expect(c.state.toMove, PlayerId.p2);
    expect(c.state.history.length, 1);
  });

  test('board taps are ignored while the AI is thinking', () async {
    final blocker = Completer<AiMoveResult>();
    Future<AiMoveResult> pending(
      GameState s,
      AiLevel l, {
      int seed = 0,
      int timeBudgetMs = 1000,
    }) => blocker.future;
    final c = vsAi(provider: pending);
    c.tapCell(Cell.parse('e1'));
    c.tapCell(Cell.parse('e2'));
    expect(c.thinking, isTrue);
    c.tapCell(Cell.parse('e1')); // human tries to act during AI's turn
    expect(
      c.phase,
      SessionPhase.moveIdle,
      reason: 'no selection while thinking',
    );
    blocker.complete(AiService.computeInline(c.state, AiLevel.easy));
    await pumpEventQueue();
    expect(c.thinking, isFalse);
  });
}
