import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/apply_result.dart';
import 'package:wall_chess/core/game_codec.dart';
import 'package:wall_chess/core/game_config.dart';
import 'package:wall_chess/core/game_engine.dart';
import 'package:wall_chess/core/game_state.dart';
import 'package:wall_chess/core/notation.dart';
import 'package:wall_chess/core/player.dart';

import 'support/fixtures.dart';

GameState playTokens(GameState s, List<String> tokens) {
  var state = s;
  for (final t in tokens) {
    state =
        (GameEngine.tryApply(state, Notation.parseMove(t)) as Applied).state;
  }
  return state;
}

void main() {
  test('E-23 fresh game round-trips', () {
    final s = GameEngine.newGame(const GameConfig(playerCount: 2));
    expectSameState(GameCodec.fromJson(GameCodec.toJson(s)), s);
  });

  test(
    'E-23 mid-game with pawn moves and walls round-trips (via JSON text)',
    () {
      final s = playTokens(
        GameEngine.newGame(const GameConfig(playerCount: 2)),
        ['e2', 'e8', 'e4h', 'c6v'],
      );
      final text = jsonEncode(GameCodec.toJson(s));
      final decoded = GameCodec.fromJson(
        jsonDecode(text) as Map<String, Object?>,
      );
      expectSameState(decoded, s);
      expect(decoded.playerById(PlayerId.p1).wallsLeft, 9);
      expect(decoded.playerById(PlayerId.p2).wallsLeft, 9);
    },
  );

  test('E-23 4P game with startingPlayer preserved', () {
    final s = playTokens(
      GameEngine.newGame(
        const GameConfig(playerCount: 4, startingPlayer: PlayerId.p2),
      ),
      ['e8', 'h5'],
    ); // p2 then p4 (seat order from p2: p2,p4,p1,p3)
    final decoded = GameCodec.fromJson(GameCodec.toJson(s));
    expectSameState(decoded, s);
  });

  test('corrupt saves throw FormatException', () {
    final good = GameCodec.toJson(
      GameEngine.newGame(const GameConfig(playerCount: 2)),
    );

    final badVersion = Map<String, Object?>.from(good)..['schemaVersion'] = 2;
    expect(() => GameCodec.fromJson(badVersion), throwsFormatException);

    final badToken = Map<String, Object?>.from(good)..['history'] = ['zz9'];
    expect(() => GameCodec.fromJson(badToken), throwsFormatException);

    final illegalMove = Map<String, Object?>.from(good)..['history'] = ['e5'];
    expect(() => GameCodec.fromJson(illegalMove), throwsFormatException);

    final noConfig = Map<String, Object?>.from(good)..remove('config');
    expect(() => GameCodec.fromJson(noConfig), throwsFormatException);
  });
}
