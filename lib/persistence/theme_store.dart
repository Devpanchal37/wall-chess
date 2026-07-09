import 'package:shared_preferences/shared_preferences.dart';

import '../ui/theme.dart';

/// Persists the player's chosen [GameTheme] by its stable id. Defaults to the
/// wood theme when nothing is saved or the id is unknown.
class ThemeStore {
  static const prefsKey = 'wall_chess_theme_v1';

  Future<void> save(GameTheme theme) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefsKey, theme.id);
  }

  Future<GameTheme> load() async {
    final prefs = await SharedPreferences.getInstance();
    return GameTheme.byId(prefs.getString(prefsKey) ?? GameTheme.wood.id);
  }
}
