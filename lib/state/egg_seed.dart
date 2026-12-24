import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/seeded_random.dart';

/// Gives a random seed for each new egg, which decides its genome, and for the
/// pet lab. Tests override it with fixed seeds.
final eggSeedProvider = Provider<int Function()>((ref) {
  final random = Random();
  return () => random.nextInt(SeededRandom.maxSeed + 1);
});
