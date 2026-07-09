import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/ai/ai_level.dart';
import 'package:wall_chess/ai/ai_service.dart';
import 'package:wall_chess/core/apply_result.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/notation.dart';

void main() {
  final opening = GameEngine.newGame(const GameConfig(playerCount: 2));

  test('computeInline returns a legal move with metadata, all levels', () {
    for (final level in AiLevel.values) {
      final r = AiService.computeInline(opening, level, timeBudgetMs: 100);
      expect(
        GameEngine.tryApply(opening, r.move),
        isA<Applied>(),
        reason: '$level move must be legal in the original state',
      );
      expect(r.elapsedMs, greaterThanOrEqualTo(0));
      expect(r.depth, greaterThanOrEqualTo(1));
    }
  });

  test('computeInline is deterministic per seed', () {
    final a = AiService.computeInline(opening, AiLevel.medium, seed: 3);
    final b = AiService.computeInline(opening, AiLevel.medium, seed: 3);
    expect(a.move, b.move);
    expect(a.evalScore, b.evalScore);
  });

  test('the JSON round-trip inside the service preserves legality', () {
    var s = opening;
    for (final t in ['e2', 'e8', 'e4h', 'c6v']) {
      s = (GameEngine.tryApply(s, Notation.parseMove(t)) as Applied).state;
    }
    final r = AiService.computeInline(s, AiLevel.easy, seed: 1);
    expect(GameEngine.tryApply(s, r.move), isA<Applied>());
  });
}
