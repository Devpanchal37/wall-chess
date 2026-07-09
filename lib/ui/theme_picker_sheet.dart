import 'package:flutter/material.dart';

import 'strings.dart';
import 'theme.dart';

/// Bottom sheet listing the available [GameTheme]s with a live swatch preview.
/// Returns the chosen theme via Navigator.pop (null if dismissed).
class ThemePickerSheet extends StatelessWidget {
  const ThemePickerSheet({super.key, required this.current});

  final GameTheme current;

  static Future<GameTheme?> show(BuildContext context, GameTheme current) =>
      showModalBottomSheet<GameTheme>(
        context: context,
        builder: (_) => ThemePickerSheet(current: current),
      );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Row(
                children: [
                  Text(
                    Strings.theme,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
            for (final t in GameTheme.all) _row(context, t),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, GameTheme t) {
    final selected = t.id == current.id;
    return ListTile(
      key: Key('theme_${t.id}'),
      onTap: () => Navigator.of(context).pop(t),
      leading: _swatches(t),
      title: Text(t.name),
      trailing: selected ? const Icon(Icons.check_circle) : null,
      selected: selected,
    );
  }

  Widget _swatches(GameTheme t) {
    Widget dot(Color c) => Container(
      width: 16,
      height: 16,
      margin: const EdgeInsets.only(right: 2),
      decoration: BoxDecoration(
        color: c,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.black12),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        dot(t.bgBottom),
        dot(t.tileLight),
        dot(t.wall),
        dot(t.pawnRed),
        dot(t.pawnIvory),
      ],
    );
  }
}
