import 'dart:ui';

import '../render3d/math/vec3.dart';

/// A complete color palette for the board, pieces and UI. The single source of
/// every color in the game (locked decision #4). Immutable and const so themes
/// can be swapped at runtime and compared cheaply.
class GameTheme {
  final String id; // stable key for persistence
  final String name; // display name
  final Brightness brightness; // drives the Material light/dark scheme

  final Color boardBase; // board frame
  final Color tileLight; // checker light square
  final Color tileDark; // checker dark square
  final Color wall;
  final Color pawnRed; // p1
  final Color pawnIvory; // p2
  final Color pawnBlue; // p3
  final Color pawnGreen; // p4
  final Color felt; // base underlay
  final Color bgTop; // background gradient
  final Color bgBottom;
  final Color shadow; // blob shadow under pieces
  final Color highlight; // legal-move glow disc
  final Color ghostOk; // placeable ghost wall
  final Color ghostBad; // illegal ghost wall
  final Color uiText; // primary on-background text

  const GameTheme({
    required this.id,
    required this.name,
    required this.brightness,
    required this.boardBase,
    required this.tileLight,
    required this.tileDark,
    required this.wall,
    required this.pawnRed,
    required this.pawnIvory,
    required this.pawnBlue,
    required this.pawnGreen,
    required this.felt,
    required this.bgTop,
    required this.bgBottom,
    required this.shadow,
    required this.highlight,
    required this.ghostOk,
    required this.ghostBad,
    required this.uiText,
  });

  /// Warm wooden classic — the default (light) theme.
  static const wood = GameTheme(
    id: 'wood',
    name: 'Warm Wood',
    brightness: Brightness.light,
    boardBase: Color(0xFF8B5A2B),
    tileLight: Color(0xFFE8D5B0),
    tileDark: Color(0xFFD9BC8F),
    wall: Color(0xFFC89F65),
    pawnRed: Color(0xFFA93F2E),
    pawnIvory: Color(0xFFF2EBDC),
    pawnBlue: Color(0xFF3E6990),
    pawnGreen: Color(0xFF5A7A4D),
    felt: Color(0xFF2E4A3B),
    bgTop: Color(0xFFD9C7A8),
    bgBottom: Color(0xFFC4AD8C),
    shadow: Color(0x3C000000),
    highlight: Color(0x9067B26C),
    ghostOk: Color(0xA06FBF73),
    ghostBad: Color(0xA0C05548),
    uiText: Color(0xFF3A2A18),
  );

  /// Midnight — a cool blue-slate dark theme. Tiles stay mid-toned so the
  /// board reads against the near-black background after Lambert shading.
  static const midnight = GameTheme(
    id: 'midnight',
    name: 'Midnight',
    brightness: Brightness.dark,
    boardBase: Color(0xFF2B303B),
    tileLight: Color(0xFF3E4757),
    tileDark: Color(0xFF323A49),
    wall: Color(0xFF8B95A7),
    pawnRed: Color(0xFFE85D4E),
    pawnIvory: Color(0xFFEBE4D6),
    pawnBlue: Color(0xFF56A7E6),
    pawnGreen: Color(0xFF6FB86E),
    felt: Color(0xFF0B0D11),
    bgTop: Color(0xFF171A21),
    bgBottom: Color(0xFF0E1014),
    shadow: Color(0x55000000),
    highlight: Color(0xAA5BE59A),
    ghostOk: Color(0xC05BE59A),
    ghostBad: Color(0xC0E5674F),
    uiText: Color(0xFFE7EAF0),
  );

  /// Ember — a warm dark theme: deep walnut board with amber accents, the
  /// night-time counterpart of Warm Wood.
  static const ember = GameTheme(
    id: 'ember',
    name: 'Ember',
    brightness: Brightness.dark,
    boardBase: Color(0xFF3A2C20),
    tileLight: Color(0xFF5C4733),
    tileDark: Color(0xFF4A3826),
    wall: Color(0xFFC0904F),
    pawnRed: Color(0xFFE0553F),
    pawnIvory: Color(0xFFF0E7D2),
    pawnBlue: Color(0xFF5B94C4),
    pawnGreen: Color(0xFF7BA55F),
    felt: Color(0xFF120C08),
    bgTop: Color(0xFF241C16),
    bgBottom: Color(0xFF150F0A),
    shadow: Color(0x55000000),
    highlight: Color(0xAAF0C86A),
    ghostOk: Color(0xC08FCF7A),
    ghostBad: Color(0xC0E0553F),
    uiText: Color(0xFFF0E7D2),
  );

  static const List<GameTheme> all = [wood, midnight, ember];

  static GameTheme byId(String id) =>
      all.firstWhere((t) => t.id == id, orElse: () => wood);
}

/// Directional lighting for the software renderer. Not part of the theme —
/// the light source is the same regardless of palette.
class Shading {
  static const double ambient = 0.55;
  static const double diffuse = 0.45;
  static final Vec3 lightDir = const Vec3(0.4, 1, 0.35).normalized;
}
