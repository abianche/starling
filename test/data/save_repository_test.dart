import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:starling/data/migrations.dart';
import 'package:starling/data/save.dart';
import 'package:starling/data/save_codec.dart';
import 'package:starling/data/save_repository.dart';
import 'package:starling/domain/bond.dart';
import 'package:starling/domain/catch_up.dart';
import 'package:starling/domain/genome.dart';
import 'package:starling/domain/minigame.dart';
import 'package:starling/domain/pet_state.dart';

void main() {
  late Directory directory;
  late FileSaveRepository repository;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('starling_save');
    repository = FileSaveRepository(directory);
  });

  tearDown(() => directory.delete(recursive: true));

  // A pet with every field away from its default, local times included, and
  // no seed, like a crossed one.
  final pet = PetState(
    genome: Genome.fromSeed(1),
    seed: null,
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
    egg: null,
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
      cuddleDay: DateTime.utc(2026, 12, 20),
      cuddleBond: 3,
    ),
    careQuality: const CareQualityProgress(minutes: 900, wellMinutes: 610),
    juvenileCareQuality: 73,
    line: Line.clever,
    form: AdultForm.sage,
    seenStage: LifeStage.fledgling,
    sickness: const SicknessProgress(
      zeroMinutes: {Need.fullness: 4},
      medicine: true,
      sleptMinutes: 14,
    ),
    minigamePlays: MinigamePlays(
      day: DateTime.utc(2026, 12, 20),
      counts: const {Minigame.memorySong: 2},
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

  test('a pet with a seed keeps it and its genome', () async {
    final egg = Save(
      pet: PetState.newEgg(save.lastSeen, seed: 1).copyWith(
        egg: EggProgress(laidAt: save.lastSeen, warmTaps: 7),
      ),
      lastSeen: save.lastSeen,
      reminders: ReminderChoice.accepted,
    );
    await repository.save(egg);

    final loaded = (await repository.load() as Loaded).save;
    expect(loaded, egg);
    expect(loaded.pet.seed, 1);
    expect(loaded.pet.genome, Genome.fromSeed(1));
  });

  test('the daily cuddle limit holds after a restart, until the next '
      'day', () async {
    final now = DateTime(2026, 12, 20, 12);
    var cuddled = pet.copyWith(
      sick: false,
      bond: 0,
      bondProgress: const BondProgress(),
    );
    for (var i = 0; i < cuddleBondPerDay; i++) {
      cuddled = Bond.cuddle(cuddled, now);
    }
    await repository.save(
      Save(pet: cuddled, lastSeen: now, reminders: ReminderChoice.accepted),
    );

    final loaded = (await repository.load() as Loaded).save.pet;

    expect(loaded.bond, 5);
    expect(Bond.cuddle(loaded, now).bond, 5);
    expect(Bond.cuddle(loaded, DateTime(2026, 12, 21)).bond, 6);
  });

  test('the daily minigame plays still count after a restart', () async {
    final now = DateTime(2026, 12, 20, 12);
    var played = pet.copyWith(sick: false);
    for (var i = 0; i < 2; i++) {
      played = Minigames.finish(played, Minigame.catchFruit, 1, now).pet;
    }
    await repository.save(
      Save(pet: played, lastSeen: now, reminders: ReminderChoice.accepted),
    );

    final loaded = (await repository.load() as Loaded).save.pet;
    final third = Minigames.finish(loaded, Minigame.catchFruit, 1, now);
    final fourth = Minigames.finish(third.pet, Minigame.catchFruit, 1, now);

    expect(third.growth, 6);
    expect(fourth.growth, 3);
  });

  test('writes the current format version', () async {
    await repository.save(save);

    final json = jsonDecode(await repository.file.readAsString()) as Map;
    expect(json['formatVersion'], saveFormatVersion);
    expect(saveFormatVersion, 10);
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
      ('an unknown gene', _fixture().replaceFirst('stripes', 'tartan')),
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
        expect(pet.line, isNull);
        expect(pet.form, isNull);
        expect(pet.seenStage, LifeStage.fledgling);
        expect(pet.grewUnseen, isFalse);
        expect(pet.egg, isNull);
        expect(pet.retired, isFalse);
        expect(pet.bondProgress.cuddleDay, DateTime.utc(2026, 12, 20));
        expect(pet.bondProgress.cuddleBond, 3);
        expect(
          pet.minigamePlays,
          version < 8
              ? const MinigamePlays()
              : MinigamePlays(
                  day: DateTime.utc(2026, 12, 20),
                  counts: const {Minigame.catchFruit: 4, Minigame.tugOfWar: 1},
                ),
        );
        // Written out, so a change to the generator can't change the look of
        // a pet that is already alive.
        expect(pet.seed, 1347670528);
        expect(
          pet.genome,
          const Genome(
            body: BodyGene.tall,
            eyes: EyesGene.sea,
            wings: WingsGene.tipped,
            tail: TailGene.curled,
            markings: MarkingsGene.stripes,
            palette: PaletteGene.blossom,
          ),
        );
        expect(
          loaded.reminders,
          version == 1 ? ReminderChoice.notAsked : ReminderChoice.accepted,
        );
      });
    }

    test('a saved genome is kept even if its seed would give another', () {
      final json = jsonDecode(_fixture()) as Map<String, Object?>;
      ((json['pet']! as Map)['genome'] as Map)['palette'] = 'teal';

      final pet = SaveCodec.decode(json).pet;

      expect(pet.genome.palette, PaletteGene.teal);
      expect(pet.seed, 1347670528);
    });

    test('an egg in a version 4 save gets the seed of when it was laid', () {
      final json = jsonDecode(_fixture(version: 4)) as Map<String, Object?>;
      (json['pet']! as Map<String, Object?>).addAll({
        'name': null,
        'stage': 'egg',
        'hatchedAt': null,
        'egg': {'laidAt': '2026-12-20T10:55:00.000Z', 'warmTaps': 3},
      });

      final pet = SaveCodec.decode(json).pet;

      final laidAt = DateTime.utc(2026, 12, 20, 10, 55);
      expect(pet.egg, EggProgress(laidAt: laidAt.toLocal(), warmTaps: 3));
      expect(pet.seed, laidAt.microsecondsSinceEpoch & 0xFFFFFFFF);
      expect(pet.genome, Genome.fromSeed(pet.seed!));
      expect(pet.coins, 42);
    });

    for (final (stage, quality, line, form) in [
      ('juvenile', null, Line.gentle, null),
      ('adult', 60, Line.gentle, AdultForm.lumen),
      ('adult', 59, Line.gentle, AdultForm.mope),
    ]) {
      test('a version 5 $stage with $quality% care quality gets the line and '
          'form it earned', () {
        final json = jsonDecode(_fixture(version: 5)) as Map<String, Object?>;
        (json['pet']! as Map<String, Object?>).addAll({
          'stage': stage,
          'juvenileCareQuality': quality,
        });

        final pet = SaveCodec.decode(json).pet;

        expect(pet.name, 'Pip');
        expect(pet.stage.name, stage);
        expect(pet.line, line);
        expect(pet.form, form);
        expect(pet.grewUnseen, isFalse);
        expect(
          [pet.agility, pet.smarts, pet.strength, pet.bond],
          [12, 9, 5, 18],
        );
      });
    }

    test('an Elder past day 28 in a version 9 save retires in the game', () {
      final json = jsonDecode(_fixture(version: 9)) as Map<String, Object?>;
      (json['pet']! as Map<String, Object?>).addAll({
        'stage': 'elder',
        'seenStage': 'elder',
        'hatchedAt': '2026-11-20T08:30:00.000Z',
        'juvenileCareQuality': 73,
        'line': 'clever',
        'form': 'sage',
      });

      final loaded = SaveCodec.decode(json);
      expect(loaded.pet.retired, isFalse);
      final pet = CatchUp.run(
        loaded.pet,
        loaded.lastSeen,
        loaded.lastSeen.add(const Duration(minutes: 1)),
      ).after;

      expect(pet.retired, isTrue);
      expect(pet.name, 'Pip');
      expect(pet.coins, 42);
      expect(pet.genome, loaded.pet.genome);
    });

    test('an Adult past day 25 in a version 8 save becomes an Elder the '
        'player has still to see', () {
      final json = jsonDecode(_fixture(version: 8)) as Map<String, Object?>;
      (json['pet']! as Map<String, Object?>).addAll({
        'stage': 'adult',
        'seenStage': 'adult',
        'hatchedAt': '2026-11-20T08:30:00.000Z',
        'juvenileCareQuality': 73,
        'line': 'clever',
        'form': 'sage',
      });

      final loaded = SaveCodec.decode(json);
      expect(loaded.pet.stage, LifeStage.adult);
      final pet = CatchUp.run(
        loaded.pet,
        loaded.lastSeen,
        loaded.lastSeen.add(const Duration(minutes: 1)),
      ).after;

      expect(pet.stage, LifeStage.elder);
      expect(pet.grewUnseen, isTrue);
      expect(pet.name, 'Pip');
      expect(pet.form, AdultForm.sage);
      expect(pet.genome, loaded.pet.genome);
      expect(
        [pet.agility, pet.smarts, pet.strength, pet.bond],
        [12, 9, 5, 18],
      );
    });

    test('a retired Elder survives a save and load', () {
      final elder = Save(
        pet: pet.copyWith(
          stage: LifeStage.elder,
          seenStage: LifeStage.elder,
          retired: true,
        ),
        lastSeen: save.lastSeen,
        reminders: save.reminders,
      );

      expect(SaveCodec.decode(SaveCodec.encode(elder)), elder);
    });

    for (var version = 1; version < 4; version++) {
      test('an egg in a version $version save counts as laid when last '
          'seen', () {
        final json =
            jsonDecode(_fixture(version: version)) as Map<String, Object?>;
        (json['pet']! as Map<String, Object?>).addAll({
          'name': null,
          'stage': 'egg',
          'hatchedAt': null,
        });

        final loaded = SaveCodec.decode(json);

        expect(loaded.pet.stage, LifeStage.egg);
        expect(loaded.pet.seenStage, LifeStage.hatchling);
        expect(loaded.pet.egg, EggProgress(laidAt: loaded.lastSeen));
        expect(loaded.pet.fullness, 62);
        expect(loaded.pet.coins, 42);
        // The seed comes from when it was laid, the same at every load.
        expect(
          loaded.pet.seed,
          loaded.lastSeen.microsecondsSinceEpoch & 0xFFFFFFFF,
        );
        expect(loaded.pet.genome, Genome.fromSeed(loaded.pet.seed!));
        expect(SaveCodec.decode(json), loaded);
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
