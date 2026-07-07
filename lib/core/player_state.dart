import 'cell.dart';
import 'player.dart';

/// One player's pawn position and remaining walls.
class PlayerState {
  final PlayerId id;
  final Cell pawn;
  final int wallsLeft;

  const PlayerState({
    required this.id,
    required this.pawn,
    required this.wallsLeft,
  });

  PlayerState copyWith({Cell? pawn, int? wallsLeft}) => PlayerState(
    id: id,
    pawn: pawn ?? this.pawn,
    wallsLeft: wallsLeft ?? this.wallsLeft,
  );

  @override
  bool operator ==(Object other) =>
      other is PlayerState &&
      other.id == id &&
      other.pawn == pawn &&
      other.wallsLeft == wallsLeft;

  @override
  int get hashCode => Object.hash(id, pawn, wallsLeft);

  @override
  String toString() => '${id.name}@$pawn(walls:$wallsLeft)';
}
