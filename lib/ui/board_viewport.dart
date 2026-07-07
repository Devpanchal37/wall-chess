import 'package:flutter/material.dart';

import '../core/game_state.dart';
import '../render3d/camera.dart';
import '../render3d/scene.dart';
import '../render3d/scene_painter.dart';

/// The 3D board view: one-finger drag orbits, pinch zooms, double-tap resets.
/// Repaints only when the camera changes (ScenePainter listens to it).
class BoardViewport extends StatefulWidget {
  const BoardViewport({super.key, required this.state});

  final GameState state;

  @override
  State<BoardViewport> createState() => _BoardViewportState();
}

class _BoardViewportState extends State<BoardViewport> {
  final OrbitCamera _camera = OrbitCamera();
  double _lastScale = 1;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTap: _camera.reset,
      onScaleStart: (_) => _lastScale = 1,
      onScaleUpdate: (d) {
        if (d.pointerCount >= 2) {
          final delta = d.scale / _lastScale;
          _lastScale = d.scale;
          if (delta != 0) _camera.zoomBy(1 / delta);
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
              objects: buildScene(widget.state),
              camera: _camera,
            ),
          ),
        ),
      ),
    );
  }
}
