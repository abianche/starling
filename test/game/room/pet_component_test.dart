import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/widgets.dart' show FilterQuality, GlobalKey, Size;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/art/animation.dart';
import 'package:starling/art/creature.dart';
import 'package:starling/domain/genome.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/game/room/idle_gestures.dart';
import 'package:starling/game/room/pet_component.dart';
import 'package:starling/game/room/pet_effects.dart';
import 'package:starling/game/room/pet_look.dart';
import 'package:starling/game/room/pet_sprites.dart';
import 'package:starling/game/room/room_component.dart';
import 'package:starling/game/starling_game.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/evolution_moment.dart';
import 'package:starling/state/pet.dart';

import '../../data/fake_save_repository.dart';
import '../../state/fake_clock.dart';
import '../../domain/raised_pet.dart';

/// How many different frames the animations of a form have, egg included.
final int _framesPerForm =
    1 +
    {
      for (final frames in [
        ...animations.values,
        for (final gesture in Gesture.values) gesture.frames,
      ])
        for (final (expression, pose, _) in frames) (expression, pose),
    }.length;

/// The real pet provider, starting from [initial], whose state a test can
/// set directly.
class _TestPet extends Pet {
  _TestPet(this.initial);

  final PetState initial;

  @override
  PetState build() {
    super.build();
    return initial;
  }

  void show(PetState pet) => state = pet;
}

/// Waits as long as possible for every gesture, then makes the one at [pick]
/// in the pet's temperament.
class _Dice implements Random {
  int pick = 0;

  @override
  double nextDouble() => 0.999;

  @override
  int nextInt(int max) => pick;

  @override
  bool nextBool() => throw UnimplementedError();
}

void main() {
  final awake = raisedPet.copyWith(mood: 50);

  group('PetLook.of', () {
    test('an egg looks like an egg, whatever its state', () {
      final egg = PetState.newEgg(DateTime(2026, 12, 20, 12), seed: 1);
      expect(PetLook.of(egg), PetLook.egg);
      expect(
        PetLook.of(egg.copyWith(sick: true, rest: Rest.night)),
        PetLook.egg,
      );
    });

    test('follows Mood: happy at 75 and up, sad below 25', () {
      expect(PetLook.of(awake.copyWith(mood: 75)), PetLook.happy);
      expect(PetLook.of(awake.copyWith(mood: 74)), PetLook.idle);
      expect(PetLook.of(awake.copyWith(mood: 25)), PetLook.idle);
      expect(PetLook.of(awake.copyWith(mood: 24)), PetLook.sad);
    });

    test('asleep while napping or at night, whatever the Mood', () {
      for (final rest in [Rest.napping, Rest.night]) {
        expect(
          PetLook.of(awake.copyWith(rest: rest, mood: 100)),
          PetLook.asleep,
        );
        expect(PetLook.of(awake.copyWith(rest: rest, mood: 0)), PetLook.asleep);
      }
    });

    test('sick shows over asleep and Mood', () {
      expect(
        PetLook.of(awake.copyWith(sick: true, rest: Rest.night)),
        PetLook.sick,
      );
      expect(PetLook.of(awake.copyWith(sick: true, mood: 100)), PetLook.sick);
    });
  });

  group('in the room', () {
    // A 1080×2400 phone at 2.625x.
    const dpr = 2.625;
    const screen = Size(1080 / dpr, 2400 / dpr);

    late ProviderContainer container;
    late _TestPet notifier;
    late _Dice dice;

    final room = FlameTester<StarlingGame>(
      StarlingGame.new,
      createGameWidget: (game) => RiverpodAwareGameWidget(
        key: GlobalKey<RiverpodAwareGameWidgetState<StarlingGame>>(),
        game: game,
      ),
      pumpWidget: (gameWidget, tester) async {
        tester.view
          ..physicalSize = const Size(1080, 2400)
          ..devicePixelRatio = dpr;
        addTearDown(tester.view.reset);

        container = ProviderContainer.test(
          overrides: [
            // Midday, so the pet stays awake.
            clockProvider.overrideWithValue(
              FakeClock(DateTime(2026, 12, 20, 12)).clock,
            ),
            ...saveOverrides(),
            gestureRandomProvider.overrideWithValue(dice = _Dice()),
            petProvider.overrideWith(() => notifier = _TestPet(awake)),
          ],
        );
        await tester.pumpWidget(
          UncontrolledProviderScope(container: container, child: gameWidget),
        );
      },
    );

    Iterable<T> effects<T extends Component>(PetComponent pet) {
      pet.game.processLifecycleEvents();
      return pet.children.whereType<T>();
    }

    /// Waits for the room to load and returns the pet in it.
    Future<PetComponent> petIn(StarlingGame game, WidgetTester tester) async {
      await tester.runAsync(game.ready);
      // Builds the game widget again, which registers the pet's listener.
      await tester.pump();
      return game.descendants().whereType<PetComponent>().single;
    }

    Future<void> show(WidgetTester tester, PetState pet) async {
      notifier.show(pet);
      await tester.pump();
    }

    /// Taps the middle of the pet.
    Future<void> tapPet(StarlingGame game, WidgetTester tester) async {
      final pet = game.descendants().whereType<PetComponent>().single;
      await tester.tapAt(
        game.camera.localToGlobal(pet.absoluteCenter).toOffset(),
      );
      // Lets Flame's tap recogniser finish its countdown.
      await tester.pump(const Duration(milliseconds: 100));
    }

    /// Gives frames real time to be drawn: each one takes a turn of it to
    /// become an image.
    Future<void> letDraw(WidgetTester tester, {int forms = 2}) async {
      for (var i = 0; i < forms * _framesPerForm; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pump(Duration.zero);
      }
    }

    /// Checks that [pet] shows exactly the drawing of [genome] as [form] with
    /// [look], in the frame its animation has reached.
    Future<void> expectDrawn(
      WidgetTester tester,
      PetComponent pet,
      Genome genome,
      PetLook look, {
      CreatureForm form = CreatureForm.fledgling,
      bool elder = false,
      bool glow = false,
    }) async {
      final (shown, drawn) = (await tester.runAsync(() async {
        final ticker = pet.animationTicker!;
        final frames = glow ? null : animations[look.expression];
        expect(ticker.spriteAnimation.frames, hasLength(frames?.length ?? 1));
        final frame = frames?[ticker.currentIndex];
        final image = await gridImage(
          frame == null
              ? drawPet(genome, form, look, elder: elder, glow: glow)
              : creatureFrame(
                  genome: genome,
                  form: form,
                  expression: frame.$1,
                  pose: frame.$2,
                  elder: elder,
                ),
        );
        return (
          await ticker.getSprite().image.toByteData(),
          await image.toByteData(),
        );
      }))!;
      expect(
        shown!.buffer.asUint8List(),
        drawn!.buffer.asUint8List(),
        reason: '$genome, ${form.name}, ${look.name}',
      );
    }

    room.testGameWidget(
      'draws another genome when a new pet comes',
      verify: (game, tester) async {
        final pet = await petIn(game, tester);
        await expectDrawn(tester, pet, awake.genome, PetLook.idle);

        // Two in a row: the first is still being drawn when the second comes.
        final laid = DateTime(2026, 12, 20, 12);
        await show(tester, PetState.newEgg(laid, seed: 2));
        final egg = PetState.newEgg(laid, seed: 3);
        await show(tester, egg);
        await letDraw(tester);

        expect(egg.genome.palette, isNot(awake.genome.palette));
        await expectDrawn(tester, pet, egg.genome, PetLook.egg);
      },
    );

    room.testGameWidget(
      'stands in its place in the room',
      verify: (game, tester) async {
        final pet = await petIn(game, tester);

        expect(pet.size, Vector2.all(64.0 + 2 * frameMargin));
        expect(pet.absoluteCenter, RoomComponent.petPosition);
        expect(pet.current, PetLook.idle);
      },
    );

    room.testGameWidget(
      'a change of look switches the animation',
      verify: (game, tester) async {
        final pet = await petIn(game, tester);
        final pets = {
          PetLook.egg: PetState.newEgg(DateTime(2026, 12, 20, 12), seed: 1),
          PetLook.asleep: awake.copyWith(rest: Rest.night),
          PetLook.sick: awake.copyWith(sick: true),
          PetLook.happy: awake.copyWith(mood: 90),
          PetLook.sad: awake.copyWith(mood: 10),
          PetLook.idle: awake,
        };
        expect(pets.keys.toSet(), PetLook.values.toSet());

        for (final MapEntry(key: look, value: state) in pets.entries) {
          await show(tester, state);
          expect(pet.current, look);
          await expectDrawn(tester, pet, state.genome, look);
        }
      },
    );

    final swift = awake.copyWith(stage: LifeStage.juvenile, line: Line.swift);

    room.testGameWidget(
      'the sprite changes when the stage changes, after one animation',
      verify: (game, tester) async {
        final pet = await petIn(game, tester);
        EvolutionPhase? phase() => container.read(evolutionMomentProvider);
        await expectDrawn(tester, pet, awake.genome, PetLook.idle);

        await show(tester, swift);
        expect(phase(), EvolutionPhase.growing);
        await letDraw(tester, forms: 4);
        await expectDrawn(
          tester,
          pet,
          awake.genome,
          PetLook.idle,
          glow: true,
        );

        // Everything the evolution animation shows, in order.
        final shown = [pet.animation!];
        for (var i = 0; i < 100 && phase() == EvolutionPhase.growing; i++) {
          game.update(0.05);
          if (pet.animation != shown.last) shown.add(pet.animation!);
        }
        expect(shown, hasLength(7));
        expect(phase(), EvolutionPhase.announced);
        await letDraw(tester);
        await expectDrawn(
          tester,
          pet,
          awake.genome,
          PetLook.idle,
          form: CreatureForm.swift,
        );

        container
            .read(evolutionMomentProvider.notifier)
            .dismiss(LifeStage.juvenile);
        await tester.pump();
        await letDraw(tester);
        final last = pet.animation;
        for (var i = 0; i < 100; i++) {
          game.update(0.05);
          expect(pet.animation, same(last));
        }
        expect(phase(), isNull);
      },
    );

    room.testGameWidget(
      'a tap while the pet grows does nothing',
      verify: (game, tester) async {
        await petIn(game, tester);
        await show(tester, swift);

        await tapPet(game, tester);

        expect(container.read(petProvider).mood, 50);
      },
    );

    for (final phase in EvolutionPhase.values) {
      room.testGameWidget(
        'growing again while ${phase.name} plays a new animation, into the '
        'newest form',
        verify: (game, tester) async {
          final pet = await petIn(game, tester);
          await show(tester, swift);
          await letDraw(tester, forms: 4);
          game.update(phase == EvolutionPhase.growing ? 1 : 5);
          expect(container.read(evolutionMomentProvider), phase);

          await show(
            tester,
            swift.copyWith(stage: LifeStage.adult, form: AdultForm.darter),
          );
          await letDraw(tester, forms: 6);
          expect(
            container.read(evolutionMomentProvider),
            EvolutionPhase.growing,
          );
          await expectDrawn(
            tester,
            pet,
            awake.genome,
            PetLook.idle,
            glow: true,
          );

          game.update(5);
          await letDraw(tester);
          expect(
            container.read(evolutionMomentProvider),
            EvolutionPhase.announced,
          );
          await expectDrawn(
            tester,
            pet,
            awake.genome,
            PetLook.idle,
            form: CreatureForm.darter,
          );
        },
      );
    }

    room.testGameWidget(
      'an Adult flickers into an Elder of the same form',
      verify: (game, tester) async {
        final pet = await petIn(game, tester);
        final elder = swift.copyWith(
          stage: LifeStage.elder,
          form: AdultForm.darter,
          seenStage: LifeStage.adult,
        );
        await show(tester, elder);
        await letDraw(tester, forms: 4);
        game.update(5);
        await letDraw(tester);

        expect(
          container.read(evolutionMomentProvider),
          EvolutionPhase.announced,
        );
        await expectDrawn(
          tester,
          pet,
          awake.genome,
          PetLook.idle,
          form: CreatureForm.darter,
          elder: true,
        );

        await show(
          tester,
          elder.copyWith(seenStage: LifeStage.elder, rest: Rest.napping),
        );
        expect(effects<SleepingZs>(pet).single.slowness, elderSlowness);
      },
    );

    room.testGameWidget(
      'a new egg ends the animation',
      verify: (game, tester) async {
        final pet = await petIn(game, tester);
        await show(tester, swift);
        await letDraw(tester, forms: 4);

        final egg = PetState.newEgg(DateTime(2026, 12, 20, 12), seed: 3);
        await show(tester, egg);
        await letDraw(tester);
        game.update(5);

        expect(container.read(evolutionMomentProvider), isNull);
        await expectDrawn(tester, pet, egg.genome, PetLook.egg);
      },
    );

    room.testGameWidget(
      'tapping the pet cuddles it',
      verify: (game, tester) async {
        await petIn(game, tester);

        await tapPet(game, tester);

        expect(container.read(petProvider).mood, 55);
      },
    );

    room.testGameWidget(
      'plays every frame of the animation in turn, with no smoothing',
      verify: (game, tester) async {
        final pet = await petIn(game, tester);
        final frames = animations[Expression.idle]!;
        pet.animationTicker!.reset();

        for (var i = 0; i <= frames.length; i++) {
          final index = i % frames.length;
          expect(pet.animationTicker!.currentIndex, index);
          await expectDrawn(tester, pet, awake.genome, PetLook.idle);
          pet.update(frames[index].$3 + 1e-6);
        }
        expect(pet.paint.filterQuality, FilterQuality.none);
      },
    );

    /// Lets the idle pet breathe until it starts [gesture], and returns how
    /// many seconds that took.
    double waitFor(PetComponent pet, Gesture gesture) {
      bool playing() {
        final animation = pet.animation!;
        return !animation.loop &&
            animation.frames.length == gesture.frames.length &&
            animation.frames.first.stepTime == gesture.frames.first.$3;
      }

      var steps = 0;
      for (; steps < 400 && !playing(); steps++) {
        pet.update(0.05);
      }
      expect(playing(), isTrue, reason: gesture.name);
      return steps * 0.05;
    }

    room.testGameWidget(
      'an idle pet blinks and makes gestures, then breathes again',
      verify: (game, tester) async {
        final pet = await petIn(game, tester);
        final breath = pet.animation;

        waitFor(pet, Gesture.blink);
        pet.update(0.2);
        expect(pet.animation, same(breath));

        // A Fledgling has one of each besides the blink.
        for (final gesture in Gesture.values.skip(1)) {
          dice.pick = gesture.index - 1;
          waitFor(pet, gesture);
          expect(pet.current, PetLook.idle);

          // Every frame, then back to the breath.
          final frames = <int>{};
          for (var i = 0; i < 100 && pet.animation != breath; i++) {
            frames.add(pet.animationTicker!.currentIndex);
            pet.update(0.05);
          }
          expect(frames, hasLength(gesture.frames.length));
          expect(pet.animation, same(breath), reason: gesture.name);
          expect(pet.animationTicker!.currentIndex, 0);
        }
      },
    );

    room.testGameWidget(
      'a change of look, a cuddle or growing interrupts a gesture',
      verify: (game, tester) async {
        final pet = await petIn(game, tester);
        final breath = pet.animation;

        waitFor(pet, Gesture.lookAround);
        await show(tester, awake.copyWith(sick: true));
        expect(pet.current, PetLook.sick);
        await expectDrawn(tester, pet, awake.genome, PetLook.sick);
        await show(tester, awake);
        expect(pet.animation, same(breath));

        waitFor(pet, Gesture.lookAround);
        await tapPet(game, tester);
        expect(pet.current, PetLook.happy);
        game.update(CuddleHeart.length);
        expect(pet.current, PetLook.idle);
        expect(pet.animation, same(breath));

        waitFor(pet, Gesture.lookAround);
        await show(tester, swift);
        // The breath, or the flicker if it's drawn already: only gestures
        // don't loop.
        expect(pet.animation!.loop, isTrue);
        await letDraw(tester, forms: 4);
        await expectDrawn(
          tester,
          pet,
          awake.genome,
          PetLook.idle,
          glow: true,
        );
      },
    );

    room.testGameWidget(
      'the pet has the temperament of its line',
      verify: (game, tester) async {
        final pet = await petIn(game, tester);
        await show(tester, swift.copyWith(seenStage: LifeStage.juvenile));
        await letDraw(tester);

        // A wing shuffle for Swift, but the last gesture for the young.
        dice.pick = 3;
        // At most 12 seconds × 0.6, and the rest of a breath.
        expect(waitFor(pet, Gesture.wingShuffle), lessThan(9));
      },
    );

    for (final (stage, atLeast, atMost) in [
      (LifeStage.adult, 5.5, 7.5),
      // Half as long again.
      (LifeStage.elder, 8.5, 11.0),
    ]) {
      room.testGameWidget(
        'the longest wait for a blink, ${stage.name}',
        verify: (game, tester) async {
          final pet = await petIn(game, tester);
          await show(
            tester,
            // Sturdy, whose other gestures come well after the first blink.
            awake.copyWith(
              line: Line.sturdy,
              stage: stage,
              form: AdultForm.bulwark,
              seenStage: stage,
            ),
          );
          await letDraw(tester);

          // Found by its length, which is longer for an Elder too.
          var time = 0.0;
          while (pet.animation!.frames.length != 1 && time < 20) {
            pet.update(0.05);
            time += 0.05;
          }
          expect(time, inInclusiveRange(atLeast, atMost));
        },
      );
    }

    room.testGameWidget(
      'only an idle pet makes gestures',
      verify: (game, tester) async {
        final pet = await petIn(game, tester);
        for (final state in [
          awake.copyWith(mood: 90),
          awake.copyWith(mood: 10),
          awake.copyWith(sick: true),
          awake.copyWith(rest: Rest.napping),
        ]) {
          await show(tester, state);
          final animation = pet.animation;
          for (var i = 0; i < 400; i++) {
            pet.update(0.05);
            expect(pet.animation, same(animation));
          }
        }
      },
    );

    room.testGameWidget(
      'a cuddle plays the reaction once, then the look comes back',
      verify: (game, tester) async {
        final pet = await petIn(game, tester);

        await tapPet(game, tester);
        final heart = effects<CuddleHeart>(pet).single;
        expect(pet.current, PetLook.happy);

        // A second cuddle counts, but doesn't start the reaction over.
        await tapPet(game, tester);
        expect(container.read(petProvider).mood, 60);
        expect(effects<CuddleHeart>(pet).single, same(heart));

        final ys = [heart.y];
        while (heart.isMounted && ys.length < 100) {
          game.update(0.05);
          ys.add(heart.y);
        }
        expect(ys.length * 0.05, lessThanOrEqualTo(CuddleHeart.length));
        expect(ys.last, lessThan(ys.first));
        expect(ys.every((y) => y == y.roundToDouble()), isTrue);
        expect(pet.current, PetLook.idle);

        for (var i = 0; i < 100; i++) {
          game.update(0.05);
          expect(effects<CuddleHeart>(pet), isEmpty);
          expect(pet.current, PetLook.idle);
        }

        // The next cuddle plays it again.
        await tapPet(game, tester);
        expect(effects<CuddleHeart>(pet), hasLength(1));
      },
    );

    room.testGameWidget(
      'a cuddled sick pet gets the heart but still looks sick',
      verify: (game, tester) async {
        final pet = await petIn(game, tester);
        await show(tester, awake.copyWith(sick: true));

        await tapPet(game, tester);

        expect(effects<CuddleHeart>(pet), hasLength(1));
        expect(pet.current, PetLook.sick);
      },
    );

    room.testGameWidget(
      'a sleeping pet has "z"s and no reaction to a tap',
      verify: (game, tester) async {
        final pet = await petIn(game, tester);
        expect(effects<SleepingZs>(pet), isEmpty);

        await show(tester, awake.copyWith(rest: Rest.napping));
        expect(effects<SleepingZs>(pet), hasLength(1));
        await tapPet(game, tester);
        expect(effects<CuddleHeart>(pet), isEmpty);
        expect(pet.current, PetLook.asleep);

        await show(tester, awake);
        expect(effects<SleepingZs>(pet), isEmpty);
      },
    );

    room.testGameWidget(
      'falling asleep, growing or a new egg ends the reaction',
      verify: (game, tester) async {
        final pet = await petIn(game, tester);
        final ends = {
          PetLook.asleep: awake.copyWith(rest: Rest.napping),
          PetLook.idle: swift,
          PetLook.egg: PetState.newEgg(DateTime(2026, 12, 20, 12), seed: 1),
        };
        for (final MapEntry(key: look, value: state) in ends.entries) {
          await show(tester, awake);
          await tapPet(game, tester);
          expect(effects<CuddleHeart>(pet), hasLength(1));

          await show(tester, state);
          expect(effects<CuddleHeart>(pet), isEmpty, reason: look.name);
          expect(pet.current, look);
        }
      },
    );

    room.testGameWidget(
      'tapping an egg warms and wobbles it, without a cuddle',
      verify: (game, tester) async {
        final pet = await petIn(game, tester);
        final egg = PetState.newEgg(DateTime(2026, 12, 20, 12), seed: 1);
        await show(tester, egg);
        expect(pet.animation, same(pet.animations![PetLook.egg]));
        final rest = pet.x;

        await tapPet(game, tester);
        final xs = <double>{};
        for (var i = 0; i < 30; i++) {
          game.update(0.02);
          xs.add(pet.x);
        }

        expect(container.read(petProvider).egg!.warmTaps, 1);
        expect(container.read(petProvider).mood, 100);
        expect(container.read(petProvider).bond, 0);
        expect(xs.length, greaterThan(1));
        expect(xs.every((x) => (x - rest).abs() <= 2), isTrue);
        expect(pet.x, rest);
      },
    );

    room.testGameWidget(
      'tapping beside the pet does nothing',
      verify: (game, tester) async {
        await petIn(game, tester);

        await tester.tapAt(Offset(screen.width / 2, screen.height / 4));
        await tester.pump(const Duration(milliseconds: 100));

        expect(container.read(petProvider).mood, 50);
      },
    );
  });
}
