import '../core/player.dart';

/// Every user-visible string (docs/ux-flows.md: centralized for future i18n).
class Strings {
  static const appTitle = 'Wall Chess';
  static const play = 'Play';
  static const resume = 'Resume game';
  static const undo = 'Undo';
  static const wallMode = 'Wall';
  static const confirmWall = 'Place';
  static const cancelWall = 'Cancel';
  static const rematch = 'Rematch';
  static const home = 'Home';

  static String playerName(PlayerId id) => switch (id) {
    PlayerId.p1 => 'Red',
    PlayerId.p2 => 'Ivory',
    PlayerId.p3 => 'Blue',
    PlayerId.p4 => 'Green',
  };

  static String turnOf(String name) => "$name's turn";
  static String wins(String name) => '$name wins! 🏆';
  static String movesCount(int n) => '$n moves';
  static String wallsLeft(int n) => '×$n';
}
