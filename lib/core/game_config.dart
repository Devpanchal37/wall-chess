import 'player.dart';

/// Immutable match configuration (docs/rules.md §2).
class GameConfig {
  final int playerCount; // 2 or 4
  final PlayerId startingPlayer;

  const GameConfig({
    required this.playerCount,
    this.startingPlayer = PlayerId.p1,
  }) : assert(playerCount == 2 || playerCount == 4);

  /// R-3: 10 walls each in 2P, 5 each in 4P.
  int get wallsPerPlayer => playerCount == 2 ? 10 : 5;

  /// R-4: turn order. 4P is clockwise by seat: S, W, N, E.
  List<PlayerId> get seatOrder => playerCount == 2
      ? const [PlayerId.p1, PlayerId.p2]
      : const [PlayerId.p1, PlayerId.p3, PlayerId.p2, PlayerId.p4];

  @override
  bool operator ==(Object other) =>
      other is GameConfig &&
      other.playerCount == playerCount &&
      other.startingPlayer == startingPlayer;

  @override
  int get hashCode => Object.hash(playerCount, startingPlayer);
}
