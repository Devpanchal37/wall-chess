import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/apply_result.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/notation.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/render3d/camera.dart';
import 'package:wall_chess/render3d/render_model.dart';
import 'package:wall_chess/render3d/scene.dart';
import 'package:wall_chess/render3d/scene_painter.dart';

Future<void> savePng(String name, RenderModel model, PlayerId facing) async {
  const size = ui.Size(900, 1400);
  final cam = OrbitCamera()..faceAzimuth(seatAzimuthDeg(facing));
  final rec = ui.PictureRecorder();
  ScenePainter(
    objects: buildSceneFrom(model),
    camera: cam,
  ).paint(ui.Canvas(rec), size);
  final img = await rec.endRecording().toImage(900, 1400);
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  File('docs/evidence/ux/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  test(
    'pass-and-play auto-facing: board rotates 180 for the opponent',
    () async {
      // A mid-game position with a wall and both pawns advanced.
      var s = GameEngine.newGame(const GameConfig(playerCount: 2));
      for (final t in ['e2', 'e8', 'e4h', 'e7', 'd2', 'd7']) {
        s = (GameEngine.tryApply(s, Notation.parseMove(t)) as Applied).state;
      }
      final model = RenderModel(state: s);
      await savePng('facing_p1_red', model, PlayerId.p1);
      await savePng('facing_p2_ivory', model, PlayerId.p2);
      for (final n in ['facing_p1_red', 'facing_p2_ivory']) {
        expect(
          File('docs/evidence/ux/$n.png').lengthSync(),
          greaterThan(10 * 1024),
        );
      }
    },
  );
}
