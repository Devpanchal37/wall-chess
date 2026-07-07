import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/apply_result.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/game_state.dart';
import 'package:wall_chess/core/notation.dart';
import 'package:wall_chess/render3d/camera.dart';
import 'package:wall_chess/render3d/scene.dart';
import 'package:wall_chess/render3d/scene_painter.dart';

/// P2 evidence gate (docs/test-plan.md §6): renders the demo board from three
/// camera angles into docs/evidence/P2/*.png for visual verification.
GameState demoState() {
  var s = GameEngine.newGame(const GameConfig(playerCount: 2));
  for (final t in ['e4h', 'c6v']) {
    s = (GameEngine.tryApply(s, Notation.parseMove(t)) as Applied).state;
  }
  return s;
}

Future<void> renderPose(String name, void Function(OrbitCamera) pose) async {
  const size = ui.Size(900, 1400);
  final camera = OrbitCamera();
  pose(camera);
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  ScenePainter(
    objects: buildScene(demoState()),
    camera: camera,
  ).paint(canvas, size);
  final image = await recorder.endRecording().toImage(
    size.width.toInt(),
    size.height.toInt(),
  );
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File('docs/evidence/P2/render_$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  test('renders evidence PNGs from three camera angles', () async {
    await renderPose('a_default', (_) {});
    await renderPose('b_orbit60', (c) => c.orbitBy(60, -7));
    await renderPose('c_high200', (c) {
      c.orbitBy(200, 23);
      c.zoomBy(10 / 15);
    });
    for (final n in ['a_default', 'b_orbit60', 'c_high200']) {
      final f = File('docs/evidence/P2/render_$n.png');
      expect(f.existsSync(), isTrue);
      expect(
        f.lengthSync(),
        greaterThan(10 * 1024),
        reason: '$n suspiciously small - likely blank',
      );
    }
  });
}
