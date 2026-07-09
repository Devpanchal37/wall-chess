import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/core/player.dart';
import 'package:wall_chess/render3d/camera.dart';

void main() {
  test('seat azimuths put each home row nearest the camera', () {
    expect(seatAzimuthDeg(PlayerId.p1), 0);
    expect(seatAzimuthDeg(PlayerId.p2), 180);
    expect(seatAzimuthDeg(PlayerId.p3), 90);
    expect(seatAzimuthDeg(PlayerId.p4), 270);
  });

  test('shortest angle delta takes the short way around', () {
    expect(shortestAngleDeltaDeg(0, 180), 180);
    expect(shortestAngleDeltaDeg(350, 10), 20); // forward across 0
    expect(shortestAngleDeltaDeg(10, 350), -20); // backward across 0
    expect(shortestAngleDeltaDeg(90, 90), 0);
    expect(shortestAngleDeltaDeg(0, 270), -90); // 270 == -90 the short way
  });

  test('setPose sets az/el/r with normalization and clamping', () {
    final cam = OrbitCamera();
    cam.setPose(az: -90, el: 200, r: 999);
    expect(cam.azimuthDeg, 270); // normalized into 0..360
    expect(cam.elevationDeg, 70); // clamped to max
    expect(cam.radius, 20); // clamped to max
    cam.setPose(el: -10, r: 1);
    expect(cam.elevationDeg, 20); // clamped to min
    expect(cam.radius, 9); // clamped to min
    expect(cam.azimuthDeg, 270, reason: 'omitted fields are unchanged');
  });

  test('exposes the default pose constants', () {
    expect(OrbitCamera.defaultAzimuthDeg, 0);
    expect(OrbitCamera.defaultElevationDeg, 42);
    expect(OrbitCamera.defaultRadius, 15);
  });

  test('faceAzimuth sets a normalized azimuth and notifies', () {
    final cam = OrbitCamera();
    var notified = 0;
    cam.addListener(() => notified++);
    cam.faceAzimuth(180);
    expect(cam.azimuthDeg, 180);
    cam.faceAzimuth(-90);
    expect(cam.azimuthDeg, 270); // normalized into 0..360
    expect(notified, 2);
    // elevation and radius are untouched by facing
    expect(cam.elevationDeg, 42);
    expect(cam.radius, 15);
  });
}
