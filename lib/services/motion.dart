/// A reading of the accelerometer in m/s², gravity included. The axes belong to
/// the device, not the screen: held upright in its natural orientation, [y]
/// is about 9.8, and [x] is negative while the right edge is the lower one.
typedef Gravity = ({double x, double y, double z});

/// What the device gives a game played by moving it.
abstract interface class Motion {
  /// The accelerometer's readings while listened to.
  Stream<Gravity> get gravity;

  /// Keeps the screen on while [on], since a player who only moves the device
  /// never touches it.
  Future<void> keepScreenOn(bool on);
}
