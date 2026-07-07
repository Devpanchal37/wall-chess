import 'dart:ui';

import '../render3d/math/vec3.dart';

/// Warm wooden palette + lighting — the single source of every color in the
/// game (locked decision #4 in the design notes). Renderer and UI both read from here.
class WoodTheme {
  static const boardBase = Color(0xFF8B5A2B); // walnut
  static const tileLight = Color(0xFFE8D5B0); // cream
  static const tileDark = Color(0xFFD9BC8F); // cream shaded
  static const wall = Color(0xFFC89F65); // oak
  static const pawnRed = Color(0xFFA93F2E);
  static const pawnIvory = Color(0xFFF2EBDC);
  static const pawnBlue = Color(0xFF3E6990);
  static const pawnGreen = Color(0xFF5A7A4D);
  static const felt = Color(0xFF2E4A3B);
  static const bgTop = Color(0xFFD9C7A8);
  static const bgBottom = Color(0xFFC4AD8C);
  static const shadow = Color(0x3C000000);
  static const highlight = Color(0x9067B26C); // legal-move glow disc
  static const ghostOk = Color(0xA06FBF73); // placeable ghost wall
  static const ghostBad = Color(0xA0C05548); // illegal ghost wall

  static const double ambient = 0.55;
  static const double diffuse = 0.45;
  static final Vec3 lightDir = const Vec3(0.4, 1, 0.35).normalized;
}
