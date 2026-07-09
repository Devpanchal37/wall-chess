import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/apply_result.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/notation.dart';
import 'package:wall_chess/render3d/camera.dart';
import 'package:wall_chess/render3d/render_model.dart';
import 'package:wall_chess/render3d/scene.dart';
import 'package:wall_chess/render3d/scene_painter.dart';
import 'package:wall_chess/ui/theme.dart';

void main() {
  test('renders each theme for visual review', () async {
    // A mid-game position: both pawns advanced, a couple of walls, a legal
    // highlight and a ghost so every themed color appears.
    var s = GameEngine.newGame(const GameConfig(playerCount: 2));
    for (final t in ['e2', 'e8', 'e4h', 'e7', 'd2', 'f7']) {
      s = (GameEngine.tryApply(s, Notation.parseMove(t)) as Applied).state;
    }

    for (final theme in GameTheme.all) {
      final model = RenderModel(state: s, theme: theme);
      const size = ui.Size(900, 1400);
      final cam = OrbitCamera()..orbitBy(18, -4);
      final rec = ui.PictureRecorder();
      ScenePainter(
        objects: buildSceneFrom(model),
        camera: cam,
        theme: theme,
      ).paint(ui.Canvas(rec), size);
      final img = await rec.endRecording().toImage(900, 1400);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('docs/evidence/themes/${theme.id}.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
      expect(
        File('docs/evidence/themes/${theme.id}.png').lengthSync(),
        greaterThan(10 * 1024),
      );
    }
  });
}
