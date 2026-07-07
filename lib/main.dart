import 'package:flutter/material.dart';

import 'persistence/save_game_store.dart';
import 'ui/home_screen.dart';
import 'ui/theme.dart';

void main() {
  runApp(const WallChessApp());
}

class WallChessApp extends StatelessWidget {
  const WallChessApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wall Chess',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: WoodTheme.boardBase),
        scaffoldBackgroundColor: WoodTheme.bgTop,
      ),
      home: HomeScreen(store: SaveGameStore()),
    );
  }
}
