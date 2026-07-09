import 'dart:async';
import 'dart:isolate';

import '../core/game_codec.dart';
import '../core/game_state.dart';
import '../core/move.dart';
import '../core/notation.dart';
import 'ai_engine.dart';
import 'ai_level.dart';

/// The AI's chosen move plus why (for the thinking indicator and eval logs).
class AiMoveResult {
  final Move move;
  final int evalScore;
  final int depth;
  final int elapsedMs;

  const AiMoveResult(this.move, this.evalScore, this.depth, this.elapsedMs);
}

/// Runs [AiEngine] off the UI thread in a long-lived isolate (docs/architecture
/// -hld.md threading). The state crosses the boundary as GameCodec JSON, so the
/// isolate only ever sees legal, replayable positions. [computeInline] runs the
/// same computation synchronously for tests and headless use.
class AiService {
  Isolate? _isolate;
  SendPort? _toWorker;
  final _ready = Completer<void>();
  final _pending = <int, Completer<AiMoveResult>>{};
  int _nextId = 0;

  static AiMoveResult computeInline(
    GameState s,
    AiLevel level, {
    int seed = 0,
    int timeBudgetMs = 1000,
  }) {
    final sw = Stopwatch()..start();
    final scored = AiEngine.chooseScored(
      s,
      level,
      seed: seed,
      timeBudgetMs: timeBudgetMs,
    );
    sw.stop();
    return AiMoveResult(
      scored.move,
      scored.score,
      scored.depth,
      sw.elapsedMilliseconds,
    );
  }

  Future<void> start() async {
    if (_isolate != null) return;
    final fromWorker = ReceivePort();
    _isolate = await Isolate.spawn(_workerMain, fromWorker.sendPort);
    fromWorker.listen((msg) {
      if (msg is SendPort) {
        _toWorker = msg;
        _ready.complete();
      } else if (msg is List) {
        final id = msg[0] as int;
        _pending
            .remove(id)
            ?.complete(
              AiMoveResult(
                Notation.parseMove(msg[1] as String),
                msg[2] as int,
                msg[3] as int,
                msg[4] as int,
              ),
            );
      }
    });
    await _ready.future;
  }

  Future<AiMoveResult> request(
    GameState s,
    AiLevel level, {
    int seed = 0,
    int timeBudgetMs = 1000,
  }) async {
    await start();
    final id = _nextId++;
    final completer = Completer<AiMoveResult>();
    _pending[id] = completer;
    _toWorker!.send([id, GameCodec.toJson(s), level.index, seed, timeBudgetMs]);
    return completer.future;
  }

  Future<void> dispose() async {
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _toWorker = null;
  }

  static void _workerMain(SendPort toMain) {
    final inbox = ReceivePort();
    toMain.send(inbox.sendPort);
    inbox.listen((msg) {
      final list = msg as List;
      final id = list[0] as int;
      final state = GameCodec.fromJson(
        (list[1] as Map).cast<String, Object?>(),
      );
      final level = AiLevel.values[list[2] as int];
      final result = computeInline(
        state,
        level,
        seed: list[3] as int,
        timeBudgetMs: list[4] as int,
      );
      toMain.send([
        id,
        Notation.moveToString(result.move),
        result.evalScore,
        result.depth,
        result.elapsedMs,
      ]);
    });
  }
}
