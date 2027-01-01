import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/debug_edit.dart';
import '../domain/pet_state.dart';
import '../domain/sleep.dart';
import 'away_note.dart';
import 'clock.dart';
import 'pet.dart';

/// The debug panel's actions.
final debugToolsProvider = Provider<DebugTools>(DebugTools.new);

/// Jumps in time and sets the pet's state, for testing by hand. Every action
/// saves the pet.
class DebugTools {
  DebugTools(this._ref);

  final Ref _ref;

  Pet get _pet => _ref.read(petProvider.notifier);

  /// Moves the clock [time] ahead as if the player had been away: the pet
  /// catches up and the away note shows from 30 minutes.
  void jump(Duration time) {
    _pet.tick();
    _ref.read(gameTimeProvider.notifier).jump(time);
    _ref.read(awayNoteProvider.notifier).resume();
    unawaited(_pet.save());
  }

  /// Jumps to the next time the pet falls asleep for the night.
  void jumpToBedtime() => _jumpTo(_hours.nextBedtime);

  /// Jumps to the next time the pet wakes from the night.
  void jumpToWakeUp() => _jumpTo(_hours.nextWakeUp);

  SleepSchedule get _hours =>
      SleepSchedule.standard.forStage(_ref.read(petProvider).stage);

  void _jumpTo(DateTime Function(DateTime now) next) {
    final now = _ref.read(clockProvider)();
    jump(next(now).difference(now));
  }

  /// Runs time [speed] times as fast. Saves, which also moves the reminder to
  /// when it's due at that speed.
  void setSpeed(int speed) {
    _pet.tick();
    _ref.read(gameTimeProvider.notifier).setSpeed(speed);
    unawaited(_pet.save());
  }

  void setNeed(Need need, int value) =>
      _pet.edit((pet, now) => DebugEdit.need(pet, need, value, now));

  void setCoins(int coins) => _pet.edit((pet, _) => pet.copyWith(coins: coins));

  void setNapping(bool napping) =>
      _pet.edit((pet, _) => DebugEdit.rest(pet, napping: napping));

  void setHealth(DebugHealth health) =>
      _pet.edit((pet, _) => DebugEdit.health(pet, health));

  /// Lays a new egg and goes back to the device's time, at the same speed.
  void reset() {
    _ref.read(gameTimeProvider.notifier).reset();
    _ref.read(awayNoteProvider.notifier).dismiss();
    _pet.startOver();
  }
}
