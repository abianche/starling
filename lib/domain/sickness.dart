import 'pet_state.dart';
import 'wallet.dart';

/// Unbroken minutes a need spends at 0 before the pet gets sick.
const int zeroNeedSickMinutes = 3 * Duration.minutesPerHour;

/// Hygiene below this counts towards sickness.
const int lowHygieneMark = 15;

/// Unbroken minutes Hygiene spends below [lowHygieneMark] before the pet gets
/// sick.
const int lowHygieneSickMinutes = 6 * Duration.minutesPerHour;

/// Minutes of sleep after medicine that cure the pet.
const int cureSleepMinutes = 60;

/// The coins medicine costs; it is free for a player with fewer.
const int medicinePrice = 15;

/// The sickness rules: neglect makes the pet sick, medicine and sleep cure it.
abstract final class Sickness {
  /// [after] with the minute that [before] lived through counted.
  ///
  /// A well pet counts the minute for each need [before] had at 0 and for
  /// Hygiene below [lowHygieneMark], and gets sick when a count reaches its
  /// limit; a need off the mark starts its count over. A sick pet given
  /// medicine counts the minute if [before] was asleep, and is cured after
  /// [cureSleepMinutes] of them.
  static PetState track(PetState before, PetState after) {
    final progress = before.sickness;
    if (before.sick) {
      if (!progress.medicine || !before.asleep) return after;
      final slept = progress.sleptMinutes + 1;
      if (slept >= cureSleepMinutes) {
        return after.copyWith(sick: false, sickness: const SicknessProgress());
      }
      return after.copyWith(
        sickness: SicknessProgress(medicine: true, sleptMinutes: slept),
      );
    }
    final zeroMinutes = <Need, int>{
      for (final need in Need.values)
        if (before.valueOf(need) == statMin)
          need: (progress.zeroMinutes[need] ?? 0) + 1,
    };
    final lowHygieneMinutes = before.hygiene < lowHygieneMark
        ? progress.lowHygieneMinutes + 1
        : 0;
    if (zeroMinutes.values.any((minutes) => minutes >= zeroNeedSickMinutes) ||
        lowHygieneMinutes >= lowHygieneSickMinutes) {
      return after.copyWith(sick: true, sickness: const SicknessProgress());
    }
    return after.copyWith(
      sickness: SicknessProgress(
        zeroMinutes: Map.unmodifiable(zeroMinutes),
        lowHygieneMinutes: lowHygieneMinutes,
      ),
    );
  }

  /// [pet] given medicine: [medicinePrice] coins, or free when it has fewer.
  /// Only for a sick pet not yet given medicine; callers check that first.
  static PetState giveMedicine(PetState pet) {
    final paid = Wallet.spend(pet, medicinePrice) ?? pet;
    return paid.copyWith(sickness: const SicknessProgress(medicine: true));
  }
}
