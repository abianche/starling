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

/// A genome for every pair of wings and tail, with every variant of the other
/// genes among them.
final _everyWingsAndTail = [
  for (final wings in WingsGene.values)
    for (final tail in TailGene.values)
      () {
        final i = wings.index * TailGene.values.length + tail.index;
        T pick<T>(List<T> variants) => variants[i % variants.length];
        return Genome(
          body: BodyGene
              .values[(wings.index + tail.index) % BodyGene.values.length],
          eyes: pick(EyesGene.values),
          wings: wings,
          tail: tail,
          markings: pick(MarkingsGene.values),
          palette: pick(PaletteGene.values),
        );
      }(),
];

/// When, in seconds, [part] turns back while [frames] play.
List<double> _turns(List<Frame> frames, int Function(Pose pose) part) {
  final turns = <double>[];
  var (time, last, direction) = (0.0, part(frames.first.$2), 0);
  for (final (_, pose, length) in frames) {
    final step = (part(pose) - last).sign;
    if (step != 0 && step != direction) {
      turns.add(time);
      direction = step;
    }
    last = part(pose);
    time += length;
  }
  return turns;
}

/// How many separate pieces the creature in [grid] has inside its outline.
int _pieces(Grid grid) {
  bool filled((int, int) at) {
    final (x, y) = at;
    if (x < 0 || y < 0 || y >= grid.length || x >= grid[y].length) return false;
    final colour = grid[y][x];
    return colour != null && colour != ink && colour != _shadow;
  }

  final seen = <(int, int)>{};
  var pieces = 0;
  for (var y = 0; y < grid.length; y++) {
    for (var x = 0; x < grid[y].length; x++) {
      if (!filled((x, y)) || !seen.add((x, y))) continue;
      pieces++;
      final queue = [(x, y)];
      while (queue.isNotEmpty) {
        final (x, y) = queue.removeLast();
        for (final next in [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)]) {
          if (filled(next) && seen.add(next)) queue.add(next);
        }
      }
    }
  }
  return pieces;
}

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
    for (final genome in _everyWingsAndTail) {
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
          final reason = '$genome, ${form.name}, ${pose.name}, elder: $elder';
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
      // Below the head feathers, which drag behind.
      final moved = [
        for (final row in _rows(rest, 16, 41))
          [
            for (var x = 0; x < row.length; x++)
              x < by ? null : row.elementAtOrNull(x - by),
          ],
      ];
      expect(_rows(grid, 16, 41), moved, reason: pose.name);
      // Below the tail, which drags too.
      expect(_rows(grid, 56, 64), _rows(rest, 56, 64), reason: pose.name);
    }
  });

  test('idle breathes, happy hops, sad and sick sway', () {
    Set<Pose> poses(Expression look) => {
      for (final (_, pose, _) in animations[look]!) pose,
    };
    expect(poses(Expression.idle), {Pose.rest, Pose.low});
    expect(poses(Expression.happy), contains(Pose.top));
    expect(poses(Expression.asleep), {Pose.rest, Pose.low});
    for (final look in [Expression.sad, Expression.sick]) {
      expect(
        poses(look),
        containsAll([Pose.leanFarLeft, Pose.leanFarRight]),
      );
    }
  });

  test('each part moves on its own, on any wings, tail and form', () {
    for (final genome in _everyWingsAndTail) {
      for (final form in CreatureForm.values) {
        final rest = _frame(Pose.rest, genome: genome, form: form);
        final poses = [
          Pose.wingsOut,
          Pose.tailUp,
          Pose.tailDown,
          Pose.crestLeft,
          Pose.crestRight,
        ];
        for (final pose in poses) {
          expect(
            _frame(pose, genome: genome, form: form),
            isNot(rest),
            reason: '$genome, ${form.name}, ${pose.name}',
          );
        }
      }
    }
  });

  test('a moving tail stays in one piece, on any body and form', () {
    for (final tail in TailGene.values) {
      for (final body in BodyGene.values) {
        final genome = plainGenome.copyWith(tail: tail, body: body);
        for (final form in CreatureForm.values) {
          // Below the head feathers and the stray ones, which can be loose.
          int pieces(Pose pose) => _pieces(
            _rows(
              _frame(
                pose,
                genome: genome,
                form: form,
                expression: Expression.asleep,
              ),
              36,
              64,
            ),
          );
          final rest = pieces(Pose.rest);
          for (final pose in Pose.values.where((pose) => pose.tail != 0)) {
            expect(
              pieces(pose),
              lessThanOrEqualTo(rest),
              reason: '${tail.name}, ${body.name}, ${form.name}, ${pose.name}',
            );
          }
        }
      }
    }
  });

  test('the wings open during a hop', () {
    int width(Pose pose) {
      final grid = _frame(pose);
      final columns = [
        for (final row in grid)
          for (final (x, colour) in row.indexed)
            if (colour != null) x,
      ];
      return columns.reduce(math.max) - columns.reduce(math.min);
    }

    expect(width(Pose.rising), greaterThan(width(Pose.crouch)));
    expect(width(Pose.top), greaterThan(width(Pose.rising)));
  });

  test('nothing goes back and forth three times a second', () {
    const rest = (Expression.idle, Pose.rest, 1.0);
    final played = {
      for (final MapEntry(:key, :value) in animations.entries)
        key.name: [...value, ...value],
      for (final gesture in Gesture.values)
        gesture.name: [rest, ...gesture.frames, rest],
    };
    final parts = <int Function(Pose)>[
      (pose) => pose.squash,
      (pose) => pose.lift,
      (pose) => pose.lean,
      (pose) => pose.wings,
      (pose) => pose.tail,
      (pose) => pose.crest,
    ];
    for (final MapEntry(key: name, value: frames) in played.entries) {
      for (final (i, part) in parts.indexed) {
        final turns = _turns(frames, part);
        for (var t = 2; t < turns.length; t++) {
          expect(
            turns[t] - turns[t - 2],
            greaterThan(1 / 3),
            reason: '$name, part $i',
          );
        }
      }
    }
  });

  for (final (name, expression) in const [
    ('a blink', Expression.asleep),
    ('a look to the left', Expression.lookLeft),
    ('a look to the right', Expression.lookRight),
  ]) {
    test('$name changes only the eyes', () => _expectOnlyEyes(expression));
  }
}

/// Checks that [expression] differs from idle around the eyes, and only there.
void _expectOnlyEyes(Expression expression) {
  for (final form in CreatureForm.values) {
    final open = _frame(Pose.rest, form: form);
    final shut = _frame(Pose.rest, form: form, expression: expression);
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
}
