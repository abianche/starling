import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/save.dart';
import '../domain/care.dart';
import '../domain/catch_up.dart';
import '../domain/generations.dart';
import '../domain/growth.dart';
import '../domain/minigame.dart';
import '../domain/pet_name.dart';
import '../domain/pet_state.dart';
import '../domain/sleep.dart';
import 'clock.dart';
import 'egg_seed.dart';
import 'reminders.dart';
import 'save.dart';
import 'save_warning.dart';

/// How often the pet is moved forward to the clock's time.
const Duration petTickInterval = Duration(seconds: 1);

/// The pet, kept up to date with [clockProvider]. The single source of truth
/// for the pet's state.
final petProvider = NotifierProvider<Pet, PetState>(Pet.new);

/// Starts from the loaded save, or a new egg without one. Catches the pet up
/// to the clock's time ([CatchUp], at most [catchUpCap]) at start, on resume,
/// on every [petTickInterval] and before each player action, applies the
/// actions from the domain and saves after each of them. Every save also
/// reschedules the reminder ([ReminderScheduler]).
class Pet extends Notifier<PetState> {
  /// The time [state] was last simulated to.
  late DateTime _simulatedTo;

  Timer? _timer;

  /// What happened between the save and this start; null for a new egg.
  AwaySummary? get awayAtStart => _awayAtStart;
  AwaySummary? _awayAtStart;

  @override
  PetState build() {
    final PetState start;
    final loaded = ref.read(loadedSaveProvider);
    switch (loaded) {
      case Loaded(:final save):
        start = save.pet;
        _simulatedTo = save.lastSeen;
      case NoSave():
        _simulatedTo = _now();
        start = _newEgg();
      case Unreadable(:final error):
        throw StateError('No pet to show: the save is unreadable ($error)');
    }
    _startTicking();
    ref.onDispose(_stopTicking);
    final summary = _catchUp(start);
    _awayAtStart = loaded is Loaded ? summary : null;
    // Kept from the start, so a crash before the first action can't swap the
    // egg for another one.
    if (loaded is NoSave) unawaited(_write(summary.after));
    return summary.after;
  }

  /// Moves the pet forward to the clock's time, simulating at most the last
  /// [catchUpCap] of a long gap (a suspended app, a clock moved forward).
  void tick() => state = _catchUp(state).after;

  /// Stops ticking while the app is hidden, so a tick in the background can't
  /// use up the time away before [resume] reports it.
  void pause() => _stopTicking();

  /// Catches up the time since the pet was last simulated, starts ticking
  /// again and returns what happened.
  AwaySummary resume() {
    final summary = _catchUp(state);
    state = summary.after;
    _startTicking();
    return summary;
  }

  /// Brings the pet up to the clock's time and saves it, e.g. when the app
  /// goes to the background.
  Future<void> save() {
    tick();
    return _write(state);
  }

  /// Gives [action] at the clock's time. Returns why it was refused, if it
  /// was; the pet is updated either way to the clock's time.
  CareResult care(CareAction action) {
    tick();
    final result = Care.apply(state, action, _simulatedTo);
    if (result case CareDone(:final pet)) state = pet;
    _saveInBackground();
    return result;
  }

  /// Warms the egg with a tap ([Growth.warm]).
  void warm() {
    tick();
    state = Growth.warm(state, _simulatedTo);
    _saveInBackground();
  }

  /// Names the hatched pet ([PetName.give]).
  void giveName(String name) {
    tick();
    state = PetName.give(state, name);
    _saveInBackground();
  }

  /// Remembers that the player saw the pet grow into [stage]. If it has grown
  /// further since, that is still to be seen.
  void markSeen(LifeStage stage) {
    tick();
    state = state.copyWith(seenStage: stage);
    _saveInBackground();
  }

  /// Replaces the retired Elder with the egg it has laid, which starts warming
  /// now ([Generations.nextEgg]). Does nothing for any other pet.
  void startNextGeneration() {
    tick();
    if (!state.retired) return;
    state = Generations.nextEgg(state, _simulatedTo);
    _saveInBackground();
  }

  /// Starts a nap ([Sleep.startNap]).
  void startNap() {
    tick();
    state = Sleep.startNap(state, _simulatedTo);
    _saveInBackground();
  }

  /// Wakes the pet from a nap ([Sleep.wake]).
  void wake() {
    tick();
    state = Sleep.wake(state);
    _saveInBackground();
  }

  /// Why the pet won't start a minigame at the clock's time, or null if it will
  /// ([Minigames.refusal]).
  MinigameRefusal? refuseMinigame() {
    tick();
    return Minigames.refusal(state);
  }

  /// Rewards the pet for a play of [game] that has just ended with [score]
  /// ([Minigames.finish]).
  MinigameReward finishMinigame(Minigame game, double score) {
    tick();
    final reward = Minigames.finish(state, game, score, _simulatedTo);
    state = reward.pet;
    _saveInBackground();
    return reward;
  }

  /// Changes the pet directly, for the debug tools: [change] gets the pet and
  /// the clock's time.
  void edit(PetState Function(PetState pet, DateTime now) change) {
    tick();
    state = change(state, _simulatedTo);
    _saveInBackground();
  }

  /// Replaces the pet with a new egg laid at the clock's time, which may be
  /// earlier than the old pet's. For the debug tools.
  void startOver() {
    _simulatedTo = _now();
    state = _newEgg();
    _saveInBackground();
  }

  /// An egg laid at the clock's time, one of a kind.
  PetState _newEgg() =>
      PetState.newEgg(_simulatedTo, seed: ref.read(eggSeedProvider)());

  void _startTicking() {
    _stopTicking();
    _timer = Timer.periodic(petTickInterval, (_) => tick());
  }

  void _stopTicking() => _timer?.cancel();

  AwaySummary _catchUp(PetState pet) {
    final now = _now();
    final summary = CatchUp.run(pet, _simulatedTo, now);
    // Keeps the latest time, so a clock moved back and then forward again
    // doesn't simulate the same minutes twice.
    if (now.isAfter(_simulatedTo)) _simulatedTo = now;
    return summary;
  }

  void _saveInBackground() => unawaited(_write(state));

  /// Saves [pet]. Never throws: a failed save warns the player
  /// ([SaveWarning]), and the next one tries again with the pet as it is then.
  Future<void> _write(PetState pet) async {
    final saved = ref
        .read(saveRepositoryProvider)
        .save(
          Save(
            pet: pet,
            lastSeen: _simulatedTo,
            reminders: ref.read(reminderChoiceProvider),
          ),
        );
    // On its own, so a reminder that can't be set never costs the save.
    unawaited(ref.read(reminderSchedulerProvider).update(pet, _simulatedTo));
    try {
      await saved;
    } on Object catch (error, stack) {
      // Reported too, so the cause shows in the device's log.
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'starling',
          context: ErrorDescription('while saving the pet'),
        ),
      );
      if (ref.mounted) ref.read(saveWarningProvider.notifier).saveFailed();
      return;
    }
    if (ref.mounted) ref.read(saveWarningProvider.notifier).saveWorked();
  }

  DateTime _now() => ref.read(clockProvider)();
}
