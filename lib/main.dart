import 'package:flutter/material.dart';

import 'persistence/save_game_store.dart';
import 'persistence/theme_store.dart';
import 'ui/home_screen.dart';
import 'ui/theme.dart';

void main() {
  runApp(const WallChessApp());
}

class WallChessApp extends StatefulWidget {
  const WallChessApp({super.key});

  @override
  State<WallChessApp> createState() => _WallChessAppState();
}

class _WallChessAppState extends State<WallChessApp> {
  final ThemeStore _themeStore = ThemeStore();
  GameTheme _theme = GameTheme.wood;

  @override
  void initState() {
    super.initState();
    _themeStore.load().then((t) {
      if (mounted) setState(() => _theme = t);
    });
  }

  Future<void> _setTheme(GameTheme t) async {
    setState(() => _theme = t);
    await _themeStore.save(t);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wall Chess',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _theme.boardBase,
          brightness: _theme.brightness,
        ),
        scaffoldBackgroundColor: _theme.bgTop,
      ),
      home: HomeScreen(
        store: SaveGameStore(),
        theme: _theme,
        onThemeChanged: _setTheme,
      ),
    );
  }
}
