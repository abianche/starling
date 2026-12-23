import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/domain/wallet.dart';

import 'raised_pet.dart';

PetState _pet(int coins) => raisedPet.copyWith(coins: coins);

void main() {
  test('a new pet starts with 30 coins', () {
    expect(raisedPet.coins, 30);
  });

  group('earn', () {
    test('adds the coins', () {
      expect(Wallet.earn(_pet(30), 12).coins, 42);
    });

    test('has no upper limit', () {
      expect(Wallet.earn(_pet(990), 20).coins, 1010);
    });

    test('changes nothing but the coins', () {
      final pet = _pet(30);
      expect(Wallet.earn(pet, 5), pet.copyWith(coins: 35));
    });

    test('rejects a negative amount', () {
      expect(() => Wallet.earn(_pet(30), -1), throwsArgumentError);
    });
  });

  group('spend', () {
    test('spending 15 of 30 leaves 15', () {
      expect(Wallet.spend(_pet(30), 15)?.coins, 15);
    });

    test('spending 15 of 10 fails and leaves 10', () {
      final pet = _pet(10);
      expect(Wallet.spend(pet, 15), isNull);
      expect(pet.coins, 10);
    });

    test('can spend the whole balance', () {
      expect(Wallet.spend(_pet(15), 15)?.coins, 0);
    });

    test('rejects a negative amount', () {
      expect(() => Wallet.spend(_pet(30), -5), throwsArgumentError);
    });
  });

  group('balance', () {
    test('is never below 0', () {
      expect(_pet(-20).coins, 0);
      expect(_pet(10).copyWith(coins: -1).coins, 0);
    });
  });
}
