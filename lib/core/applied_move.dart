import 'move.dart';
import 'player.dart';

/// A move that was applied, tagged with who made it (powers undo + notation).
class AppliedMove {
  final PlayerId player;
  final Move move;

  const AppliedMove(this.player, this.move);

  @override
  bool operator ==(Object other) =>
      other is AppliedMove && other.player == player && other.move == move;

  @override
  int get hashCode => Object.hash(player, move);

  @override
  String toString() => '${player.name}:$move';
}
