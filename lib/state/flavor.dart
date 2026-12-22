import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The flavor this build was made with. Tests override it.
final flavorProvider = Provider<String?>((ref) => appFlavor);

/// Whether the debug tools exist: in the development flavor only.
final debugToolsEnabledProvider = Provider<bool>(
  (ref) => ref.watch(flavorProvider) == 'development',
);
