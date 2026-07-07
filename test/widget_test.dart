import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wall_chess/main.dart';
import 'package:wall_chess/ui/home_screen.dart';
import 'package:wall_chess/ui/strings.dart';

void main() {
  testWidgets('app boots to Home with a Play button', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const WallChessApp());
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text(Strings.appTitle), findsOneWidget);
    expect(find.byKey(const Key('play')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
