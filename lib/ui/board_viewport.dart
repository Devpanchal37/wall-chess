import 'package:flutter/material.dart';

import '../core/cell.dart';
import '../core/wall.dart';
import '../render3d/camera.dart';
import '../render3d/picking.dart';
import '../render3d/render_model.dart';
import '../render3d/scene.dart';
import '../render3d/scene_painter.dart';

/// The 3D board view. Move mode: one-finger drag orbits, tap picks a cell.
/// Wall mode: drag/tap moves the ghost wall (with orientation hysteresis).
/// Pinch always zooms; double-tap resets the camera.
class BoardViewport extends StatefulWidget {
  const BoardViewport({
    super.key,
    required this.model,
    this.wallMode = false,
    this.onCellTap,
    this.onGhostMove,
  });

  final RenderModel model;
  final bool wallMode;
  final ValueChanged<Cell>? onCellTap;
  final ValueChanged<Wall>? onGhostMove;

  @override
  State<BoardViewport> createState() => _BoardViewportState();
}

class _BoardViewportState extends State<BoardViewport> {
  final OrbitCamera _camera = OrbitCamera();
  double _lastScale = 1;
  Size _size = Size.zero;

  @override
  void dispose() {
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
          onDoubleTap: _camera.reset,
          onTapUp: (d) {
            if (widget.wallMode) {
              _pickGhost(d.localPosition);
            } else {
              final cell = Picking.pickCell(_camera, d.localPosition, _size);
              if (cell != null) widget.onCellTap?.call(cell);
            }
          },
          onScaleStart: (_) => _lastScale = 1,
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
