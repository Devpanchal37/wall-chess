import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/cell.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/ui/game/game_screen.dart';
import 'package:wall_chess/ui/game/game_session_controller.dart';

import '../../core/support/fixtures.dart';

/// Hosts GameScreen behind a Home route so a pop has somewhere to go.
Widget host(GameSessionController c) => MaterialApp(
  home: Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => GameScreen(controller: c))),
          child: const Text('go'),
        ),
      ),
    ),
  ),
);

Future<void> openGame(WidgetTester t, GameSessionController c) async {
  await t.pumpWidget(host(c));
  await t.tap(find.text('go'));
  await t.pumpAndSettle();
}

void main() {
  GameSessionController fresh() => GameSessionController(
    initial: GameEngine.newGame(const GameConfig(playerCount: 2)),
  );

  testWidgets('back button shows the confirm dialog; Keep playing stays', (
    t,
  ) async {
    final c = fresh();
    await openGame(t, c);
    await t.tap(find.byKey(const Key('back')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('leaveDialog')), findsOneWidget);
    await t.tap(find.byKey(const Key('stay')));
    await t.pumpAndSettle();
    expect(find.byType(GameScreen), findsOneWidget, reason: 'still in game');
  });

  testWidgets('back button then Leave returns to Home', (t) async {
    final c = fresh();
    await openGame(t, c);
    await t.tap(find.byKey(const Key('back')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('leaveConfirm')));
    await t.pumpAndSettle();
    expect(find.byType(GameScreen), findsNothing);
    expect(find.text('go'), findsOneWidget, reason: 'back on Home');
  });

  testWidgets('no confirm dialog once the game is over', (t) async {
    final c = GameSessionController(
      initial: stateWith(pawns: {PlayerId.p1: 'd8'}),
    );
    await openGame(t, c);
    c.tapCell(Cell.parse('d8'));
    c.tapCell(Cell.parse('d9')); // p1 wins
    await t.pumpAndSettle();
    // The win overlay's Home button leaves without a confirm dialog.
    await t.tap(find.byKey(const Key('home')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('leaveDialog')), findsNothing);
    expect(find.byType(GameScreen), findsNothing);
  });
}
