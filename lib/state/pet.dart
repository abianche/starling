import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/care.dart';
import '../domain/pet_state.dart';
import '../domain/simulator.dart';
import '../domain/sleep.dart';
import 'clock.dart';

/// How often the pet is moved forward to the clock's time.
const Duration petTickInterval = Duration(seconds: 1);

/// The pet, kept up to date with [clockProvider]. The single source of truth
/// for the pet's state.
final petProvider = NotifierProvider<Pet, PetState>(Pet.new);

/// Runs the [Simulator] to the clock's time on every [petTickInterval] and
/// before each player action, and applies the actions from the domain.
class Pet extends Notifier<PetState> {
  /// The time [state] was last simulated to.
  late DateTime _simulatedTo;

  @override
  PetState build() {
    _simulatedTo = _now();
    final timer = Timer.periodic(petTickInterval, (_) => tick());
    ref.onDispose(timer.cancel);
    return PetState.newEgg();
  }

  /// Moves the pet forward to the clock's time.
  void tick() {
    final now = _now();
    state = Simulator.advance(state, _simulatedTo, now);
    _simulatedTo = now;
  }

  /// Gives [action] at the clock's time. Returns why it was refused, if it
  /// was; the pet is updated either way to the clock's time.
  CareResult care(CareAction action) {
    tick();
    final result = Care.apply(state, action, _simulatedTo);
    if (result case CareDone(:final pet)) state = pet;
    return result;
  }

  /// Starts a nap ([Sleep.startNap]).
  void startNap() {
    tick();
    state = Sleep.startNap(state, _simulatedTo);
  }

  /// Wakes the pet from a nap ([Sleep.wake]).
  void wake() {
    tick();
    state = Sleep.wake(state);
  }

  DateTime _now() => ref.read(clockProvider)();
}
