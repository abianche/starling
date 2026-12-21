import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/catch_up.dart';
import '../domain/pet_state.dart';
import '../domain/simulator.dart';
import '../l10n/app_localizations.dart';
import '../state/away_note.dart';
import 'pixel/pixel_canvas.dart';
import 'pixel/pixel_theme.dart';
import 'pixel/pixel_widgets.dart';

/// The "while you were away" note, over a dimmed room that takes no taps until
/// the note is dismissed. Shows nothing while there is no note.
class AwayNoteOverlay extends ConsumerWidget {
  const AwayNoteOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(awayNoteProvider);
    if (summary == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Stack(
      children: [
        const ModalBarrier(dismissible: false, color: PixelPalette.dim),
        PixelCanvas(
          // Fills the game and centres the panel on a whole pixel.
          child: WholePixels(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: PixelPanel(
                padding: const EdgeInsets.all(6),
                // A message, not a label: its lines wrap.
                child: DefaultTextStyle(
                  style: PixelText.body,
                  textAlign: TextAlign.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      Semantics(header: true, child: Text(l10n.awayNoteTitle)),
                      for (final line in _lines(l10n, summary)) Text(line),
                      PixelButton(
                        onPressed: ref.read(awayNoteProvider.notifier).dismiss,
                        label: l10n.awayNoteDismiss,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// How the pet slept, if it did, then the one thing that matters most now:
  /// sickness, else its lowest low need, else that it's well.
  ///
  /// A pet asleep now gets no line about needs: it can't be cared for until
  /// it wakes, except with medicine.
  static List<String> _lines(AppLocalizations l10n, AwaySummary summary) {
    final pet = summary.after;
    return [
      if (pet.asleep)
        l10n.awayNoteAsleep
      else if (summary.slept)
        l10n.awayNoteSlept,
      if (pet.sick)
        pet.sickness.medicine ? l10n.awayNoteResting : l10n.awayNoteSick
      else if (!pet.asleep)
        switch (_lowestLowNeed(pet)) {
          Need.fullness => l10n.awayNoteHungry,
          Need.energy => l10n.awayNoteTired,
          Need.mood => l10n.awayNoteCuddle,
          Need.hygiene => l10n.awayNoteBath,
          null => l10n.awayNoteWell,
        },
    ];
  }

  /// The lowest need below [lowNeedThreshold], the first of equals, or null.
  static Need? _lowestLowNeed(PetState pet) {
    Need? lowest;
    for (final need in Need.values) {
      final value = pet.valueOf(need);
      if (value < lowNeedThreshold &&
          (lowest == null || value < pet.valueOf(lowest))) {
        lowest = need;
      }
    }
    return lowest;
  }
}
