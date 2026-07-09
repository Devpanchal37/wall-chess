import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/ai/ai_level.dart';
import 'package:wall_chess/ui/setup_sheet.dart';

void main() {
  Future<GameSetup?> openAndDrive(
    WidgetTester t,
    Future<void> Function() actions,
  ) async {
    GameSetup? result;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => Center(
              child: ElevatedButton(
                onPressed: () async => result = await SetupSheet.show(ctx),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await actions();
    await t.tap(find.byKey(const Key('startGame')));
    await t.pumpAndSettle();
    return result;
  }

  testWidgets('defaults to vs-AI, Medium, human first', (t) async {
    final setup = await openAndDrive(t, () async {});
    expect(setup, isNotNull);
    expect(setup!.vsAi, isTrue);
    expect(setup.level, AiLevel.medium);
    expect(setup.humanFirst, isTrue);
  });

  testWidgets('choosing Hard + computer-first is reflected', (t) async {
    final setup = await openAndDrive(t, () async {
      await t.tap(find.byKey(const Key('levelHard')));
      await t.tap(find.byKey(const Key('firstAi')));
      await t.pump();
    });
    expect(setup!.level, AiLevel.hard);
    expect(setup.humanFirst, isFalse);
  });

  testWidgets('pass-and-play hides the difficulty row', (t) async {
    final setup = await openAndDrive(t, () async {
      await t.tap(find.byKey(const Key('modePass')));
      await t.pump();
      expect(find.byKey(const Key('levelEasy')), findsNothing);
      expect(find.byKey(const Key('levelHard')), findsNothing);
    });
    expect(setup!.vsAi, isFalse);
  });
}
