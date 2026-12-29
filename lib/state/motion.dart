import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/motion.dart';

/// The device's motion. `main` overrides it with the real one; tests with a
/// fake.
final motionProvider = Provider<Motion>(
  (ref) => throw UnimplementedError('Override with the motion'),
);
