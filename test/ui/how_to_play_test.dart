import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wall_chess/ui/home_screen.dart';
import 'package:wall_chess/ui/how_to_play_screen.dart';

void main() {
  testWidgets('Home has a How to Play button that opens the instructions', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(const MaterialApp(home: HomeScreen()));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('howToPlay')));
    await t.pumpAndSettle();
    expect(find.byType(HowToPlayScreen), findsOneWidget);
  });

  testWidgets('instructions cover both rules and the hidden controls', (
    t,
  ) async {
    await t.pumpWidget(const MaterialApp(home: HowToPlayScreen()));
    await t.pumpAndSettle();
    final list = find.byType(Scrollable);

    // Rules section is at the top.
    expect(find.text('The goal'), findsOneWidget);

    // The non-obvious gestures a new player can't guess (scroll to each, since
    // the ListView builds lazily).
    await t.scrollUntilVisible(
      find.textContaining('Double-tap the board to place it'),
      250,
      scrollable: list,
    );
    expect(
      find.textContaining('Double-tap the board to place it'),
      findsOneWidget,
    );
    await t.scrollUntilVisible(
      find.textContaining('Pinch'),
      250,
      scrollable: list,
    );
    expect(find.textContaining('Pinch'), findsOneWidget);
    await t.scrollUntilVisible(
      find.textContaining('palette'),
      250,
      scrollable: list,
    );
    expect(find.textContaining('palette'), findsOneWidget);
  });
}
