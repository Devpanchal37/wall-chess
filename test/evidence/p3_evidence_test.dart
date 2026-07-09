import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/cell.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/move.dart';
import 'package:wall_chess/core/notation.dart';
import 'package:wall_chess/core/wall.dart';
import 'package:wall_chess/render3d/camera.dart';
import 'package:wall_chess/render3d/render_model.dart';
import 'package:wall_chess/render3d/scene.dart';
import 'package:wall_chess/render3d/scene_painter.dart';
import 'package:wall_chess/ui/game/game_session_controller.dart';

import '../core/support/fixtures.dart';
import '../core/support/random_playout.dart';

Future<void> savePng(String name, RenderModel model) async {
  const size = ui.Size(900, 1400);
  final cam = OrbitCamera()..orbitBy(18, -4);
  final rec = ui.PictureRecorder();
  ScenePainter(
    objects: buildSceneFrom(model),
    camera: cam,
  ).paint(ui.Canvas(rec), size);
  final img = await rec.endRecording().toImage(900, 1400);
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  File('docs/evidence/P3/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  test(
    'P3 evidence: full game played through the controller + UI-state renders',
    () async {
      // A real terminated game (same plausible-play policy as the property
      // suite) provides the move script.
      final script = randomPlayout(seed: 42, playerCount: 2);
      expect(script.winner, isNotNull);
      final moves = script.history;
      final midPly = (moves.length * 2) ~/ 3;

      // Replay every move through the REAL controller interaction API.
      final c = GameSessionController(
        initial: GameEngine.newGame(const GameConfig(playerCount: 2)),
      );
      final log = StringBuffer()
        ..writeln('Wall Chess — P3 evidence: scripted pass-and-play game')
        ..writeln('Policy: epsilon-greedy seed 42, replayed via tap/ghost API')
        ..writeln();
      var ply = 0;
      for (final am in moves) {
        ply++;
        switch (am.move) {
          case PawnMove(:final to):
            c.tapCell(c.state.playerById(c.state.toMove).pawn);
            expect(c.phase, SessionPhase.moveSelecting, reason: 'ply $ply');
            c.tapCell(to);
          case WallMove(:final wall):
            c.enterWallMode();
            c.moveGhost(wall);
            expect(c.confirmGhost(), isTrue, reason: 'ply $ply');
        }
        log.writeln(
          '${ply.toString().padLeft(3)}. ${am.player.name.padRight(3)}'
          ' ${Notation.moveToString(am.move).padRight(4)}'
          '  next=${c.state.toMove.name}'
          '  walls=${c.state.players.map((p) => p.wallsLeft).join('/')}',
        );
        if (ply == midPly) {
          await savePng('04_midgame', RenderModel(state: c.state));
        }
      }
      expect(c.phase, SessionPhase.gameOver);
      expect(c.state.winner, script.winner);
      log
        ..writeln()
        ..writeln(
          'Winner: ${c.state.winner!.name} '
          'after ${c.state.history.length} plies',
        )
        ..writeln('Walls on board: ${c.state.walls.length}')
        ..writeln('Record: ${recordOf(c.state)}');
      File('docs/evidence/P3/game-log.txt')
        ..createSync(recursive: true)
        ..writeAsStringSync(log.toString());
      await savePng('05_win', RenderModel(state: c.state));

      // Interaction visuals exactly as the UI composes them.
      final f = GameSessionController(
        initial: GameEngine.newGame(const GameConfig(playerCount: 2)),
      );
      f.tapCell(Cell.parse('e1'));
      await savePng(
        '01_highlights',
        RenderModel(state: f.state, highlights: f.legalDests),
      );
      f.tapCell(Cell.parse('a8'));
      f.enterWallMode();
      f.moveGhost(Wall.parse('e5h'));
      await savePng('02_ghost_ok', RenderModel(state: f.state, ghost: f.ghost));

      final sealed = GameSessionController(
        initial: stateWith(walls: ['a1h', 'c1h', 'e1h', 'g1h']),
      );
      sealed.enterWallMode();
      sealed.moveGhost(Wall.parse('h1v')); // would seal Red (R-13) → red ghost
      await savePng(
        '03_ghost_bad',
        RenderModel(state: sealed.state, ghost: sealed.ghost),
      );

      for (final n in [
        '01_highlights',
        '02_ghost_ok',
        '03_ghost_bad',
        '04_midgame',
        '05_win',
      ]) {
        final file = File('docs/evidence/P3/$n.png');
        expect(file.existsSync(), isTrue, reason: n);
        expect(
          file.lengthSync(),
          greaterThan(10 * 1024),
          reason: '$n suspiciously small - likely blank',
        );
      }
    },
  );
}
