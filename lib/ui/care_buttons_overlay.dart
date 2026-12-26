import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/care.dart';
import '../domain/pet_state.dart';
import '../domain/sickness.dart';
import '../l10n/app_localizations.dart';
import '../state/evolution_moment.dart';
import '../state/minigame_session.dart';
import '../state/pet.dart';
import 'pixel/pixel_canvas.dart';
import 'pixel/pixel_widgets.dart';

/// The coin balance and the care buttons at the bottom of the game: meal,
/// snack, bath, nap or wake, play, and medicine while the pet is sick.
///
/// A button is disabled when the pet's state rules its action out: care while
/// napping or asleep for the night, a nap at night or at full Energy, and
/// medicine once given for this sickness. Play waits for the evolution moment to
/// end. Hidden while the pet is an egg and during a minigame.
class CareButtonsOverlay extends ConsumerWidget {
  const CareButtonsOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pet = ref.watch(petProvider);
    final playing = ref.watch(
      minigameSessionProvider.select((session) => session is MinigamePlaying),
    );
    if (pet.isEgg || playing) return const SizedBox.shrink();
    final evolving = ref.watch(evolutionMomentProvider) != null;
    final notifier = ref.read(petProvider.notifier);

    VoidCallback? care(CareAction action) =>
        pet.asleep ? null : () => notifier.care(action);

    return PixelCanvas(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Semantics(
                container: true,
                label: l10n.coinBalanceSemantics(pet.coins),
                child: ExcludeSemantics(
                  child: PixelPanel(
                    padding: const EdgeInsets.fromLTRB(3, 2, 4, 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 3,
                      children: [
                        Image.asset(
                          'assets/images/items/coin.png',
                          width: 16,
                          height: 16,
                          filterQuality: FilterQuality.none,
                        ),
                        Text('${pet.coins}'),
                      ],
                    ),
                  ),
                ),
              ),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 4,
                runSpacing: 4,
                children: [
                  PixelButton(
                    onPressed: care(CareAction.meal),
                    label: l10n.careMeal,
                  ),
                  PixelButton(
                    onPressed: care(CareAction.snack),
                    label: l10n.careSnack,
                  ),
                  PixelButton(
                    onPressed: care(CareAction.bath),
                    label: l10n.careBath,
                  ),
                  if (pet.rest == Rest.napping)
                    PixelButton(onPressed: notifier.wake, label: l10n.careWake)
                  else
                    PixelButton(
                      onPressed: pet.rest == Rest.awake && pet.energy < statMax
                          ? notifier.startNap
                          : null,
                      label: l10n.careNap,
                    ),
                  PixelButton(
                    onPressed: evolving
                        ? null
                        : ref.read(minigameSessionProvider.notifier).openMenu,
                    label: l10n.minigamePlay,
                  ),
                  if (pet.sick)
                    PixelButton(
                      onPressed: pet.sickness.medicine
                          ? null
                          : () => notifier.care(CareAction.medicine),
                      label: pet.coins < medicinePrice
                          ? l10n.careMedicineFree
                          : l10n.careMedicinePrice(medicinePrice),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
