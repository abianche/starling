import 'counting_day.dart';
import 'pet_state.dart';

/// Bond a cuddle gives.
const int cuddleBond = 1;

/// The most Bond cuddles give in one local day.
const int cuddleBondPerDay = 5;

/// Bond for answering a low need quickly.
const int quickAnswerBond = 2;

/// A need below this has dropped low and is waiting to be answered.
const int lowNeedMark = 30;

/// How long after a need drops below [lowNeedMark] answering it gives Bond.
const Duration quickAnswerWindow = Duration(minutes: 30);

/// The Bond rules: cuddles and answering low needs quickly. A sick pet
/// doesn't grow, so it gains no Bond.
abstract final class Bond {
  /// [after] with each need that dropped below [lowNeedMark] since [before]
  /// marked as low since [now], and each need back at the mark unmarked.
  ///
  /// Gives no Bond, so time passing (including Energy rising in sleep) never
  /// pays.
  static PetState track(PetState before, PetState after, DateTime now) {
    final lowSince = Map.of(after.bondProgress.lowSince);
    for (final need in Need.values) {
      final value = after.valueOf(need);
      if (value >= lowNeedMark) {
        lowSince.remove(need);
      } else if (before.valueOf(need) >= lowNeedMark) {
        lowSince[need] = now;
      }
    }
    return _withLowSince(after, lowSince);
  }

  /// [after], the pet once the player's action has changed [before], with
  /// [quickAnswerBond] for every need the action raised within
  /// [quickAnswerWindow] of its drop below [lowNeedMark], then tracked.
  static PetState reward(PetState before, PetState after, DateTime now) {
    var pet = after;
    for (final need in Need.values) {
      if (after.valueOf(need) > before.valueOf(need)) {
        pet = answer(pet, need, now);
      }
    }
    return track(before, pet, now);
  }

  /// [pet] with [need] answered at [now]: +[quickAnswerBond] if it dropped
  /// below [lowNeedMark] at most [quickAnswerWindow] ago. Either way the drop
  /// is spent, so it pays once. A sick pet gains nothing.
  static PetState answer(PetState pet, Need need, DateTime now) {
    final since = pet.bondProgress.lowSince[need];
    if (since == null) return pet;
    final quick =
        !pet.sick &&
        !now.difference(since).isNegative &&
        now.difference(since) <= quickAnswerWindow;
    final lowSince = Map.of(pet.bondProgress.lowSince)..remove(need);
    return _withLowSince(
      quick ? pet.copyWith(bond: pet.bond + quickAnswerBond) : pet,
      lowSince,
    );
  }

  /// [pet] after a cuddle at [now]: +[cuddleBond] while cuddles have given
  /// less than [cuddleBondPerDay] on [now]'s day ([countingDay]). A sick pet gains
  /// nothing, and the cuddle doesn't count towards the cap.
  static PetState cuddle(PetState pet, DateTime now) {
    if (pet.sick) return pet;
    final progress = pet.bondProgress;
    final today = countingDay(progress.cuddleDay, now);
    final given = progress.cuddleDay == today ? progress.cuddleBond : 0;
    if (given >= cuddleBondPerDay) return pet;
    return pet.copyWith(
      bond: pet.bond + cuddleBond,
      bondProgress: BondProgress(
        lowSince: progress.lowSince,
        cuddleDay: today,
        cuddleBond: given + cuddleBond,
      ),
    );
  }

  static PetState _withLowSince(PetState pet, Map<Need, DateTime> lowSince) =>
      pet.copyWith(
        bondProgress: BondProgress(
          lowSince: Map.unmodifiable(lowSince),
          cuddleDay: pet.bondProgress.cuddleDay,
          cuddleBond: pet.bondProgress.cuddleBond,
        ),
      );
}
