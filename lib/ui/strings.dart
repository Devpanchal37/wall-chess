import '../core/player.dart';

/// Every user-visible string (docs/ux-flows.md: centralized for future i18n).
class Strings {
  static const appTitle = 'Wall Chess';
  static const tagline = 'QUORIDOR';
  static const play = 'Play';
  static const resume = 'Resume game';
  static const undo = 'Undo';
  static const wallMode = 'Wall';
  static const confirmWall = 'Place';
  static const cancelWall = 'Cancel';
  static const rematch = 'Rematch';
  static const home = 'Home';
  static const vsAi = 'vs Computer';
  static const passAndPlay = 'Pass & Play';
  static const easy = 'Easy';
  static const medium = 'Medium';
  static const hard = 'Hard';
  static const youFirst = 'You first';
  static const aiFirst = 'Computer first';
  static const start = 'Start';
  static const thinking = 'thinking…';
  static const computer = 'Computer';
  static const difficulty = 'Difficulty';
  static const opponent = 'Opponent';
  static const leaveTitle = 'Leave game?';
  static const leaveBody =
      'Your game is saved — you can resume it from the home screen.';
  static const leave = 'Leave';
  static const stay = 'Keep playing';
  static const theme = 'Theme';
  static const howToPlay = 'How to Play';
  static const players = 'Player names';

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
