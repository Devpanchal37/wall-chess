import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/ai/ai_level.dart';
import 'package:wall_chess/ai/ai_service.dart';
import 'package:wall_chess/core/cell.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/core/wall.dart';
import 'package:wall_chess/ui/board_viewport.dart';
import 'package:wall_chess/ui/game/game_screen.dart';
import 'package:wall_chess/ui/game/game_session_controller.dart';
import 'package:wall_chess/ui/strings.dart';

import '../../core/support/fixtures.dart';

GameSessionController freshController({dynamic initial}) =>
    GameSessionController(
      initial: initial ?? GameEngine.newGame(const GameConfig(playerCount: 2)),
    );

Widget wrap(GameSessionController c) =>
    MaterialApp(home: GameScreen(controller: c));

void main() {
  testWidgets('undo disabled at start, enabled after a move, undoes', (
    t,
  ) async {
    final c = freshController();
    await t.pumpWidget(wrap(c));
    expect(
      t.widget<IconButton>(find.byKey(const Key('undo'))).onPressed,
      isNull,
    );
    c.tapCell(Cell.parse('e1'));
    c.tapCell(Cell.parse('e2'));
    await t.pumpAndSettle();
    expect(
      t.widget<IconButton>(find.byKey(const Key('undo'))).onPressed,
      isNotNull,
    );
    await t.tap(find.byKey(const Key('undo')));
    await t.pumpAndSettle();
    expect(c.state.history, isEmpty);
  });

  testWidgets('turn banner names the active player', (t) async {
    final c = freshController();
    await t.pumpWidget(wrap(c));
    expect(
      find.text(Strings.turnOf(Strings.playerName(PlayerId.p1))),
      findsOneWidget,
    );
    c.tapCell(Cell.parse('e1'));
    c.tapCell(Cell.parse('e2'));
    await t.pumpAndSettle();
    expect(
      find.text(Strings.turnOf(Strings.playerName(PlayerId.p2))),
      findsOneWidget,
    );
  });

  testWidgets('wall mode: toggle shows confirm/cancel; cancel exits', (
    t,
  ) async {
    final c = freshController();
    await t.pumpWidget(wrap(c));
    expect(find.byKey(const Key('confirmWall')), findsNothing);
    await t.tap(find.byKey(const Key('wallMode')));
    await t.pumpAndSettle();
    expect(c.phase, SessionPhase.wallGhost);
    expect(find.byKey(const Key('confirmWall')), findsOneWidget);
    await t.tap(find.byKey(const Key('cancelWall')));
    await t.pumpAndSettle();
    expect(c.phase, SessionPhase.moveIdle);
  });

  testWidgets('confirm places the ghost wall (two-step confirm)', (t) async {
    final c = freshController();
    await t.pumpWidget(wrap(c));
    await t.tap(find.byKey(const Key('wallMode')));
    await t.pumpAndSettle();
    c.moveGhost(Wall.parse('b2h'));
    await t.pump();
    await t.tap(find.byKey(const Key('confirmWall')));
    await t.pumpAndSettle();
    expect(c.state.walls, contains(Wall.parse('b2h')));
    expect(c.state.playerById(PlayerId.p1).wallsLeft, 9);
  });

  testWidgets('thinking chip shows and board taps are ignored during AI turn', (
    t,
  ) async {
    final blocker = Completer<AiMoveResult>();
    final c = GameSessionController.vsAi(
      initial: GameEngine.newGame(const GameConfig(playerCount: 2)),
      aiLevel: AiLevel.easy,
      aiSeat: PlayerId.p2,
      aiMoveProvider: (s, l, {seed = 0, timeBudgetMs = 1000}) => blocker.future,
    );
    await t.pumpWidget(wrap(c));
    c.tapCell(Cell.parse('e1'));
    c.tapCell(Cell.parse('e2')); // human move → AI's turn begins
    await t.pump();
    expect(find.byKey(const Key('thinkingChip')), findsOneWidget);
    final histBefore = c.state.history.length;
    await t.tapAt(t.getCenter(find.byType(BoardViewport)));
    expect(c.state.history.length, histBefore, reason: 'taps ignored');
    blocker.complete(AiService.computeInline(c.state, AiLevel.easy));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('thinkingChip')), findsNothing);
  });

  testWidgets('win overlay appears with winner text; rematch resets', (
    t,
  ) async {
    final c = freshController(initial: stateWith(pawns: {PlayerId.p1: 'd8'}));
    await t.pumpWidget(wrap(c));
    c.tapCell(Cell.parse('d8'));
    c.tapCell(Cell.parse('d9'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('winOverlay')), findsOneWidget);
    expect(
      find.text(Strings.wins(Strings.playerName(PlayerId.p1))),
      findsOneWidget,
    );
    await t.tap(find.byKey(const Key('rematch')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('winOverlay')), findsNothing);
    expect(c.state.history, isEmpty);
  });
}
