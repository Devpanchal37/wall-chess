import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wall_chess/persistence/theme_store.dart';
import 'package:wall_chess/ui/home_screen.dart';
import 'package:wall_chess/ui/theme.dart';

void main() {
  group('ThemeStore', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('defaults to wood when nothing saved', () async {
      expect(await ThemeStore().load(), GameTheme.wood);
    });

    test('round-trips a chosen theme', () async {
      final store = ThemeStore();
      await store.save(GameTheme.midnight);
      expect(await store.load(), GameTheme.midnight);
    });

    test('unknown id falls back to wood', () {
      expect(GameTheme.byId('nonsense'), GameTheme.wood);
    });
  });

  testWidgets('theme button opens the picker; choosing fires onThemeChanged', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    GameTheme? chosen;
    await t.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          theme: GameTheme.wood,
          onThemeChanged: (g) => chosen = g,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('themeButton')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('theme_wood')), findsOneWidget);
    expect(find.byKey(const Key('theme_midnight')), findsOneWidget);
    expect(find.byKey(const Key('theme_ember')), findsOneWidget);
    await t.tap(find.byKey(const Key('theme_midnight')));
    await t.pumpAndSettle();
    expect(chosen, GameTheme.midnight);
  });
}
