import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/game_codec.dart';
import '../core/game_state.dart';

/// Auto-save of the game in progress (R-17). Stores the GameCodec JSON in
/// shared_preferences; loading replays through the engine, so a corrupt or
/// tampered save can never produce an illegal state — it is discarded instead
/// (docs/architecture-hld.md error handling).
class SaveGameStore {
  static const prefsKey = 'wall_chess_save_v1';

  Future<void> save(GameState s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefsKey, jsonEncode(GameCodec.toJson(s)));
  }

  Future<GameState?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(prefsKey);
    if (raw == null) return null;
    try {
      return GameCodec.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } on Exception {
      await prefs.remove(prefsKey); // corrupt save: discard, never crash
      return null;
    }
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(prefsKey);
  }
}
