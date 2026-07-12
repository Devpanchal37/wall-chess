import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wall_chess/ui/home_screen.dart';
import 'package:wall_chess/ui/theme.dart';

void main() {
  testWidgets('home screenshot', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(900, 1600);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: GameTheme.wood.boardBase,
            brightness: GameTheme.wood.brightness,
          ),
        ),
        home: const HomeScreen(theme: GameTheme.wood),
      ),
    );
    await t.pumpAndSettle();
    final b = t.firstRenderObject<RenderRepaintBoundary>(
      find.byType(RepaintBoundary),
    );
    final img = await b.toImage(pixelRatio: 1.0);
    final bytes = await img.toByteData(format: ImageByteFormat.png);
    File('docs/evidence/ux/home_new.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}
