import 'board.dart';

enum WallOrientation { horizontal, vertical }

/// A wall anchored at lattice point (x, y), both 0..7. Notation: anchor col
/// 'a'..'h', anchor row '1'..'8', suffix 'h'/'v'; e3h == Wall(4, 2, horizontal).
/// See docs/rules.md §1.
class Wall {
  final int x;
  final int y;
  final WallOrientation o;

  const Wall(this.x, this.y, this.o);

  bool get onBoard => x >= 0 && x <= kAnchorMax && y >= 0 && y <= kAnchorMax;

  static Wall parse(String s) {
    if (s.length != 3) throw FormatException('Invalid wall: $s');
    final x = s.codeUnitAt(0) - 0x61; // 'a'
    final y = s.codeUnitAt(1) - 0x31; // '1'
    final o = switch (s[2]) {
      'h' => WallOrientation.horizontal,
      'v' => WallOrientation.vertical,
      _ => throw FormatException('Invalid wall: $s'),
    };
    final wall = Wall(x, y, o);
    if (!wall.onBoard) throw FormatException('Invalid wall: $s');
    return wall;
  }

  @override
  bool operator ==(Object other) =>
      other is Wall && other.x == x && other.y == y && other.o == o;

  @override
  int get hashCode => Object.hash(x, y, o);

  @override
  String toString() =>
      '${String.fromCharCode(0x61 + x)}${y + 1}'
      '${o == WallOrientation.horizontal ? 'h' : 'v'}';
}
