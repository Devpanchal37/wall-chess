import 'game_state.dart';
import 'reject_reason.dart';

/// Outcome of GameEngine.tryApply: the new state, or why it was refused.
sealed class ApplyResult {
  const ApplyResult();
}

class Applied extends ApplyResult {
  final GameState state;
  const Applied(this.state);
}

class Rejected extends ApplyResult {
  final RejectReason reason;
  const Rejected(this.reason);
}
