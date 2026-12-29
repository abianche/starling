import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:starling/data/save.dart';
import 'package:starling/data/save_repository.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/state/egg_seed.dart';
import 'package:starling/state/save.dart';

/// Keeps saves in memory, newest last.
class FakeSaveRepository implements SaveRepository {
  FakeSaveRepository([this.loadResult = const NoSave()]);

  final LoadResult loadResult;
  final List<Save> saves = [];

  /// Makes every save fail while true, like a full disk.
  bool full = false;

  @override
  Future<LoadResult> load() async => loadResult;

  @override
  Future<void> save(Save save) async {
    if (full) throw const FileSystemException('No space left on device');
    saves.add(save);
  }
}

/// A save of [pet] made at [lastSeen], for tests that need a hatched pet
/// rather than a new game's egg.
Loaded loadedPet(
  PetState pet,
  DateTime lastSeen, {
  ReminderChoice reminders = ReminderChoice.notAsked,
}) => Loaded(Save(pet: pet, lastSeen: lastSeen, reminders: reminders));

/// Overrides for the save providers: [repository] (a new
/// [FakeSaveRepository] by default) and what loading found at start. New eggs
/// get their seed from [eggSeed], 1 by default.
List<Override> saveOverrides({
  SaveRepository? repository,
  LoadResult loaded = const NoSave(),
  int Function()? eggSeed,
}) => [
  saveRepositoryProvider.overrideWithValue(
    repository ?? FakeSaveRepository(loaded),
  ),
  loadedSaveProvider.overrideWithValue(loaded),
  eggSeedProvider.overrideWithValue(eggSeed ?? () => 1),
];
