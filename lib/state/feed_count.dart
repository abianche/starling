import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Placeholder state that proves the wiring between the Flame game and the
/// overlays. It goes away when the real pet state lands.
final feedCountProvider = NotifierProvider<FeedCount, int>(FeedCount.new);

/// How many times the player pressed Feed. Placeholder, not a game rule.
class FeedCount extends Notifier<int> {
  @override
  int build() => 0;

  void feed() => state++;
}
