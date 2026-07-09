import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/render3d/render_model.dart';
import 'package:wall_chess/ui/board_viewport.dart';

Widget host(Widget child) => MaterialApp(
  home: Scaffold(body: SizedBox(width: 400, height: 700, child: child)),
);

RenderModel model() =>
    RenderModel(state: GameEngine.newGame(const GameConfig(playerCount: 2)));

void main() {
  testWidgets('double-tap in wall mode invokes onWallConfirm', (t) async {
    var confirmed = 0;
    await t.pumpWidget(
      host(
        BoardViewport(
          model: model(),
          wallMode: true,
          onWallConfirm: () => confirmed++,
        ),
      ),
    );
    final center = t.getCenter(find.byType(BoardViewport));
    await t.tapAt(center);
    await t.pump(const Duration(milliseconds: 60));
    await t.tapAt(center);
    await t.pump(const Duration(milliseconds: 350)); // flush double-tap timer
    expect(confirmed, 1);
  });

  testWidgets('double-tap outside wall mode does NOT confirm a wall', (
    t,
  ) async {
    var confirmed = 0;
    await t.pumpWidget(
      host(
        BoardViewport(
          model: model(),
          wallMode: false,
          onWallConfirm: () => confirmed++,
        ),
      ),
    );
    final center = t.getCenter(find.byType(BoardViewport));
    await t.tapAt(center);
    await t.pump(const Duration(milliseconds: 60));
    await t.tapAt(center);
    await t.pump(const Duration(milliseconds: 350)); // flush double-tap timer
    expect(confirmed, 0);
  });

  testWidgets('changing facingSeat swoops the camera (no exceptions)', (
    t,
  ) async {
    await t.pumpWidget(
      host(BoardViewport(model: model(), facingSeat: PlayerId.p1)),
    );
    await t.pumpWidget(
      host(BoardViewport(model: model(), facingSeat: PlayerId.p2)),
    );
    await t.pump(const Duration(milliseconds: 250));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('double-tap reset while facing p2 animates without error', (
    t,
  ) async {
    // Regression: double-tap used to snap to p1's angle with no animation.
    await t.pumpWidget(
      host(BoardViewport(model: model(), facingSeat: PlayerId.p2)),
    );
    await t.pumpAndSettle(); // let any initial swoop finish
    final center = t.getCenter(find.byType(BoardViewport));
    await t.tapAt(center);
    await t.pump(const Duration(milliseconds: 60));
    await t.tapAt(center); // double-tap → reset
    await t.pump(); // first animation frame
    await t.pump(const Duration(milliseconds: 250)); // mid-animation
    await t.pumpAndSettle(); // completes
    expect(t.takeException(), isNull);
  });
}
