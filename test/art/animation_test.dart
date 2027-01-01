import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:starling/art/animation.dart';
import 'package:starling/art/creature.dart';
import 'package:starling/art/pixels.dart';
import 'package:starling/domain/genome.dart';

import 'genomes.dart';

const _shadow = '#2B214026';

Grid _frame(
  Pose pose, {
  Genome genome = plainGenome,
  CreatureForm form = CreatureForm.sage,
  Expression expression = Expression.idle,
  bool elder = false,
}) => creatureFrame(
  genome: genome,
  form: form,
  expression: expression,
  pose: pose,
  elder: elder,
);

/// The first row of [grid] with anything of the creature on it.
int _top(Grid grid) =>
    grid.indexWhere((row) => row.any((c) => c != null && c != _shadow));

/// The rows of [grid] from [from] to [to] in the 64×64 drawing.
Grid _rows(Grid grid, int from, int to) =>
    grid.sublist(frameMargin + from, frameMargin + to);

void main() {
  test('a pet at rest is the still drawing, with a margin', () {
    for (final form in CreatureForm.values) {
      for (final expression in animations.keys) {
        final frame = _frame(Pose.rest, form: form, expression: expression);
        final drawing = creature(
          genome: plainGenome,
          form: form,
          expression: expression,
        );
        expect(frame, hasLength(64 + 2 * frameMargin));
        expect([
          for (final row in _rows(frame, 0, 64))
            row.sublist(frameMargin, frameMargin + 64),
        ], drawing);
      }
    }
  });

  test('every pose keeps the whole creature, inside an unbroken outline', () {
    for (var seed = 0; seed < 40; seed++) {
      final genome = Genome.fromSeed(seed);
      for (final (form, elder) in [
        for (final form in CreatureForm.values) (form, false),
        for (final form in CreatureForm.values)
          if (form.isAdult) (form, true),
      ]) {
        for (final pose in Pose.values) {
          final grid = _frame(
            pose,
            elder: elder,
            genome: genome,
            form: form,
            expression: Expression.sick,
          );
          final reason =
              'seed $seed, ${form.name}, ${pose.name}, elder: $elder';
          final last = grid.length - 1;
          var open = 0;
          for (final (y, row) in grid.indexed) {
            for (final (x, colour) in row.indexed) {
              if (colour == null || colour == _shadow || colour == ink) {
                continue;
              }
              // Off the edge is as good as cut off.
              if (x == 0 || y == 0 || x == last || y == last) {
                open++;
                continue;
              }
              final around = [
                grid[y - 1][x],
                grid[y + 1][x],
                row[x - 1],
                row[x + 1],
              ];
              if (around.contains(null) || around.contains(_shadow)) open++;
            }
          }
          expect(open, 0, reason: reason);
        }
      }
    }
  });

  test('a hop lifts the creature and leaves its shadow on the ground', () {
    final rest = _frame(Pose.rest);
    expect(_top(rest) - _top(_frame(Pose.rising)), 3);
    expect(_top(rest) - _top(_frame(Pose.top)), 6);
    expect(_top(_frame(Pose.crouch)) - _top(rest), 2);

    for (final pose in [Pose.rising, Pose.top]) {
      final grid = _frame(pose);
      expect(
        [
          for (final (y, row) in grid.indexed)
            if (row.contains(_shadow)) y - frameMargin,
        ],
        [60, 61, 62],
        reason: pose.name,
      );
    }
  });

  test('a sway moves the head as one piece and leaves the feet in place', () {
    final rest = _frame(Pose.rest, expression: Expression.sad);
    for (final (pose, by) in const [
      (Pose.leanLeft, -1),
      (Pose.leanFarLeft, -2),
      (Pose.leanRight, 1),
      (Pose.leanFarRight, 2),
    ]) {
      final grid = _frame(pose, expression: Expression.sad);
      final moved = [
        for (final row in _rows(rest, 0, 41))
          [
            for (var x = 0; x < row.length; x++)
              x < by ? null : row.elementAtOrNull(x - by),
          ],
      ];
      expect(_rows(grid, 0, 41), moved, reason: pose.name);
      expect(_rows(grid, 52, 64), _rows(rest, 52, 64), reason: pose.name);
    }
  });

  test('idle breathes and blinks, happy hops, sad and sick sway', () {
    Set<Pose> poses(Expression look) => {
      for (final (_, pose, _) in animations[look]!) pose,
    };
    expect(poses(Expression.idle), {Pose.rest, Pose.low});
    expect(
      animations[Expression.idle]!.where(
        (frame) => frame.$1 == Expression.asleep,
      ),
      hasLength(1),
    );
    expect(poses(Expression.happy), contains(Pose.top));
    expect(poses(Expression.asleep), {Pose.rest, Pose.low});
    for (final look in [Expression.sad, Expression.sick]) {
      expect(
        poses(look),
        containsAll([Pose.leanFarLeft, Pose.leanFarRight]),
      );
    }
  });

  test('a blink changes only the eyes', () {
    for (final form in CreatureForm.values) {
      final open = _frame(Pose.rest, form: form);
      final shut = _frame(
        Pose.rest,
        form: form,
        expression: Expression.asleep,
      );
      final eyeRow = switch (form) {
        CreatureForm.hatchling => 41.0,
        CreatureForm.fledgling => 36.0,
        CreatureForm.swift ||
        CreatureForm.clever ||
        CreatureForm.sturdy ||
        CreatureForm.gentle => 32.0,
        _ => 29.0,
      };
      // Round eyes with their rim, which leaves out the beak and the cheeks.
      final spread = (9 * math.sqrt(form.slim) - 1) * form.face;
      final (rx, ry) = (4.3 * form.face + 1, 5.3 * form.face + 1);
      var changed = 0;
      for (var y = 0; y < 64; y++) {
        for (var x = 0; x < 64; x++) {
          final (row, column) = (y + frameMargin, x + frameMargin);
          if (open[row][column] == shut[row][column]) continue;
          changed++;
          expect(
            ellipseIn(x, y, 32 - spread, eyeRow, rx, ry) ||
                ellipseIn(x, y, 32 + spread, eyeRow, rx, ry),
            isTrue,
            reason: '${form.name} at $x, $y',
          );
        }
      }
      expect(changed, isPositive, reason: form.name);
    }
  });
}
