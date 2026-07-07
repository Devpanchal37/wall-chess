import 'package:flutter/material.dart';

import 'core/apply_result.dart';
import 'core/game_config.dart';
import 'core/game_engine.dart';
import 'core/game_state.dart';
import 'core/notation.dart';
import 'ui/board_viewport.dart';
import 'ui/theme.dart';

void main() {
  runApp(const WallChessApp());
}

/// P2 demo shell: full-screen 3D board with two walls placed. Real screens
/// (home, setup, HUD) arrive in P3 per docs/ux-flows.md.
class WallChessApp extends StatelessWidget {
  const WallChessApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wall Chess',
      debugShowCheckedModeBanner: false,
      color: WoodTheme.bgTop,
      home: Scaffold(body: BoardViewport(state: _demoState())),
    );
  }
}

GameState _demoState() {
  var s = GameEngine.newGame(const GameConfig(playerCount: 2));
  for (final t in ['e4h', 'c6v']) {
    s = (GameEngine.tryApply(s, Notation.parseMove(t)) as Applied).state;
  }
  return s;
}
