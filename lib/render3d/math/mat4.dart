import 'dart:math' as math;
import 'dart:typed_data';

import 'vec3.dart';

/// Column-major 4×4 matrix: element (row r, col c) is m[c*4+r].
class Mat4 {
  final Float64List m;

  Mat4._(this.m);

  static Mat4 identity() {
    final m = Float64List(16);
    m[0] = m[5] = m[10] = m[15] = 1;
    return Mat4._(m);
  }

  /// this * o (apply o first, then this).
  Mat4 multiply(Mat4 o) {
    final r = Float64List(16);
    for (var c = 0; c < 4; c++) {
      for (var row = 0; row < 4; row++) {
        var sum = 0.0;
        for (var k = 0; k < 4; k++) {
          sum += m[k * 4 + row] * o.m[c * 4 + k];
        }
        r[c * 4 + row] = sum;
      }
    }
    return Mat4._(r);
  }

  /// Transforms a point (w=1) and divides by the resulting w.
  Vec3 transformPoint(Vec3 p) {
    final (x, y, z, w) = transform4(p);
    final invW = w == 0 ? 1.0 : 1.0 / w;
    return Vec3(x * invW, y * invW, z * invW);
  }

  /// Full homogeneous transform of a point (w=1), no divide.
  (double, double, double, double) transform4(Vec3 p) => (
    m[0] * p.x + m[4] * p.y + m[8] * p.z + m[12],
    m[1] * p.x + m[5] * p.y + m[9] * p.z + m[13],
    m[2] * p.x + m[6] * p.y + m[10] * p.z + m[14],
    m[3] * p.x + m[7] * p.y + m[11] * p.z + m[15],
  );

  /// World→camera transform: eye maps to origin, target onto −Z.
  static Mat4 lookAt(Vec3 eye, Vec3 target, Vec3 up) {
    final zAxis = (eye - target).normalized;
    final xAxis = up.cross(zAxis).normalized;
    final yAxis = zAxis.cross(xAxis);
    final m = Float64List(16);
    m[0] = xAxis.x;
    m[1] = yAxis.x;
    m[2] = zAxis.x;
    m[4] = xAxis.y;
    m[5] = yAxis.y;
    m[6] = zAxis.y;
    m[8] = xAxis.z;
    m[9] = yAxis.z;
    m[10] = zAxis.z;
    m[12] = -xAxis.dot(eye);
    m[13] = -yAxis.dot(eye);
    m[14] = -zAxis.dot(eye);
    m[15] = 1;
    return Mat4._(m);
  }

  /// OpenGL-style perspective projection; camera looks down −Z, w = distance.
  static Mat4 perspective(
    double fovYRad,
    double aspect,
    double near,
    double far,
  ) {
    final f = 1.0 / math.tan(fovYRad / 2);
    final m = Float64List(16);
    m[0] = f / aspect;
    m[5] = f;
    m[10] = (far + near) / (near - far);
    m[11] = -1;
    m[14] = 2 * far * near / (near - far);
    return Mat4._(m);
  }
}
