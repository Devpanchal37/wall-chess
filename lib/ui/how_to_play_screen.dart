import 'package:flutter/material.dart';

import 'strings.dart';
import 'theme.dart';

/// A single instruction section: an icon, a heading, and bullet points.
class _Section {
  final IconData icon;
  final String title;
  final List<String> points;

  const _Section(this.icon, this.title, this.points);
}

/// A scrollable reference covering both the Quoridor rules and this app's
/// controls (the gestures a new player can't guess — double-tap to place a
/// wall, pinch to zoom, etc.). Reached from the home screen; a fuller
/// interactive tutorial is planned for P6.
class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key, this.theme = GameTheme.wood});

  final GameTheme theme;

  static const List<_Section> _sections = [
    _Section(Icons.flag_outlined, 'The goal', [
      'Race your pawn to the far side of the board — first one across wins.',
      'Red starts at the bottom and aims for the top row; Ivory starts at the '
          'top and aims for the bottom.',
    ]),
    _Section(Icons.swap_horiz, 'Your turn — do ONE thing', [
      'Move your pawn one square, OR',
      'Place a wall to slow your opponent down.',
    ]),
    _Section(Icons.directions_walk, 'Moving your pawn', [
      'Tap your pawn — the squares you can reach light up green.',
      'Tap a glowing square to move there (one step up, down, left or right).',
      'Face-to-face with the opponent? You can jump straight over them.',
      'If a wall or the board edge is right behind them, you jump diagonally '
          'to the side instead.',
    ]),
    _Section(Icons.grid_4x4, 'Walls', [
      'You get 10 walls. Each one spans two squares and blocks movement '
          'across it.',
      'Walls slow the opponent — but you can never fully trap anyone. A wall '
          'that would leave any player with no path to their goal is not '
          'allowed (it shows red).',
    ]),
    _Section(Icons.view_agenda_outlined, 'Placing a wall', [
      'Tap the "Wall" button.',
      'Drag the ghost wall to position it: green = allowed, red = not allowed.',
      'Double-tap the board to place it — or tap "Place".',
      'Tap "Cancel" to back out without placing.',
    ]),
    _Section(Icons.threed_rotation, 'Moving the camera', [
      'Drag one finger on the board to rotate around it.',
      'Pinch with two fingers to zoom in and out.',
      'Double-tap the board (when not placing a wall) to recentre the view.',
      'In pass-and-play the board turns to face whoever\'s turn it is.',
    ]),
    _Section(Icons.tune, 'Good to know', [
      'Undo: the ↩ button takes back your last move.',
      'Theme: tap the palette icon on the home screen to switch between Warm '
          'Wood, Midnight and Ember.',
      'Your game saves automatically — leave any time and tap Resume to '
          'pick up where you left off.',
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    final textColor = theme.uiText;
    return Scaffold(
      backgroundColor: theme.bgTop,
      appBar: AppBar(
        title: Text(Strings.howToPlay),
        backgroundColor: theme.bgBottom,
        foregroundColor: textColor,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        itemCount: _sections.length,
        separatorBuilder: (_, _) => const SizedBox(height: 20),
        itemBuilder: (context, i) => _sectionCard(_sections[i], textColor),
      ),
    );
  }

  Widget _sectionCard(_Section s, Color textColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(s.icon, color: theme.wall, size: 22),
            const SizedBox(width: 8),
            Text(
              s.title,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final p in s.points)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('•  ', style: TextStyle(fontSize: 15, color: textColor)),
                Expanded(
                  child: Text(
                    p,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.35,
                      color: textColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
