import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/move.dart';
import '../../core/player.dart';
import '../../core/player_state.dart';
import '../../render3d/render_model.dart';
import '../board_viewport.dart';
import '../strings.dart';
import '../theme.dart';
import 'game_session_controller.dart';

/// The playable game: 3D viewport + HUD + turn banner + win overlay
/// (docs/ux-flows.md game screen layout).
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.controller,
    this.theme = GameTheme.wood,
    this.names = const {},
  });

  final GameSessionController controller;
  final GameTheme theme;

  /// Custom display name per seat (pass-and-play). Falls back to the default
  /// color names when a seat is absent.
  final Map<PlayerId, String> names;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500), // gentler, more tactile motion
  );
  int _seenSeq = 0;

  /// Which seat the board is currently facing. Lags [c.state.toMove] on purpose:
  /// it updates only AFTER the move animation lands (+ a short beat), so the
  /// piece finishes hopping before the board rotates to the next player.
  PlayerId? _facingSeat;
  Timer? _facingTimer;
  static const _facingGap = Duration(milliseconds: 220);

  GameSessionController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    c.addListener(_onSession);
    _anim.addListener(() => setState(() {}));
    _anim.addStatusListener(_onAnimStatus);
    _seenSeq = c.animSeq;
    _facingSeat = _targetSeat();
  }

  @override
  void dispose() {
    _facingTimer?.cancel();
    c.removeListener(_onSession);
    _anim.dispose();
    super.dispose();
  }

  PlayerId? _targetSeat() => c.isVsAi ? null : c.state.toMove;

  void _onSession() {
    if (c.animSeq != _seenSeq) {
      final animate = c.animSeq > _seenSeq; // a move was applied (not a reset)
      _seenSeq = c.animSeq;
      if (animate) {
        // A hop/rise plays now; the board keeps facing the mover until it lands
        // (see _onAnimStatus). Don't touch _facingSeat here.
        _anim.forward(from: 0);
      } else {
        _syncFacingNow(); // rematch reset animSeq to 0
      }
    } else {
      _syncFacingNow(); // undo / selection / ghost — no hop to wait for
    }
    setState(() {});
  }

  /// After a move lands, wait a beat then rotate to the next player.
  void _onAnimStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _facingTimer?.cancel();
    _facingTimer = Timer(_facingGap, () {
      if (!mounted) return;
      final target = _targetSeat();
      if (target != _facingSeat) setState(() => _facingSeat = target);
    });
  }

  void _syncFacingNow() {
    final target = _targetSeat();
    if (target != _facingSeat) {
      _facingTimer?.cancel();
      _facingSeat = target;
    }
  }

  RenderModel _model() {
    PawnHop? hop;
    WallRise? rise;
    final applied = c.lastApplied;
    if (_anim.isAnimating && applied != null) {
      final t = Curves.easeOutCubic.transform(_anim.value);
      switch (applied.move) {
        case PawnMove(:final to):
          final from = c.lastPawnFrom;
          if (from != null) {
            hop = PawnHop(
              player: applied.player,
              from: from,
              to: to,
              progress: t,
            );
          }
        case WallMove(:final wall):
          rise = WallRise(wall: wall, progress: t);
      }
    }
    return RenderModel(
      state: c.state,
      highlights: c.legalDests,
      ghost: c.ghost,
      hop: hop,
      rise: rise,
      theme: widget.theme,
    );
  }

  /// Leaves to Home, confirming first if a game is in progress (the game is
  /// auto-saved, so leaving is non-destructive — docs/ux-flows.md).
  Future<void> _attemptLeave() async {
    if (c.phase != SessionPhase.gameOver) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          key: const Key('leaveDialog'),
          title: Text(Strings.leaveTitle),
          content: Text(Strings.leaveBody),
          actions: [
            TextButton(
              key: const Key('stay'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(Strings.stay),
            ),
            FilledButton(
              key: const Key('leaveConfirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(Strings.leave),
            ),
          ],
        ),
      );
      if (leave != true) return;
    }
    // Direct pop bypasses this screen's PopScope (which we use to intercept
    // system-back); maybePop would just re-trigger the interception.
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final over = c.phase == SessionPhase.gameOver;
    return PopScope(
      // Free to leave once the game is over; otherwise intercept the Android
      // system-back to confirm first.
      canPop: over,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _attemptLeave();
      },
      child: Scaffold(
        backgroundColor: widget.theme.bgBottom,
        body: Stack(
          children: [
            IgnorePointer(
              ignoring: c.thinking, // board is inert while the AI moves
              child: BoardViewport(
                model: _model(),
                wallMode: c.phase == SessionPhase.wallGhost,
                // Lagged so the board rotates only after the move lands
                // (pass-and-play only; null in vs-AI keeps the human's angle).
                facingSeat: _facingSeat,
                onCellTap: c.tapCell,
                onGhostMove: c.moveGhost,
                onWallConfirm: c.confirmGhost,
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  _topHud(),
                  if (c.thinking) _thinkingChip(),
                  if (!over && !c.thinking) _turnBanner(),
                  const Spacer(),
                  if (!over) _bottomBar(),
                ],
              ),
            ),
            if (over) _winOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _thinkingChip() {
    return Container(
      key: const Key('thinkingChip'),
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white54,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 8),
          Text('${Strings.computer} ${Strings.thinking}'),
        ],
      ),
    );
  }

  Widget _topHud() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          IconButton(
            key: const Key('back'),
            tooltip: Strings.home,
            icon: const Icon(Icons.arrow_back),
            onPressed: _attemptLeave,
          ),
          _playerChip(c.state.players.first),
          const Spacer(),
          _playerChip(c.state.players.last),
        ],
      ),
    );
  }

  Widget _playerChip(PlayerState p) {
    final active = c.state.toMove == p.id && c.state.winner == null;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: active ? Colors.white70 : Colors.white38,
        borderRadius: BorderRadius.circular(20),
        border: active ? Border.all(color: Colors.brown, width: 2) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(radius: 7, backgroundColor: _colorOf(p.id)),
          const SizedBox(width: 6),
          Text(
            _name(p.id),
            style: TextStyle(
              fontWeight: active ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.view_agenda, size: 14, color: Colors.brown),
          Text(Strings.wallsLeft(p.wallsLeft)),
        ],
      ),
    );
  }

  Color _colorOf(PlayerId id) => switch (id) {
    PlayerId.p1 => widget.theme.pawnRed,
    PlayerId.p2 => widget.theme.pawnIvory,
    PlayerId.p3 => widget.theme.pawnBlue,
    PlayerId.p4 => widget.theme.pawnGreen,
  };

  String _name(PlayerId id) => widget.names[id] ?? Strings.playerName(id);

  Widget _turnBanner() {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white54,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        Strings.turnOf(_name(c.state.toMove)),
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _bottomBar() {
    final inWallMode = c.phase == SessionPhase.wallGhost;
    final ghostLegal = c.ghost?.$2 ?? false;
    final wallsLeft = c.state.playerById(c.state.toMove).wallsLeft;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            key: const Key('undo'),
            tooltip: Strings.undo,
            icon: const Icon(Icons.undo),
            onPressed: c.canUndo ? c.undo : null,
          ),
          if (inWallMode) ...[
            TextButton(
              key: const Key('cancelWall'),
              onPressed: c.exitWallMode,
              child: Text(Strings.cancelWall),
            ),
            FilledButton(
              key: const Key('confirmWall'),
              onPressed: ghostLegal ? c.confirmGhost : null,
              child: Text(Strings.confirmWall),
            ),
          ] else
            FilledButton.tonalIcon(
              key: const Key('wallMode'),
              onPressed: wallsLeft > 0 ? c.enterWallMode : null,
              icon: const Icon(Icons.view_agenda),
              label: Text(Strings.wallMode),
            ),
        ],
      ),
    );
  }

  Widget _winOverlay() {
    final winner = c.state.winner!;
    return Container(
      key: const Key('winOverlay'),
      color: Colors.black54,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            Strings.wins(_name(winner)),
            style: const TextStyle(
              fontSize: 30,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            Strings.movesCount(c.state.history.length),
            style: const TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('rematch'),
            onPressed: c.rematch,
            child: Text(Strings.rematch),
          ),
          const SizedBox(height: 8),
          TextButton(
            key: const Key('home'),
            onPressed: () => Navigator.of(context).maybePop(),
            child: Text(
              Strings.home,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
