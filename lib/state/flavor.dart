import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The flavor this build was made with. Tests override it.
final flavorProvider = Provider<String?>((ref) => appFlavor);

/// Whether the debug tools exist: in both flavors until the first store release,
/// then in development only (#114).
final debugToolsEnabledProvider = Provider<bool>(
  (ref) =>
      const {'development', 'production'}.contains(ref.watch(flavorProvider)),
);
