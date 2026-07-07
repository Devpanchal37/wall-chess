import 'board.dart';

/// A board cell (col, row), both 0..8. Algebraic form: 'a'..'i' + '1'..'9';
/// e1 == Cell(4, 0). See docs/rules.md §1.
class Cell {
  final int c;
  final int r;

  const Cell(this.c, this.r);

  bool get onBoard => c >= 0 && c < kBoardSize && r >= 0 && r < kBoardSize;

  Cell step(Dir d) => Cell(c + d.dc, r + d.dr);

  static Cell parse(String s) {
    if (s.length != 2) throw FormatException('Invalid cell: $s');
    final col = s.codeUnitAt(0) - 0x61; // 'a'
    final row = s.codeUnitAt(1) - 0x31; // '1'
    final cell = Cell(col, row);
    if (!cell.onBoard) throw FormatException('Invalid cell: $s');
    return cell;
  }

  @override
  bool operator ==(Object other) =>
      other is Cell && other.c == c && other.r == r;

  @override
  int get hashCode => c * kBoardSize + r;

  @override
  String toString() => '${String.fromCharCode(0x61 + c)}${r + 1}';
}
