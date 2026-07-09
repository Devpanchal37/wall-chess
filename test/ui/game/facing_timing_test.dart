import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/ai/ai_level.dart';
import 'package:wall_chess/ai/ai_service.dart';
import 'package:wall_chess/core/cell.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/ui/board_viewport.dart';
import 'package:wall_chess/ui/game/game_screen.dart';
import 'package:wall_chess/ui/game/game_session_controller.dart';

PlayerId? facing(WidgetTester t) =>
    t.widget<BoardViewport>(find.byType(BoardViewport)).facingSeat;

void main() {
  testWidgets('board rotates to the next player only after the move lands', (
    t,
  ) async {
    final c = GameSessionController(
      initial: GameEngine.newGame(const GameConfig(playerCount: 2)),
    );
    await t.pumpWidget(MaterialApp(home: GameScreen(controller: c)));
    expect(facing(t), PlayerId.p1, reason: 'starts facing the first player');

    c.tapCell(Cell.parse('e1'));
    c.tapCell(Cell.parse('e2')); // p1 moves; the hop begins
    await t.pump();
    await t.pump(const Duration(milliseconds: 250)); // mid-hop
    expect(
      facing(t),
      PlayerId.p1,
      reason: 'keeps facing the mover while the piece is hopping',
    );

    await t.pump(const Duration(milliseconds: 300)); // hop finishes (~500ms)
    expect(
      facing(t),
      PlayerId.p1,
      reason: 'brief gap after landing before the board turns',
    );

    await t.pump(const Duration(milliseconds: 300)); // past the 220ms gap
    expect(facing(t), PlayerId.p2, reason: 'now faces the next player');

    await t.pumpAndSettle();
  });

  testWidgets('vs-AI never auto-faces (stays null)', (t) async {
    final c = GameSessionController.vsAi(
      initial: GameEngine.newGame(const GameConfig(playerCount: 2)),
      aiLevel: AiLevel.easy,
      aiSeat: PlayerId.p2,
      aiMoveProvider: (s, l, {seed = 0, timeBudgetMs = 1000}) async =>
          AiService.computeInline(s, AiLevel.easy),
    );
    await t.pumpWidget(MaterialApp(home: GameScreen(controller: c)));
    expect(facing(t), isNull);
    await t.pumpAndSettle();
    expect(facing(t), isNull);
  });
}
