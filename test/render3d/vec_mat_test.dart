import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/render3d/math/mat4.dart';
import 'package:wall_chess/render3d/math/vec3.dart';

void expectVec(Vec3 a, Vec3 b, {double tol = 1e-9}) {
  expect(a.x, closeTo(b.x, tol));
  expect(a.y, closeTo(b.y, tol));
  expect(a.z, closeTo(b.z, tol));
}

void main() {
  group('Vec3', () {
    test('cross of unit X and unit Y is unit Z', () {
      expectVec(
        const Vec3(1, 0, 0).cross(const Vec3(0, 1, 0)),
        const Vec3(0, 0, 1),
      );
    });

    test('dot, length, normalized', () {
      expect(const Vec3(1, 2, 3).dot(const Vec3(4, -5, 6)), closeTo(12, 1e-12));
      expect(const Vec3(3, 4, 0).length, closeTo(5, 1e-12));
      expect(const Vec3(10, 0, 0).normalized.length, closeTo(1, 1e-12));
      expectVec(const Vec3(0, 0, 7).normalized, const Vec3(0, 0, 1));
    });

    test('arithmetic', () {
      expectVec(const Vec3(1, 2, 3) + const Vec3(4, 5, 6), const Vec3(5, 7, 9));
      expectVec(const Vec3(4, 5, 6) - const Vec3(1, 2, 3), const Vec3(3, 3, 3));
      expectVec(const Vec3(1, -2, 3).scale(2), const Vec3(2, -4, 6));
    });
  });

  group('Mat4', () {
    test('identity transform is a no-op', () {
      expectVec(
        Mat4.identity().transformPoint(const Vec3(1, -2, 3)),
        const Vec3(1, -2, 3),
      );
    });

    test('lookAt maps eye to origin and target onto -Z', () {
      const eye = Vec3(3, 4, 5);
      const target = Vec3(0, 1, -2);
      final view = Mat4.lookAt(eye, target, const Vec3(0, 1, 0));
      expectVec(view.transformPoint(eye), const Vec3(0, 0, 0));
      final d = (target - eye).length;
      expectVec(view.transformPoint(target), Vec3(0, 0, -d));
    });

    test(
      'perspective: on-axis point lands at ndc origin; w equals distance',
      () {
        final proj = Mat4.perspective(40 * math.pi / 180, 0.75, 1, 100);
        final (x, y, _, w) = proj.transform4(const Vec3(0, 0, -10));
        expect(w, closeTo(10, 1e-9));
        expect(x / w, closeTo(0, 1e-9));
        expect(y / w, closeTo(0, 1e-9));
        final (_, __, ___, wNear) = proj.transform4(const Vec3(0, 0, -1));
        expect(wNear, closeTo(1, 1e-9));
      },
    );

    test('multiply composes in this*other order', () {
      final view = Mat4.lookAt(
        const Vec3(0, 0, 5),
        const Vec3(0, 0, 0),
        const Vec3(0, 1, 0),
      );
      final proj = Mat4.perspective(40 * math.pi / 180, 1, 1, 100);
      final vp = proj.multiply(view);
      final (x, y, _, w) = vp.transform4(const Vec3(0, 0, 0));
      expect(w, closeTo(5, 1e-9));
      expect(x / w, closeTo(0, 1e-9));
      expect(y / w, closeTo(0, 1e-9));
    });
  });
}
