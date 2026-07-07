import 'cell.dart';
import 'move.dart';
import 'wall.dart';

/// Move notation per docs/rules.md §1: pawn 'e2', wall 'e3h'.
class Notation {
  static String moveToString(Move m) => switch (m) {
    PawnMove(:final to) => to.toString(),
    WallMove(:final wall) => wall.toString(),
  };

  static Move parseMove(String s) => switch (s.length) {
    2 => PawnMove(Cell.parse(s)),
    3 => WallMove(Wall.parse(s)),
    _ => throw FormatException('Invalid move: $s'),
  };
}
