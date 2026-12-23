import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:starling/data/migrations.dart';
import 'package:starling/data/save.dart';
import 'package:starling/data/save_codec.dart';
import 'package:starling/data/save_repository.dart';
import 'package:starling/domain/pet_state.dart';

void main() {
  late Directory directory;
  late FileSaveRepository repository;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('starling_save');
    repository = FileSaveRepository(directory);
  });

  tearDown(() => directory.delete(recursive: true));

  // A pet with every field away from its default, local times included.
  final pet = PetState(
    name: 'Pip',
    fullness: 62,
    energy: 48,
    mood: 71,
    hygiene: 27,
    agility: 12,
    smarts: 9,
    strength: 5,
    bond: 18,
    stage: LifeStage.fledgling,
    hatchedAt: DateTime(2026, 12, 18, 9, 30),
    rest: Rest.napping,
    sick: true,
    napMinutes: 14,
    coins: 42,
    decay: const DecayProgress(
      fullness: 20,
      energy: 3,
      mood: 31,
      hygiene: 7,
      energyGain: 2,
    ),
    bondProgress: BondProgress(
      lowSince: {Need.hygiene: DateTime(2026, 12, 20, 11, 40)},
      cuddleDay: DateTime(2026, 12, 20),
      cuddleBond: 3,
    ),
    careQuality: const CareQualityProgress(minutes: 900, wellMinutes: 610),
    juvenileCareQuality: 73,
    sickness: const SicknessProgress(
      zeroMinutes: {Need.fullness: 4},
      medicine: true,
      sleptMinutes: 14,
    ),
  );
  final save = Save(
    pet: pet,
    lastSeen: DateTime(2026, 12, 20, 12),
    reminders: ReminderChoice.accepted,
  );

  test('with no file there is no save', () async {
    expect(await repository.load(), isA<NoSave>());
  });

  test('save then load returns an equal pet and lastSeen', () async {
    await repository.save(save);

    final loaded = await FileSaveRepository(directory).load();

    expect(loaded, isA<Loaded>());
    expect((loaded as Loaded).save, save);
  });

  test('a new egg round trips', () async {
    final egg = Save(
      pet: PetState.newEgg(),
      lastSeen: save.lastSeen,
      reminders: ReminderChoice.accepted,
    );
    await repository.save(egg);

    expect((await repository.load() as Loaded).save, egg);
  });

  test('writes the current format version', () async {
    await repository.save(save);

    final json = jsonDecode(await repository.file.readAsString()) as Map;
    expect(json['formatVersion'], saveFormatVersion);
    expect(saveFormatVersion, 3);
  });

  test('saves in order and leaves no temporary file', () async {
    final later = Save(
      pet: pet.copyWith(coins: 50),
      lastSeen: save.lastSeen.add(const Duration(minutes: 1)),
      reminders: ReminderChoice.accepted,
    );
    await Future.wait([repository.save(save), repository.save(later)]);

    expect((await repository.load() as Loaded).save, later);
    expect(directory.listSync().map((e) => e.uri.pathSegments.last), [
      'save.json',
    ]);
  });

  group('an unreadable save', () {
    for (final (name, content) in [
      ('damaged JSON', '{"formatVersion": 1, "pet": {'),
      ('a missing field', _withoutPetField('coins')),
      ('a newer format version', _withVersion(saveFormatVersion + 1)),
      ('no format version', _withVersion(null)),
      ('an unknown stage', _fixture().replaceFirst('fledgling', 'dragon')),
    ]) {
      test('with $name is reported and never overwritten', () async {
        await repository.file.writeAsString(content);

        final loaded = await repository.load();

        expect(loaded, isA<Unreadable>());
        await expectLater(repository.save(save), throwsStateError);
        expect(await repository.file.readAsString(), content);
        expect(File('${repository.file.path}.tmp').existsSync(), isFalse);
      });
    }
  });

  group('migrations', () {
    test('there is one step per version before the current one', () {
      expect(migrations, hasLength(saveFormatVersion - 1));
    });

    // One fixture per format version, each checked to load with its pet.
    for (var version = 1; version <= saveFormatVersion; version++) {
      test('a version $version save loads with its name, stage and stats', () {
        final loaded = SaveCodec.decode(
          jsonDecode(_fixture(version: version)),
        );

        expect(loaded.lastSeen, DateTime.utc(2026, 12, 20, 11).toLocal());
        expect(loaded.lastSeen.isUtc, isFalse);
        final pet = loaded.pet;
        expect(pet.name, 'Pip');
        expect(pet.stage, LifeStage.fledgling);
        expect(
          [pet.fullness, pet.energy, pet.mood, pet.hygiene],
          [62, 48, 71, 27],
        );
        expect(
          [pet.agility, pet.smarts, pet.strength, pet.bond],
          [12, 9, 5, 18],
        );
        expect(pet.coins, 42);
        expect(pet.sick, isTrue);
        expect(pet.rest, Rest.napping);
        expect(pet.careQuality.minutes, 900);
        expect(pet.juvenileCareQuality, isNull);
        expect(
          loaded.reminders,
          version == 1 ? ReminderChoice.notAsked : ReminderChoice.accepted,
        );
      });
    }
  });
}

String _fixture({int version = saveFormatVersion}) =>
    File('test/data/fixtures/save_v$version.json').readAsStringSync();

String _withVersion(int? version) {
  final json = jsonDecode(_fixture()) as Map<String, Object?>;
  json['formatVersion'] = version;
  return jsonEncode(json);
}

String _withoutPetField(String field) {
  final json = jsonDecode(_fixture()) as Map<String, Object?>;
  (json['pet']! as Map).remove(field);
  return jsonEncode(json);
}
