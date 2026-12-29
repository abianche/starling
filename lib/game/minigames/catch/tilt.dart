import 'dart:math' as math;

import '../../../services/motion.dart';

/// How far the player leans the device to the right, measured from the angle of
/// the first reading.
class Tilt {
  /// The share of gravity along an edge of the device above which that edge
  /// counts as held up: about 20° away from lying flat.
  static const _upright = 0.34;

  /// The direction of the screen's right side along the device's x and y axes,
  /// and the lean, both at the first reading.
  (double, double)? _right;
  double _start = 0;

  /// In radians, positive to the right; 0 until the first reading.
  double get angle => _angle;
  double _angle = 0;

  void add(Gravity gravity) {
    final (:x, :y, :z) = gravity;
    final length = math.sqrt(x * x + y * y + z * z);
    // In free fall no direction is down.
    if (length < 1) return;
    final first = _right == null;
    final right = _right ??= _rightOf(x / length, y / length);
    final lean = math.asin(
      (-(x * right.$1 + y * right.$2) / length).clamp(-1.0, 1.0),
    );
    if (first) _start = lean;
    _angle = lean - _start;
  }

  /// The side of the device that is to the player's right, judging by which
  /// edge is up: a tablet can be held any way round, and a phone by someone
  /// lying on their side. Lying flat counts as held upright.
  static (double, double) _rightOf(double x, double y) {
    if (x.abs() > y.abs() && x.abs() > _upright) return (0, -x.sign);
    return (y < -_upright ? -1 : 1, 0);
  }
}
