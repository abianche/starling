import 'package:sensors_plus/sensors_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'motion.dart';

/// The real device's [Motion].
class DeviceMotion implements Motion {
  @override
  Stream<Gravity> get gravity => accelerometerEventStream(
    samplingPeriod: SensorInterval.gameInterval,
  ).map((event) => (x: event.x, y: event.y, z: event.z));

  @override
  Future<void> keepScreenOn(bool on) => WakelockPlus.toggle(enable: on);
}
