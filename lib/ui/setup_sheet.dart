import 'package:flutter/material.dart';

import '../ai/ai_level.dart';
import '../core/player.dart';
import 'strings.dart';

/// The choices made before a game starts (docs/ux-flows.md setup sheet).
class GameSetup {
  final bool vsAi;
  final AiLevel level;
  final bool humanFirst;

  /// Custom names for pass-and-play (null → default color names).
  final String? p1Name;
  final String? p2Name;

  const GameSetup({
    required this.vsAi,
    required this.level,
    required this.humanFirst,
    this.p1Name,
    this.p2Name,
  });
}

/// Bottom sheet: opponent (AI/pass-and-play), difficulty, who moves first.
/// v1 is 2-player only; 4-player arrives in P5.
class SetupSheet extends StatefulWidget {
  const SetupSheet({super.key});

  static Future<GameSetup?> show(BuildContext context) =>
      showModalBottomSheet<GameSetup>(
        context: context,
        builder: (_) => const SetupSheet(),
      );

  @override
  State<SetupSheet> createState() => _SetupSheetState();
}

class _SetupSheetState extends State<SetupSheet> {
  bool _vsAi = true;
  AiLevel _level = AiLevel.medium;
  bool _humanFirst = true;
  final _p1 = TextEditingController();
  final _p2 = TextEditingController();

  @override
  void dispose() {
    _p1.dispose();
    _p2.dispose();
    super.dispose();
  }

  String? _trimmed(TextEditingController c) {
    final s = c.text.trim();
    return s.isEmpty ? null : s;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              Strings.opponent,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            _segment([
              _Opt(
                'modeAi',
                Strings.vsAi,
                _vsAi,
                () => setState(() => _vsAi = true),
              ),
              _Opt(
                'modePass',
                Strings.passAndPlay,
                !_vsAi,
                () => setState(() => _vsAi = false),
              ),
            ]),
            if (_vsAi) ...[
              const SizedBox(height: 16),
              Text(
                Strings.difficulty,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              _segment([
                _Opt(
                  'levelEasy',
                  Strings.easy,
                  _level == AiLevel.easy,
                  () => setState(() => _level = AiLevel.easy),
                ),
                _Opt(
                  'levelMedium',
                  Strings.medium,
                  _level == AiLevel.medium,
                  () => setState(() => _level = AiLevel.medium),
                ),
                _Opt(
                  'levelHard',
                  Strings.hard,
                  _level == AiLevel.hard,
                  () => setState(() => _level = AiLevel.hard),
                ),
              ]),
              const SizedBox(height: 16),
              _segment([
                _Opt(
                  'firstHuman',
                  Strings.youFirst,
                  _humanFirst,
                  () => setState(() => _humanFirst = true),
                ),
                _Opt(
                  'firstAi',
                  Strings.aiFirst,
                  !_humanFirst,
                  () => setState(() => _humanFirst = false),
                ),
              ]),
            ] else ...[
              const SizedBox(height: 16),
              Text(
                Strings.players,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              _nameField('nameP1', _p1, Strings.playerName(PlayerId.p1)),
              const SizedBox(height: 10),
              _nameField('nameP2', _p2, Strings.playerName(PlayerId.p2)),
            ],
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('startGame'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => Navigator.of(context).pop(
                GameSetup(
                  vsAi: _vsAi,
                  level: _level,
                  humanFirst: _humanFirst,
                  p1Name: _vsAi ? null : _trimmed(_p1),
                  p2Name: _vsAi ? null : _trimmed(_p2),
                ),
              ),
              child: Text(Strings.start, style: const TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nameField(String key, TextEditingController c, String hint) =>
      TextField(
        key: Key(key),
        controller: c,
        textCapitalization: TextCapitalization.words,
        maxLength: 16,
        decoration: InputDecoration(
          hintText: hint,
          isDense: true,
          counterText: '',
          border: const OutlineInputBorder(),
          prefixIcon: const Icon(Icons.person_outline, size: 20),
        ),
      );

  Widget _segment(List<_Opt> options) => Row(
    children: [
      for (final o in options)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: o.selected
                ? FilledButton(
                    key: Key(o.key),
                    onPressed: o.onTap,
                    child: Text(o.label),
                  )
                : OutlinedButton(
                    key: Key(o.key),
                    onPressed: o.onTap,
                    child: Text(o.label),
                  ),
          ),
        ),
    ],
  );
}

class _Opt {
  final String key;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Opt(this.key, this.label, this.selected, this.onTap);
}
