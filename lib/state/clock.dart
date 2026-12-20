import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Gives the current time.
typedef Clock = DateTime Function();

/// The device clock, in local time. Tests override it with a fake clock.
final clockProvider = Provider<Clock>((ref) => DateTime.now);
