/// Board-wide constants and directions. See docs/rules.md §1.
const int kBoardSize = 9;
const int kAnchorMax = 7;

enum Dir { north, south, east, west }

extension DirX on Dir {
  int get dc => switch (this) {
    Dir.east => 1,
    Dir.west => -1,
    Dir.north || Dir.south => 0,
  };

  int get dr => switch (this) {
    Dir.north => 1,
    Dir.south => -1,
    Dir.east || Dir.west => 0,
  };

  List<Dir> get perpendicular => switch (this) {
    Dir.north || Dir.south => const [Dir.east, Dir.west],
    Dir.east || Dir.west => const [Dir.north, Dir.south],
  };
}
