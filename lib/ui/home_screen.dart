import 'package:flutter/material.dart';

import '../core/game_config.dart';
import '../core/game_engine.dart';
import '../core/game_state.dart';
import '../core/player.dart';
import '../persistence/save_game_store.dart';
import 'game/game_screen.dart';
import 'game/game_session_controller.dart';
import 'how_to_play_screen.dart';
import 'setup_sheet.dart';
import 'strings.dart';
import 'theme.dart';
import 'theme_picker_sheet.dart';

/// Home: title, Play, a Resume banner when a saved game exists, and a theme
/// picker (docs/ux-flows.md screen map).
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.store,
    this.theme = GameTheme.wood,
    this.onThemeChanged,
  });

  final SaveGameStore? store;
  final GameTheme theme;
  final ValueChanged<GameTheme>? onThemeChanged;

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

  Future<void> _play() async {
    final setup = await SetupSheet.show(context);
    if (setup == null || !mounted) return;
    final initial = GameEngine.newGame(const GameConfig(playerCount: 2));
    final controller = setup.vsAi
        ? GameSessionController.vsAi(
            initial: initial,
            aiLevel: setup.level,
            aiSeat: setup.humanFirst ? PlayerId.p2 : PlayerId.p1,
            store: widget.store,
          )
        : GameSessionController(initial: initial, store: widget.store);
    final names = <PlayerId, String>{
      if (!setup.vsAi && setup.p1Name != null) PlayerId.p1: setup.p1Name!,
      if (!setup.vsAi && setup.p2Name != null) PlayerId.p2: setup.p2Name!,
    };
    await _openController(controller, names: names);
  }

  Future<void> _openController(
    GameSessionController controller, {
    Map<PlayerId, String> names = const {},
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GameScreen(
          controller: controller,
          theme: widget.theme,
          names: names,
        ),
      ),
    );
    final s = await widget.store?.load();
    if (mounted) setState(() => _resumable = s);
  }

  Future<void> _pickTheme() async {
    final picked = await ThemePickerSheet.show(context, widget.theme);
    if (picked != null) widget.onThemeChanged?.call(picked);
  }

  void _openHowToPlay() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => HowToPlayScreen(theme: widget.theme)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: widget.theme.bgTop,
      body: SafeArea(
        child: Stack(
          children: [
            // Top bar: How to Play (left) and Theme (right) as icon buttons.
            Align(
              alignment: Alignment.topLeft,
              child: IconButton(
                key: const Key('howToPlay'),
                tooltip: Strings.howToPlay,
                icon: const Icon(Icons.help_outline),
                color: widget.theme.uiText,
                onPressed: _openHowToPlay,
              ),
            ),
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                key: const Key('themeButton'),
                tooltip: Strings.theme,
                icon: const Icon(Icons.palette_outlined),
                color: widget.theme.uiText,
                onPressed: _pickTheme,
              ),
            ),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    Strings.appTitle,
                    style: TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                      color: widget.theme.uiText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    Strings.tagline,
                    style: TextStyle(
                      fontSize: 15,
                      letterSpacing: 3,
                      color: widget.theme.uiText.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 44),
                  FilledButton(
                    key: const Key('play'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(200, 54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    onPressed: _play,
                    child: Text(
                      Strings.play,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (_resumable != null) ...[
                    const SizedBox(height: 14),
                    OutlinedButton(
                      key: const Key('resume'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(200, 48),
                        foregroundColor: widget.theme.uiText,
                        side: BorderSide(
                          color: widget.theme.uiText.withValues(alpha: 0.4),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      onPressed: () => _openController(
                        GameSessionController(
                          initial: _resumable!,
                          store: widget.store,
                        ),
                      ),
                      child: Text(Strings.resume),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
