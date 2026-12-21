import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/catch_up.dart';
import 'pet.dart';

/// What the away note tells the player, or null when there is no note to show.
final awayNoteProvider = NotifierProvider<AwayNote, AwaySummary?>(AwayNote.new);

/// Holds the summary of the last absence of [awayNoteMinimum] or more, at start
/// or on [resume], until the player dismisses it.
class AwayNote extends Notifier<AwaySummary?> {
  @override
  AwaySummary? build() {
    final summary = ref.read(petProvider.notifier).awayAtStart;
    return summary != null && summary.deservesNote ? summary : null;
  }

  /// Brings the pet back up to date when the app is shown again. A short
  /// absence leaves a note that is still open as it is.
  void resume() {
    final summary = ref.read(petProvider.notifier).resume();
    if (summary.deservesNote) state = summary;
  }

  void dismiss() => state = null;
}
