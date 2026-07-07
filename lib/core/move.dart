import 'cell.dart';
import 'wall.dart';

/// One turn action: move your pawn or place a wall (docs/rules.md R-5).
sealed class Move {
  const Move();
}

class PawnMove extends Move {
  final Cell to;

  const PawnMove(this.to);

  @override
  bool operator ==(Object other) => other is PawnMove && other.to == to;

  @override
  int get hashCode => Object.hash(PawnMove, to);

  @override
  String toString() => to.toString();
}

class WallMove extends Move {
  final Wall wall;

  const WallMove(this.wall);

  @override
  bool operator ==(Object other) => other is WallMove && other.wall == wall;

  @override
  int get hashCode => Object.hash(WallMove, wall);

  @override
  String toString() => wall.toString();
}
