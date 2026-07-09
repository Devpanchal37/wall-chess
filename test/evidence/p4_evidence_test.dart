import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/ai/ai_engine.dart';
import 'package:wall_chess/ai/ai_level.dart';
import 'package:wall_chess/ai/ai_service.dart';
import 'package:wall_chess/core/apply_result.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/notation.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/render3d/camera.dart';
import 'package:wall_chess/render3d/render_model.dart';
import 'package:wall_chess/render3d/scene.dart';
import 'package:wall_chess/render3d/scene_painter.dart';

void main() {
  test('P4 evidence: a full vs-AI game with per-move eval + timing', () async {
    // "Human" = deterministic Easy-greedy (p1); AI = Medium (p2), reached
    // through AiService.computeInline so eval score, depth and timing are real.
    const human = PlayerId.p1;
    var s = GameEngine.newGame(const GameConfig(playerCount: 2));
    final log = StringBuffer()
      ..writeln('Wall Chess — P4 evidence: Human (Easy-greedy) vs AI (Medium)')
      ..writeln(
        'AI moves report eval score (AI perspective), depth, elapsed ms',
      )
      ..writeln();

    var ply = 0;
    while (s.winner == null && ply < 250) {
      ply++;
      if (s.toMove == human) {
        final m = AiEngine.chooseMove(s, AiLevel.easy, seed: ply);
        s = (GameEngine.tryApply(s, m) as Applied).state;
        log.writeln(
          '${ply.toString().padLeft(3)}. human ${Notation.moveToString(m).padRight(4)}',
        );
      } else {
        final r = AiService.computeInline(s, AiLevel.medium, seed: ply);
        s = (GameEngine.tryApply(s, r.move) as Applied).state;
        log.writeln(
          '${ply.toString().padLeft(3)}. AI    ${Notation.moveToString(r.move).padRight(4)}'
          '  eval=${r.evalScore.toString().padLeft(5)}'
          '  depth=${r.depth}  ${r.elapsedMs}ms',
        );
      }
    }

    expect(s.winner, isNotNull, reason: 'game should terminate');
    log
      ..writeln()
      ..writeln('Winner: ${s.winner!.name} after ${s.history.length} plies')
      ..writeln('Walls on board: ${s.walls.length}')
      ..writeln(
        'Record: ${s.history.map((a) => Notation.moveToString(a.move)).join(' ')}',
      );
    File('docs/evidence/P4/vs-ai-game.txt')
      ..createSync(recursive: true)
      ..writeAsStringSync(log.toString());

    // Render the final position.
    const size = ui.Size(900, 1400);
    final cam = OrbitCamera()..orbitBy(18, -4);
    final rec = ui.PictureRecorder();
    ScenePainter(
      objects: buildSceneFrom(RenderModel(state: s)),
      camera: cam,
    ).paint(ui.Canvas(rec), size);
    final img = await rec.endRecording().toImage(900, 1400);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('docs/evidence/P4/final.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
    expect(
      File('docs/evidence/P4/final.png').lengthSync(),
      greaterThan(10 * 1024),
    );
  });
}
