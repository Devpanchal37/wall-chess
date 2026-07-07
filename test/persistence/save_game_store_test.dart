import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wall_chess/core/apply_result.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/game_state.dart';
import 'package:wall_chess/core/notation.dart';
import 'package:wall_chess/persistence/save_game_store.dart';

import '../core/support/fixtures.dart';

GameState midGame() {
  var s = GameEngine.newGame(const GameConfig(playerCount: 2));
  for (final t in ['e2', 'e8', 'e4h', 'c6v', 'f2']) {
    s = (GameEngine.tryApply(s, Notation.parseMove(t)) as Applied).state;
  }
  return s;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('R-17 save then load round-trips a mid-game state', () async {
    final store = SaveGameStore();
    final s = midGame();
    await store.save(s);
    final loaded = await store.load();
    expect(loaded, isNotNull);
    expectSameState(loaded!, s);
  });

  test('load with no save returns null', () async {
    expect(await SaveGameStore().load(), isNull);
  });

  test('corrupt save returns null and clears the key', () async {
    SharedPreferences.setMockInitialValues({
      SaveGameStore.prefsKey: '{"schemaVersion":1,"broken',
    });
    final store = SaveGameStore();
    expect(await store.load(), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(SaveGameStore.prefsKey), isFalse);
  });

  test('clear removes an existing save', () async {
    final store = SaveGameStore();
    await store.save(midGame());
    await store.clear();
    expect(await store.load(), isNull);
  });
}
