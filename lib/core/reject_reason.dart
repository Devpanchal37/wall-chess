/// Why a move was rejected. UI maps these to friendly strings; the engine
/// itself never carries display text (docs/lld-engine.md).
enum RejectReason {
  notYourTurn,
  gameOver,
  occupied,
  blockedByWall,
  noWallsLeft,
  wallOverlap,
  wallCross,
  wallOffBoard,
  wallSealsPlayer,
  invalidCell,
  notALegalDestination,
}
