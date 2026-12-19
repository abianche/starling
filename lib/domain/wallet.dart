import 'pet_state.dart';

/// The coins wallet: coins are earned in minigames and spent on medicine.
abstract final class Wallet {
  /// [pet] with [amount] coins added.
  static PetState earn(PetState pet, int amount) {
    _checkAmount(amount);
    return pet.copyWith(coins: pet.coins + amount);
  }

  /// [pet] with [amount] coins taken away, or null if it has fewer than
  /// [amount]: a failed spend leaves the balance as it was.
  static PetState? spend(PetState pet, int amount) {
    _checkAmount(amount);
    if (pet.coins < amount) return null;
    return pet.copyWith(coins: pet.coins - amount);
  }

  static void _checkAmount(int amount) {
    if (amount < 0) {
      throw ArgumentError.value(amount, 'amount', 'must not be negative');
    }
  }
}
