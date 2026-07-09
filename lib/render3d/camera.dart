import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../core/player.dart';
import 'math/mat4.dart';
import 'math/vec3.dart';

/// Azimuth (degrees) from which a seat views the board head-on — its home row
/// nearest the camera. Used for pass-and-play auto-facing (docs/ux-flows.md).
double seatAzimuthDeg(PlayerId id) => switch (id) {
  PlayerId.p1 => 0,
  PlayerId.p2 => 180,
  PlayerId.p3 => 90,
  PlayerId.p4 => 270,
};

/// Smallest signed rotation in degrees (-180..180] turning [from] into [to],
/// so a swoop always takes the short way around.
double shortestAngleDeltaDeg(double from, double to) {
  final d = (to - from) % 360;
  return d > 180 ? d - 360 : d;
}

/// Orbit camera around the board center (docs/lld-renderer.md Camera section).
/// Elevation clamped 20–70°, radius 9–20, fov 40°. Notifies on any change so
/// the viewport repaints only when the camera actually moves.
class OrbitCamera extends ChangeNotifier {
  static const double fovYDeg = 40, near = 1, far = 100;
  static const double _elMin = 20, _elMax = 70, _rMin = 9, _rMax = 20;
  static const double defaultAzimuthDeg = 0,
      defaultElevationDeg = 42,
      defaultRadius = 15;

  double _azimuthDeg = defaultAzimuthDeg;
  double _elevationDeg = defaultElevationDeg;
  double _radius = defaultRadius;
  final Vec3 target = const Vec3(0, 0, 0);

  double get azimuthDeg => _azimuthDeg;
  double get elevationDeg => _elevationDeg;
  double get radius => _radius;

  Vec3 get eye {
    final az = _azimuthDeg * math.pi / 180;
    final el = _elevationDeg * math.pi / 180;
    return target +
        Vec3(
          math.cos(el) * math.sin(az),
          math.sin(el),
          math.cos(el) * math.cos(az),
        ).scale(_radius);
  }

  void orbitBy(double dAzDeg, double dElDeg) {
    _azimuthDeg = (_azimuthDeg + dAzDeg) % 360;
    if (_azimuthDeg < 0) _azimuthDeg += 360;
    _elevationDeg = (_elevationDeg + dElDeg).clamp(_elMin, _elMax);
    notifyListeners();
  }

  void zoomBy(double factor) {
    _radius = (_radius * factor).clamp(_rMin, _rMax);
    notifyListeners();
  }

  void reset() =>
      setPose(az: defaultAzimuthDeg, el: defaultElevationDeg, r: defaultRadius);

  /// Sets any subset of the pose (azimuth normalized, elevation and radius
  /// clamped); omitted fields are left unchanged. Notifies once.
  void setPose({double? az, double? el, double? r}) {
    if (az != null) {
      _azimuthDeg = az % 360;
      if (_azimuthDeg < 0) _azimuthDeg += 360;
    }
    if (el != null) _elevationDeg = el.clamp(_elMin, _elMax);
    if (r != null) _radius = r.clamp(_rMin, _rMax);
    notifyListeners();
  }

  /// Sets the horizontal viewing angle only (elevation and zoom untouched) —
  /// the target for pass-and-play seat facing.
  void faceAzimuth(double deg) => setPose(az: deg);

  Mat4 viewMatrix() => Mat4.lookAt(eye, target, const Vec3(0, 1, 0));

  /// The 40° fov applies to the NARROWER viewport axis, so the board fits in
  /// portrait: for aspect < 1 the horizontal fov is 40° and the vertical fov
  /// widens accordingly (tanHalfY = tanHalf40 / aspect).
  double _tanHalfY(Size size) {
    final aspect = size.width / size.height;
    final tanHalf = math.tan(fovYDeg * math.pi / 180 / 2);
    return aspect >= 1 ? tanHalf : tanHalf / aspect;
  }

  Mat4 viewProjection(Size size) => Mat4.perspective(
    2 * math.atan(_tanHalfY(size)),
    size.width / size.height,
    near,
    far,
  ).multiply(viewMatrix());

  /// World point → screen pixels, or null when at/behind the camera plane.
  Offset? project(Vec3 world, Size size) {
    final (x, y, _, w) = viewProjection(size).transform4(world);
    if (w <= 0) return null;
    return Offset((x / w + 1) / 2 * size.width, (1 - y / w) / 2 * size.height);
  }

  /// Distance of a world point along the view direction (for depth sorting).
  double viewDepth(Vec3 world) {
    final forward = (target - eye).normalized;
    return (world - eye).dot(forward);
  }

  /// Picking ray through a screen point, built from the camera basis
  /// (no matrix inversion needed).
  ({Vec3 origin, Vec3 dir}) rayThrough(Offset screen, Size size) {
    final zAxis = (eye - target).normalized;
    final xAxis = const Vec3(0, 1, 0).cross(zAxis).normalized;
    final yAxis = zAxis.cross(xAxis);
    final tanHalfY = _tanHalfY(size);
    final aspect = size.width / size.height;
    final ndcX = 2 * screen.dx / size.width - 1;
    final ndcY = 1 - 2 * screen.dy / size.height;
    final dir =
        xAxis.scale(ndcX * tanHalfY * aspect) +
        yAxis.scale(ndcY * tanHalfY) +
        zAxis.scale(-1);
    return (origin: eye, dir: dir.normalized);
  }
}
