import 'package:flutter/material.dart';

import '../core/cell.dart';
import '../core/player.dart';
import '../core/wall.dart';
import '../render3d/camera.dart';
import '../render3d/picking.dart';
import '../render3d/render_model.dart';
import '../render3d/scene.dart';
import '../render3d/scene_painter.dart';

/// The 3D board view. Move mode: one-finger drag orbits, tap picks a cell.
/// Wall mode: drag/tap moves the ghost wall (with orientation hysteresis),
/// double-tap places it. Pinch always zooms. Double-tap outside wall mode
/// resets the camera. When [facingSeat] changes the camera swoops to that
/// seat's viewing angle (pass-and-play auto-facing).
class BoardViewport extends StatefulWidget {
  const BoardViewport({
    super.key,
    required this.model,
    this.wallMode = false,
    this.facingSeat,
    this.onCellTap,
    this.onGhostMove,
    this.onWallConfirm,
  });

  final RenderModel model;
  final bool wallMode;

  /// Seat the camera should face (pass-and-play). Null disables auto-facing so
  /// the players' own camera angle is left alone (e.g. vs-AI).
  final PlayerId? facingSeat;
  final ValueChanged<Cell>? onCellTap;
  final ValueChanged<Wall>? onGhostMove;
  final VoidCallback? onWallConfirm;

  @override
  State<BoardViewport> createState() => _BoardViewportState();
}

class _BoardViewportState extends State<BoardViewport>
    with SingleTickerProviderStateMixin {
  final OrbitCamera _camera = OrbitCamera();
  late final AnimationController _swoop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );
  double _swoopStart = 0;
  double _swoopDelta = 0;
  double _lastScale = 1;
  Size _size = Size.zero;

  @override
  void initState() {
    super.initState();
    _swoop.addListener(() {
      final t = Curves.easeInOutCubic.transform(_swoop.value);
      _camera.faceAzimuth(_swoopStart + _swoopDelta * t);
    });
  }

  @override
  void didUpdateWidget(BoardViewport old) {
    super.didUpdateWidget(old);
    final seat = widget.facingSeat;
    if (seat != null && seat != old.facingSeat) _swoopTo(seat);
  }

  void _swoopTo(PlayerId seat) {
    _swoopStart = _camera.azimuthDeg;
    _swoopDelta = shortestAngleDeltaDeg(
      _camera.azimuthDeg,
      seatAzimuthDeg(seat),
    );
    if (_swoopDelta.abs() < 0.5) return; // already facing the seat
    _swoop.forward(from: 0);
  }

  @override
  void dispose() {
    _swoop.dispose();
    _camera.dispose();
    super.dispose();
  }

  void _pickGhost(Offset local) {
    final wall = Picking.pickWall(
      _camera,
      local,
      _size,
      previous: widget.model.ghost?.$1.o,
    );
    if (wall != null) widget.onGhostMove?.call(wall);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _size = constraints.biggest;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onDoubleTap: () {
            if (widget.wallMode) {
              widget.onWallConfirm?.call(); // double-tap places the wall
            } else {
              _camera.reset();
            }
          },
          onTapUp: (d) {
            if (widget.wallMode) {
              _pickGhost(d.localPosition);
            } else {
              final cell = Picking.pickCell(_camera, d.localPosition, _size);
              if (cell != null) widget.onCellTap?.call(cell);
            }
          },
          onScaleStart: (_) {
            _lastScale = 1;
            _swoop.stop(); // a manual gesture cancels an in-flight swoop
          },
          onScaleUpdate: (d) {
            if (d.pointerCount >= 2) {
              final delta = d.scale / _lastScale;
              _lastScale = d.scale;
              if (delta != 0) _camera.zoomBy(1 / delta);
            } else if (widget.wallMode) {
              _pickGhost(d.localFocalPoint);
            } else {
              _camera.orbitBy(
                -d.focalPointDelta.dx * 0.4,
                d.focalPointDelta.dy * 0.3,
              );
            }
          },
          child: RepaintBoundary(
            child: SizedBox.expand(
              child: CustomPaint(
                painter: ScenePainter(
                  objects: buildSceneFrom(widget.model),
                  camera: _camera,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
