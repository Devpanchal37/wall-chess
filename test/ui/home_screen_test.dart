import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wall_chess/core/apply_result.dart';
import 'package:wall_chess/core/game_codec.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/notation.dart';
import 'package:wall_chess/persistence/save_game_store.dart';
import 'package:wall_chess/ui/game/game_screen.dart';
import 'package:wall_chess/ui/home_screen.dart';

Widget app() => MaterialApp(home: HomeScreen(store: SaveGameStore()));

void main() {
  testWidgets('Play opens the setup sheet, then Start opens the game', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    expect(find.byKey(const Key('resume')), findsNothing);
    await t.tap(find.byKey(const Key('play')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('startGame')), findsOneWidget);
    await t.tap(find.byKey(const Key('modePass'))); // deterministic: no AI
    await t.pump();
    await t.tap(find.byKey(const Key('startGame')));
    await t.pumpAndSettle();
    expect(find.byType(GameScreen), findsOneWidget);
  });

  testWidgets('existing save shows resume and restores the exact state', (
    t,
  ) async {
    var s = GameEngine.newGame(const GameConfig(playerCount: 2));
    for (final tok in ['e2', 'e8', 'e4h']) {
      s = (GameEngine.tryApply(s, Notation.parseMove(tok)) as Applied).state;
    }
    SharedPreferences.setMockInitialValues({
      SaveGameStore.prefsKey: jsonEncode(GameCodec.toJson(s)),
    });
    await t.pumpWidget(app());
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('resume')));
    await t.pumpAndSettle();
    final screen = t.widget<GameScreen>(find.byType(GameScreen));
    expect(screen.controller.state.history.length, 3);
    expect(screen.controller.state.walls, s.walls);
  });
}
