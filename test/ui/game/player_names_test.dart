import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/cell.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/ui/game/game_screen.dart';
import 'package:wall_chess/ui/game/game_session_controller.dart';
import 'package:wall_chess/ui/strings.dart';

import '../../core/support/fixtures.dart';

void main() {
  testWidgets('custom names show in the HUD, turn banner and win overlay', (
    t,
  ) async {
    final c = GameSessionController(
      initial: stateWith(pawns: {PlayerId.p1: 'd8'}),
    );
    await t.pumpWidget(
      MaterialApp(
        home: GameScreen(
          controller: c,
          names: const {PlayerId.p1: 'Alice', PlayerId.p2: 'Bob'},
        ),
      ),
    );

    // HUD chips + turn banner use the custom names.
    expect(find.text('Alice'), findsOneWidget); // p1 chip
    expect(find.text('Bob'), findsOneWidget); // p2 chip
    expect(find.text(Strings.turnOf('Alice')), findsOneWidget); // banner

    // Win overlay names the winner.
    c.tapCell(Cell.parse('d8'));
    c.tapCell(Cell.parse('d9')); // Alice (p1) wins
    await t.pumpAndSettle();
    expect(find.text(Strings.wins('Alice')), findsOneWidget);
  });

  testWidgets('falls back to default color names when none provided', (
    t,
  ) async {
    final c = GameSessionController(
      initial: stateWith(pawns: {PlayerId.p1: 'd8'}),
    );
    await t.pumpWidget(MaterialApp(home: GameScreen(controller: c)));
    expect(find.text('Red'), findsOneWidget);
    expect(find.text('Ivory'), findsOneWidget);
  });
}
