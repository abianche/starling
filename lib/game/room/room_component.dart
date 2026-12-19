import 'package:flame/components.dart';
import 'package:flame_riverpod/flame_riverpod.dart';

import '../../state/feed_count.dart';

/// The pet's room. Empty for now; the pet and furniture come in later issues.
class RoomComponent extends PositionComponent with RiverpodComponentMixin {
  RoomComponent({required super.size});

  /// Placeholder mirror of [feedCountProvider], to prove the wiring.
  int feedCount = 0;

  @override
  void onMount() {
    // Registered before super.onMount, which subscribes it. `listen` rather
    // than `watch`, so a change doesn't rebuild the whole GameWidget.
    addToGameWidgetBuild(() {
      ref.listen(feedCountProvider, (_, count) => feedCount = count);
    });
    super.onMount();
    feedCount = ref.read(feedCountProvider);
  }
}
