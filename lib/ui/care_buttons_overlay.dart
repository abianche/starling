import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/care.dart';
import '../domain/pet_state.dart';
import '../domain/sickness.dart';
import '../l10n/app_localizations.dart';
import '../state/pet.dart';

/// The coin balance and the care buttons at the bottom of the screen: meal,
/// snack, bath, nap or wake, and medicine while the pet is sick.
///
/// A button is disabled when the pet's state rules its action out: care while
/// napping or asleep for the night, a nap at night or at full Energy, and
/// medicine once given for this sickness.
class CareButtonsOverlay extends ConsumerWidget {
  const CareButtonsOverlay({super.key});

  static const double _coinSize = 24;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pet = ref.watch(petProvider);
    final notifier = ref.read(petProvider.notifier);

    VoidCallback? care(CareAction action) =>
        pet.asleep ? null : () => notifier.care(action);

    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Semantics(
                  container: true,
                  label: l10n.coinBalanceSemantics(pet.coins),
                  child: ExcludeSemantics(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [
                        Image.asset(
                          'assets/images/items/coin.png',
                          width: _coinSize,
                          height: _coinSize,
                          filterQuality: FilterQuality.none,
                        ),
                        Text(
                          '${pet.coins}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton(
                      onPressed: care(CareAction.meal),
                      child: Text(l10n.careMeal),
                    ),
                    FilledButton(
                      onPressed: care(CareAction.snack),
                      child: Text(l10n.careSnack),
                    ),
                    FilledButton(
                      onPressed: care(CareAction.bath),
                      child: Text(l10n.careBath),
                    ),
                    if (pet.rest == Rest.napping)
                      FilledButton(
                        onPressed: notifier.wake,
                        child: Text(l10n.careWake),
                      )
                    else
                      FilledButton(
                        onPressed:
                            pet.rest == Rest.awake && pet.energy < statMax
                            ? notifier.startNap
                            : null,
                        child: Text(l10n.careNap),
                      ),
                    if (pet.sick)
                      FilledButton(
                        onPressed: pet.sickness.medicine
                            ? null
                            : () => notifier.care(CareAction.medicine),
                        child: Text(
                          pet.coins < medicinePrice
                              ? l10n.careMedicineFree
                              : l10n.careMedicinePrice(medicinePrice),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
