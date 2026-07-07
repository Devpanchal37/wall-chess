import 'package:flutter/material.dart';

import '../core/game_config.dart';
import '../core/game_engine.dart';
import '../core/game_state.dart';
import '../persistence/save_game_store.dart';
import 'game/game_screen.dart';
import 'game/game_session_controller.dart';
import 'strings.dart';
import 'theme.dart';

/// Home: title, Play, and a Resume banner when a saved game exists
/// (docs/ux-flows.md screen map).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.store});

  final SaveGameStore? store;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  GameState? _resumable;

  @override
  void initState() {
    super.initState();
    widget.store?.load().then((s) {
      if (mounted) setState(() => _resumable = s);
    });
  }

  Future<void> _open(GameState initial) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GameScreen(
          controller: GameSessionController(
            initial: initial,
            store: widget.store,
          ),
        ),
      ),
    );
    // Back on home: refresh the resume banner.
    final s = await widget.store?.load();
    if (mounted) setState(() => _resumable = s);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WoodTheme.bgTop,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                Strings.appTitle,
                style: TextStyle(
                  fontSize: 42,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF5B3A1E),
                ),
              ),
              const SizedBox(height: 40),
              FilledButton(
                key: const Key('play'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 48,
                    vertical: 16,
                  ),
                ),
                onPressed: () =>
                    _open(GameEngine.newGame(const GameConfig(playerCount: 2))),
                child: Text(Strings.play, style: const TextStyle(fontSize: 20)),
              ),
              if (_resumable != null) ...[
                const SizedBox(height: 16),
                OutlinedButton(
                  key: const Key('resume'),
                  onPressed: () => _open(_resumable!),
                  child: Text(Strings.resume),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
