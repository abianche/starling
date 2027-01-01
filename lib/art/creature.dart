/// The 64×64 creature: one parametric design. The genome gives the
/// individual, the form its proportions, head feathers and own mark, and the
/// expression its face.
library;

import 'dart:math' as math;

import '../domain/genome.dart';
import 'palettes.dart';
import 'pixels.dart';

/// What a creature has grown into: the two young stages, the four Juvenile
/// lines and the nine adult forms. Each has proportions and a mark that show
/// on any genome.
enum CreatureForm {
  hatchling(
    scale: 0.62,
    face: 0.72,
    limbs: 0.7,
    slim: 1.06,
    tufts: 1,
    mark: FormMark.down,
  ),
  fledgling(scale: 0.78, face: 0.88, limbs: 0.8, slim: 1.0, tufts: 2),
  swift(
    scale: 0.9,
    face: 0.95,
    slim: 0.86,
    tufts: 3,
    mark: FormMark.swept,
  ),
  clever(
    scale: 0.9,
    face: 0.95,
    slim: 1.0,
    tufts: 2,
    mark: FormMark.shortBrows,
  ),
  sturdy(scale: 0.9, face: 0.95, slim: 1.12, tufts: 1),
  gentle(scale: 0.9, face: 0.95, slim: 1.0, tufts: 0, mark: FormMark.curl),
  darter(slim: 0.86, tufts: 3),
  sage(slim: 1.0, tufts: 2, mark: FormMark.brows),
  bulwark(slim: 1.12, tufts: 1),
  lumen(slim: 1.0, tufts: 2, mark: FormMark.star),
  aurora(slim: 1.0, tufts: 3, mark: FormMark.goldenTips),
  scrapwing(slim: 0.86, tufts: 3, scruffy: true),
  muddle(slim: 1.0, tufts: 2, scruffy: true, mark: FormMark.tousled),
  brute(slim: 1.12, tufts: 1, scruffy: true),
  mope(slim: 1.0, tufts: 2, scruffy: true, mark: FormMark.droop);

  const CreatureForm({
    required this.slim,
    required this.tufts,
    this.scale = 1,
    this.face = 1,
    this.limbs = 1,
    this.scruffy = false,
    this.mark = FormMark.none,
  });

  /// Whether this is an adult form, which an Elder keeps.
  bool get isAdult => scale == 1;

  /// Its size next to an adult, standing on the same ground.
  final double scale;

  /// The size of its eyes, beak and feet next to an adult's. Larger than
  /// [scale] in the young, which gives them a baby's face.
  final double face;

  /// The length of its wings and tail for its size.
  final double limbs;

  /// Scales the body's width.
  final double slim;

  /// The number of head feathers, 0 to 3.
  final int tufts;

  /// Whether it has stray feathers.
  final bool scruffy;

  final FormMark mark;
}

/// What sets a form apart from another with the same proportions.
enum FormMark {
  none,

  /// Long pale eyebrow feathers.
  brows,

  /// A golden star on the forehead.
  star,

  /// Head feathers with golden tips.
  goldenTips,

  /// Head feathers falling every which way.
  tousled,

  /// Head feathers hanging down the sides.
  droop,

  /// One round tuft of down.
  down,

  /// Head feathers swept to one side, as if by the wind.
  swept,

  /// Pale eyebrow feathers, not as long as [brows].
  shortBrows,

  /// One feather curling over on top of the head.
  curl;

  /// Whether these are eyebrows, which show sadness by themselves.
  bool get isBrows => this == brows || this == shortBrows;
}

enum Expression { idle, happy, sad, asleep, sick, lookUp, lookLeft, lookRight }

/// How the creature and its parts are moved in a frame of its animation, in
/// whole pixels so it stays on the pixel grid.
enum Pose {
  rest,

  /// Breathed out.
  low(squash: 1),

  /// Bending down before a hop and landing after it.
  crouch(squash: 2),
  rising(lift: 3, wings: 1),
  top(lift: 6, wings: 2),

  /// A sway to each side and back. The tail and the head feathers drag behind,
  /// and catch up where it stops.
  leanLeft(lean: -1, tail: -1, crest: 1),
  leanFarLeft(lean: -2),
  backFromLeft(lean: -1, tail: 1, crest: -1),
  uprightFromLeft(tail: 1, crest: -1),
  leanRight(lean: 1, tail: 1, crest: -1),
  leanFarRight(lean: 2),
  backFromRight(lean: 1, tail: -1, crest: 1),
  uprightFromRight(tail: -1, crest: 1),

  /// One part moves, the rest stands still.
  wingsOut(wings: 1),
  tailUp(tail: 3),
  tailDown(tail: -2),
  crestLeft(crest: -1),
  crestRight(crest: 1);

  const Pose({
    this.squash = 0,
    this.lift = 0,
    this.lean = 0,
    this.wings = 0,
    this.tail = 0,
    this.crest = 0,
  });

  /// How much shorter the body is, taken from below the face.
  final int squash;

  /// How far it is off the ground.
  final int lift;

  /// How far the head is to the right. The feet stay in place.
  final int lean;

  /// How far the wings are open, from 0 to 2.
  final int wings;

  /// How far up the tip of the tail is. Its root stays in place.
  final int tail;

  /// Which way the head feathers, or the curl, lean: -1 left, 1 right.
  final int crest;
}

/// The empty pixels a [creatureFrame] has on every side of the 64×64 drawing,
/// for poses that move out of it.
const frameMargin = 8;

/// A drawing with [frameMargin] around it, whose (0, 0) is the corner of the
/// 64×64 drawing, so a part can reach into the margin.
extension type _Canvas(Grid pixels) {
  _Canvas.empty()
    : this(blank(_size + 2 * frameMargin, _size + 2 * frameMargin));

  _CanvasRow operator [](int y) => _CanvasRow(pixels[y + frameMargin]);
}

extension type _CanvasRow(List<String?> cells) {
  String? operator [](int x) => cells[x + frameMargin];
  void operator []=(int x, String? colour) => cells[x + frameMargin] = colour;
}

const _white = '#FFFFFF';
const _pupil = '#121019';
const _gold = '#F7C948';
const _paleGold = '#FFF0A0';
const _sickCheek = '#B5D68E';
const _sweat = '#8FD0F2';
const _beardShade = '#C9CCDA';

const _size = 64;

/// The creature's middle, in half-size units: two pixels each.
const _cx = 16.0;

/// The line across the eyes, in pixels.
const _eyeY = 29.0;

/// The ground the creature stands on, in pixels: what it shrinks towards.
const _groundY = 61.0;

/// Half the height of the ring around ringed eyes, in pixels.
const _ringHeight = 7.0;

/// The pixel column of [x] in the adult's drawing, for [form].
double _placeX(CreatureForm form, double x) =>
    2 * _cx + (x - 2 * _cx) * form.scale;

/// The pixel row of [y] in the adult's drawing, for [form].
double _placeY(CreatureForm form, double y) =>
    _groundY + (y - _groundY) * form.scale;

/// The line across the eyes of [form], in whole pixels.
double _eyeLineY(CreatureForm form) => _placeY(form, _eyeY).roundToDouble();

/// How far the middle of each eye of [form] is from the creature's, in pixels.
double _eyeSpread(CreatureForm form) =>
    (4.5 * math.pow(form.slim, 0.5) - 0.5) * 2 * form.face;

/// Draws the creature.
///
/// [elder] draws an adult form grown old: silvered plumage and a white beard.
/// [glow] swaps the outline for a golden halo (the evolution moment).
Grid creature({
  required Genome genome,
  required CreatureForm form,
  Expression expression = Expression.idle,
  bool elder = false,
  bool glow = false,
}) => [
  for (final row in _finish(
    _figure(genome, form, expression, Pose.rest, elder),
    form,
    glow: glow,
  ).sublist(frameMargin, frameMargin + _size))
    row.sublist(frameMargin, frameMargin + _size),
];

/// Draws the creature in [pose], with [frameMargin] around it. At
/// [Pose.rest] it's the same drawing as [creature].
Grid creatureFrame({
  required Genome genome,
  required CreatureForm form,
  required Expression expression,
  required Pose pose,
  bool elder = false,
}) => _finish(
  _posed(_figure(genome, form, expression, pose, elder), form, pose),
  form,
);

/// The creature without its outline and shadow, its parts moved as in [pose].
_Canvas _figure(
  Genome genome,
  CreatureForm form,
  Expression expression,
  Pose pose,
  bool elder,
) {
  assert(!elder || form.isAdult, 'Only an adult form grows old');
  final p = _plumage(genome, elder);
  final body = _Body(genome.body, form);
  final g = _Canvas.empty();

  _drawBody(g, p, body);
  _drawTail(g, p, body, genome.tail, pose.tail);
  _drawHeadFeathers(g, p, body, pose.crest);
  _drawMarkings(g, p, body, genome.markings, beforeBelly: true);
  _drawWings(g, p, form, genome.wings, pose.wings);
  _drawBelly(g, p, form);
  _drawMarkings(g, p, body, genome.markings, beforeBelly: false);
  _drawFormMark(g, p, body, expression, pose.crest);
  _drawEyes(g, p, form, genome, expression, elder);
  if (expression == Expression.sad && !form.mark.isBrows) {
    _drawSadBrows(g, form, genome.eyes);
  }
  // Under the beak and the mouth.
  if (elder) _drawBeard(g);
  _drawBeak(g, form, expression);
  _drawCheeks(g, p, form, expression);
  _drawFeet(g, form);
  if (form.scruffy) _drawStrays(g, p);
  if (expression == Expression.sick) _drawSweat(g, form);
  return g;
}

/// The whole of [figure] moved into [pose]. Done before the outline is drawn,
/// so moving rows apart can't break it.
_Canvas _posed(_Canvas figure, CreatureForm form, Pose pose) {
  final out = _Canvas.empty();
  // Between the mouth and the feet.
  final waist = _placeY(form, 48).round();
  // The body bends below the face, one pixel at each of these rows, so the
  // head moves as one piece.
  final bends = [
    for (final y in const [50.0, 43.0].take(pose.lean.abs())) _placeY(form, y),
  ];
  int rightAt(int y) => pose.lean.sign * bends.where((bend) => y < bend).length;
  for (var y = -frameMargin; y < _size + frameMargin; y++) {
    // The rows a squash takes out.
    if (y >= waist && y < waist + pose.squash) continue;
    final down = (y < waist ? pose.squash : 0) - pose.lift;
    final right = rightAt(y);
    for (var x = -frameMargin; x < _size + frameMargin; x++) {
      final colour = figure[y][x];
      if (colour != null) out[y + down][x + right] = colour;
    }
  }
  // At a bend, two pixels one above the other would only touch at a corner,
  // which would cut a thin part of the tail in two.
  for (final bend in bends) {
    final below = bend.ceil(), above = below - 1;
    for (var x = 0; x < _size; x++) {
      if (figure[below][x] == null) continue;
      out[above][x + rightAt(below)] ??= figure[above][x];
    }
  }
  return out;
}

/// Adds the outline, or the halo if [glow], and the ground shadow to [figure].
Grid _finish(_Canvas figure, CreatureForm form, {bool glow = false}) {
  var out = outline(figure.pixels);
  if (glow) {
    out = outline([
      for (final row in out) [for (final c in row) c == ink ? _gold : c],
    ], _paleGold);
  }
  _drawShadow(_Canvas(out), form);
  return out;
}

/// The body's outline: the gene's shape at the form's width.
class _Body {
  const _Body(this.gene, this.form);

  final BodyGene gene;
  final CreatureForm form;

  double get slim => form.slim;

  static const _middle = 18.5;
  static const _bottom = 30.5;

  /// The top of the head, which the head feathers follow.
  double get top => switch (gene) {
    BodyGene.tall => 5.5,
    BodyGene.plump => 8.5,
    _ => 6.5,
  };

  /// How far down the body [v] is, from -1 at the top to 1 at the bottom.
  double depth(double v) =>
      (v - _middle) / (v < _middle ? _middle - top : _bottom - _middle);

  /// Half the body's width at [depth] before it rounds off at the ends.
  double _reach(double depth) {
    final up = math.max(0.0, -depth), down = math.max(0.0, depth);
    return slim *
        switch (gene) {
          BodyGene.round => 12.6 - 2.2 * up + 0.4 * down,
          BodyGene.pear => 11.6 - 2.8 * up + 2.6 * down,
          BodyGene.barrel => 11.9 - 1.0 * up,
          BodyGene.tall => 11.2 - 1.2 * up + 0.6 * down,
          BodyGene.plump => 13.2 - 1.6 * up + 0.2 * down,
          BodyGene.heart => 12.9 - 0.4 * up - 3.4 * down,
        };
  }

  /// The higher, the squarer.
  double get _squareness => gene == BodyGene.barrel ? 3.0 : 2.0;

  /// Half the body's width at height [v].
  double halfWidth(double v) {
    final t = depth(v);
    if (t.abs() >= 1) return 0;
    final round = 1 - math.pow(t.abs(), _squareness);
    return _reach(t) * math.pow(round, 1 / _squareness);
  }

  /// Where [u] is across the body at [v], from -1 to 1, ignoring how the ends
  /// round off.
  double across(double u, double v) => (u - _cx) / _reach(depth(v));

  bool contains(double u, double v) {
    final t = depth(v);
    if (t.abs() > 1) return false;
    return math.pow(across(u, v).abs(), _squareness) +
            math.pow(t.abs(), _squareness) <=
        1;
  }
}

/// Calls [paint] with every pixel and where its middle falls in the adult's
/// drawing, in half-size units, so a shape drawn with them comes out at the
/// size of [form]. Covers [margin] pixels around the 64×64 drawing too.
void _eachPixel(
  CreatureForm form,
  void Function(int x, int y, double u, double v) paint, {
  int margin = 0,
}) {
  const ground = _groundY / 2;
  for (var y = -margin; y < _size + margin; y++) {
    for (var x = -margin; x < _size + margin; x++) {
      paint(
        x,
        y,
        _cx + ((x + 0.5) / 2 - _cx) / form.scale,
        ground + ((y + 0.5) / 2 - ground) / form.scale,
      );
    }
  }
}

/// The colours of [genome], silvered with age for an [elder].
Palette _plumage(Genome genome, bool elder) {
  final palette = palettes[genome.palette]!;
  return elder ? palette.silvered : palette;
}

/// The shade between dark and mid plumage.
String _shade(Palette p) => mix(p.dark, p.mid, 0.5);

/// The plumage, lit from the top left and dithered between shades.
void _drawBody(_Canvas g, Palette p, _Body body) {
  final shade = _shade(p);
  _eachPixel(body.form, (x, y, u, v) {
    if (!body.contains(u, v)) return;
    final s = -0.55 * body.across(u, v) - 0.75 * body.depth(v) + 0.15;
    final dither = (x + y) % 2 == 0;
    g[y][x] = s > 0.62 || (s > 0.55 && dither)
        ? p.light
        : s > -0.05 || (s > -0.12 && dither)
        ? p.mid
        : s > -0.5 || (s > -0.58 && dither)
        ? shade
        : p.dark;
  });
}

/// Tail shapes, the left column where they meet the body: `m` plumage, `d`
/// feather lines, `l` light, `a` accent.
const _tails = <TailGene, (int, List<String>)>{
  TailGene.short: (
    49,
    [
      'mmm...', //
      'mmmmm.',
      'mddmmm',
      'mmmmm.',
      'mmm...',
    ],
  ),
  TailGene.fan: (
    44,
    [
      '......ma..', //
      '....mmmaa.',
      '..mmmmdmaa',
      'mmmmmdmmma',
      'mmmddmmmma',
      'mddmmmmmma',
      'mmmddddddd',
      'mddmmmmmma',
      'mmmddmmmma',
      '..mmmdmmaa',
      '....mmmaa.',
    ],
  ),
  TailGene.forked: (
    43,
    [
      '........aa', //
      '......mma.',
      '....mmmm..',
      '..mmmmd...',
      'mmmmmd....',
      'mmmmd.....',
      'mmmmmd....',
      'mmmmmmd...',
      '...mmmmm..',
      '.....mmma.',
      '.......maa',
    ],
  ),
  TailGene.long: (
    48,
    [
      'mm........', //
      'mmmm......',
      'mddmm.....',
      'mmmddmm...',
      'mmmmmddmm.',
      '..mmmmmdma',
      '....mmmmaa',
      '......mmaa',
      '........aa',
    ],
  ),
  TailGene.curled: (
    43,
    [
      '....mmmm..', //
      '..mmmmmmm.',
      '..mmd..dmm',
      '.......dmm',
      '...aa..dmm',
      '...am..dmm',
      '...mmmmmm.',
      'm..dmmmm..',
      'mm..mmd...',
      'mmmmmm....',
      'mmmm......',
    ],
  ),
  TailGene.puff: (
    45,
    [
      '...llll...', //
      '..laaaal..',
      '.laaaaaal.',
      'mlaaaaaaam',
      'mmaaaaaaam',
      'mmaaaaaaam',
      'mmmaaaaam.',
      '.mmmaaam..',
      '...mmmm...',
    ],
  ),
};

/// The tail, low on the right and behind the body, with its tip [up] by some
/// pixels. The further from the body, the more it moves.
void _drawTail(_Canvas g, Palette p, _Body body, TailGene tail, int up) {
  final (top, rows) = _tails[tail]!;
  final form = body.form;
  final size = form.scale * form.limbs;
  // Hidden behind the body where it's wider, and always inside the sprite.
  final side = _placeX(form, 2 * (_cx + body.halfWidth(26)));
  final left = math.min(side.floor() - 1, 52);
  final first = _placeY(form, top.toDouble()).round();
  final colours = {'m': _shade(p), 'd': p.dark, 'l': p.light, 'a': p.accent};
  final bridges = <(int x, int y, String colour)>[];
  for (var dy = 0; dy < (rows.length * size).round(); dy++) {
    final row = rows[math.min(dy ~/ size, rows.length - 1)];
    final y = first + dy;
    // Fills the gap to the body where it curves away.
    if (colours[row[0]] case final joint?) {
      for (var x = left - 1; x > _size / 2 && g[y][x] == null; x--) {
        g[y][x] = joint;
      }
    }
    final width = (row.length * size).round();
    // Where the pixel to the left went: the tail's own, or the body's, which
    // stays in place.
    int? lastY;
    for (var dx = 0; dx < width; dx++) {
      final colour = colours[row[math.min(dx ~/ size, row.length - 1)]];
      final bentY = y - (up * dx / (width - 1)).round();
      final onBody = g[y][left + dx] != null;
      g[bentY][left + dx] ??= colour;
      if (lastY != null && colour != null) {
        for (var at = lastY; at != bentY; at += (bentY - at).sign) {
          bridges.add((left + dx, at, colour));
        }
      }
      lastY = colour != null
          ? bentY
          : onBody
          ? y
          : null;
    }
  }
  // Where it bends, two pixels side by side would only touch at a corner. Last,
  // so these don't cover the tail itself.
  for (final (x, y, colour) in bridges) {
    g[y][x] ??= colour;
  }
}

/// Head feathers as (x, y, half width, half length, turn in degrees).
typedef _Feather = (double, double, double, double, double);

const _upright = <_Feather>[
  (17.2, 4.6, 1.5, 3.3, 28.0),
  (12.6, 5.8, 1.2, 2.6, -38.0),
  (20.8, 5.0, 1.2, 2.8, 48.0),
];

const _tousled = <_Feather>[
  (18.6, 5.6, 1.5, 3.4, 78.0),
  (12.2, 5.4, 1.4, 2.9, 32.0),
];

const _drooping = <_Feather>[
  (22.4, 7.6, 1.5, 3.8, 118.0),
  (9.6, 7.6, 1.5, 3.8, -118.0),
];

const _down = <_Feather>[(16.4, 5.4, 2.4, 3.0, 12.0)];

const _swept = <_Feather>[
  (17.6, 5.2, 1.4, 3.6, 62.0),
  (14.0, 5.6, 1.2, 3.2, 54.0),
  (21.6, 7.2, 1.2, 3.2, 72.0),
];

/// How far the head feathers turn to each side, in degrees.
const _crestTurn = 12.0;

/// The head feathers, turned around their roots by [crest], from -1 to 1.
void _drawHeadFeathers(_Canvas g, Palette p, _Body body, int crest) {
  final form = body.form;
  final feathers = switch (form.mark) {
    FormMark.tousled => _tousled,
    FormMark.droop => _drooping,
    FormMark.down => _down,
    FormMark.swept => _swept,
    _ => _upright,
  };
  final golden = form.mark == FormMark.goldenTips;
  final lift = body.top - 6.5;
  for (final (restX, restY, rx, ry, restDeg) in feathers.take(form.tufts)) {
    final deg = restDeg + crest * _crestTurn;
    final (from, to) = (restDeg * math.pi / 180, deg * math.pi / 180);
    final fx = restX + (math.sin(to) - math.sin(from)) * ry;
    final fy = restY + lift + (math.cos(from) - math.cos(to)) * ry;
    _eachPixel(form, (x, y, u, v) {
      if (!_rotEllipse(u, v, fx, fy, rx, ry, deg)) return;
      g[y][x] = golden && v < fy + 0.5
          // The dark edge keeps the gold apart from yellow plumage.
          ? (v >= fy
                ? ink
                : u < fx
                ? _paleGold
                : _gold)
          : u < fx - 0.3
          ? p.light
          : p.mid;
    }, margin: frameMargin);
  }
}

/// How far each wing turns outwards when it's fully open, in degrees. The
/// longer, the less, so it stays inside the frame.
double _wingTurn(WingsGene wings) => switch (wings) {
  WingsGene.raised => 24,
  WingsGene.long => 20,
  WingsGene.pointed => 32,
  _ => 34,
};

/// The wings, [open] from 0 to 2. At 0 they lie on the body; open, they turn
/// around the shoulder and reach out of it.
void _drawWings(
  _Canvas g,
  Palette p,
  CreatureForm form,
  WingsGene wings,
  int open,
) {
  final slim = form.slim;
  final shade = _shade(p);
  final raised = wings == WingsGene.raised;
  final turn = _wingTurn(wings) * open / 2 * (math.pi / 180);
  for (final side in const [-1, 1]) {
    final wx = _cx + side * 10.5 * slim;
    final tx = _cx + side * (6.2 + 5.2 * slim);
    // Raised wings grow up from their joint, the others hang down from it.
    final jointU = raised ? tx - side * 2.5 : wx - side * 1.5;
    final jointV = raised ? 14 + 6.4 * form.limbs : 14.0;
    final angle = raised ? -side * turn : side * turn;
    final (sin, cos) = (math.sin(angle), math.cos(angle));
    _eachPixel(form, (px, py, pu, pv) {
      // Where this pixel is on the wing at rest, so its pattern turns too.
      var (x, y, u, bodyV) = (px, py, pu, pv);
      if (open > 0) {
        final (du, dv) = (pu - jointU, pv - jointV);
        u = jointU + du * cos - dv * sin;
        bodyV = jointV + du * sin + dv * cos;
        x = (px + (u - pu) * 2 * form.scale).round();
        y = (py + (bodyV - pv) * 2 * form.scale).round();
      }
      // Shorter wings start at the same shoulder.
      final v = 14 + (bodyV - 14) / form.limbs;
      if (raised) {
        if (_rotEllipse(u, v, tx, 14.6, 2.5, 6.2, side * 24)) {
          g[py][px] = v < 10.6
              ? p.accent
              : y % 4 == 0
              ? p.dark
              : shade;
        }
        return;
      }
      if (open == 0 && g[py][px] == null) return;
      final inside = switch (wings) {
        WingsGene.long => _rotEllipse(u, v, wx, 21.2, 2.9, 8.0, side * -12),
        WingsGene.pointed =>
          v >= 14 && v <= 28 && (u - wx).abs() <= 4.4 * (1 - (v - 14) / 14),
        _ => _rotEllipse(u, v, wx, 19.5, 2.8, 5.8, side * -14),
      };
      if (!inside) return;
      final line = y % 5 == 0;
      g[py][px] = switch (wings) {
        WingsGene.barred when y % 6 < 2 => p.speck,
        WingsGene.tipped when v > 21 => p.accent,
        WingsGene.long when v > 25 => p.speck,
        WingsGene.pointed when (y + (x - 32).abs()) % 6 < 2 => p.light,
        WingsGene.pointed => p.dark,
        _ => line ? p.dark : shade,
      };
    }, margin: frameMargin);
  }
}

/// The belly, with soft feather marks.
void _drawBelly(_Canvas g, Palette p, CreatureForm form) {
  _eachPixel(form, (x, y, u, v) {
    if (g[y][x] == null || !_onBelly(u, v, form.slim)) return;
    final lower = v > 26.2;
    g[y][x] = lower || (v > 25.6 && (x + y) % 2 == 1)
        ? p.bellyShade
        : y % 6 == 3 && const {2, 3}.contains((x + y ~/ 6 * 3) % 6)
        ? mix(p.belly, p.bellyShade, 0.55)
        : p.belly;
  });
}

bool _onBelly(double u, double v, double slim) =>
    sq((u - _cx) / (7.6 * slim)) + sq((v - 23.5) / 6.3) <= 1;

const _specks = [
  (9.0, 10.0), (21.0, 9.0), (12.5, 7.5), (24.0, 13.0), (7.0, 15.0), //
  (25.0, 22.0), (6.5, 22.5), (19.0, 6.8), (13.0, 27.5), (19.5, 28.0),
  (26.0, 17.0), (5.5, 18.0),
];

/// Dapples as (x, y, radius) in half-size units.
const _dapples = [
  (9.4, 10.6, 1.7), (21.8, 9.8, 1.9), (15.2, 8.8, 1.3), (25.0, 14.6, 1.4), //
  (6.6, 16.2, 1.3), (11.0, 28.0, 1.2), (21.4, 28.2, 1.2),
];

/// The markings gene. Head and back markings go under the wings and belly,
/// [beforeBelly]; the rest go over them.
void _drawMarkings(
  _Canvas g,
  Palette p,
  _Body body,
  MarkingsGene markings, {
  required bool beforeBelly,
}) {
  final slim = body.slim;
  void where(bool Function(double u, double v) inside, String colour) {
    _eachPixel(body.form, (x, y, u, v) {
      if (body.contains(u, v) && inside(u, v)) g[y][x] = colour;
    });
  }

  if (beforeBelly) {
    switch (markings) {
      case MarkingsGene.dapples:
        for (final (sx, sy, r) in _dapples) {
          where((u, v) => sq(u - sx) + sq(v - sy) <= r * r, p.speck);
        }
      case MarkingsGene.stripes:
        // Curved bands over the head and flanks.
        where((u, v) {
          final band = v + sq((u - _cx) / 9) * 2;
          return (band - 7.4) % 3.6 < 1.3 && (v < 11.5 || (u - _cx).abs() > 6);
        }, p.accent);
      case MarkingsGene.mask:
        for (final side in const [-1, 1]) {
          where(
            (u, v) => _rotEllipse(
              u,
              v,
              _cx + side * 4.9,
              14.4,
              4.8,
              4.1,
              side * -12,
            ),
            p.accent,
          );
        }
      case MarkingsGene.cap:
        where((u, v) => v < 11.2 - sq((u - _cx) / 8) * 1.2, p.accent);
      default:
    }
    return;
  }
  switch (markings) {
    case MarkingsGene.speckles:
      final plumage = {p.dark, _shade(p), p.mid, p.light};
      for (final (u, v) in _specks) {
        final x = _placeX(body.form, u * 2).toInt();
        final y = _placeY(body.form, v * 2).toInt();
        if (plumage.contains(g[y][x]) && plumage.contains(g[y + 1][x + 1])) {
          g[y][x] = g[y][x + 1] = g[y + 1][x] = p.speck;
          g[y + 1][x + 1] = mix(p.speck, p.mid, 0.4);
        }
      }
    case MarkingsGene.bib:
      where(
        (u, v) =>
            v > 16 && sq((u - _cx) / (5.2 * slim)) + sq((v - 18.6) / 4.6) <= 1,
        p.accent,
      );
    case MarkingsGene.collar:
      where((u, v) {
        final sag = v + sq((u - _cx) / (9 * slim)) * 2.2;
        return sag > 21.2 && sag < 23.4;
      }, p.accent);
    case MarkingsGene.diamond:
      where(
        (u, v) => (u - _cx).abs() / 2.9 + (v - 24.6).abs() / 3.4 <= 1,
        p.accent,
      );
    default:
  }
}

void _drawFormMark(
  _Canvas g,
  Palette p,
  _Body body,
  Expression expression,
  int crest,
) {
  final form = body.form;
  switch (form.mark) {
    case FormMark.brows || FormMark.shortBrows:
      for (final side in const [-1, 1]) {
        // From above the inner eye, falling softly past the outer one. The
        // short ones are arched. A sad creature raises the inner ends.
        final falls = switch ((form.mark, expression)) {
          (FormMark.shortBrows, Expression.sad) => const [
            ...[-2, -2, -1, -1, 0, 1, 2, 3],
          ],
          (FormMark.shortBrows, _) => const [1, 0, -1, -1, -1, 0, 1, 2],
          (_, Expression.sad) => const [
            ...[-2, -2, -1, -1, 0, 0, 1, 1, 2, 3, 4, 5, 6],
          ],
          _ => const [0, 0, 0, 0, 0, 0, 0, 1, 1, 2, 3, 4, 5],
        };
        final inner = _placeX(form, 28).round();
        final top = _placeY(form, 19).round();
        for (final (i, fall) in falls.indexed) {
          final x = side < 0 ? inner - i : _size - 1 - inner + i;
          final y = top + fall;
          g[y][x] = g[y + 1][x] = p.speck;
          g[y - 1][x] = g[y + 2][x] = ink;
        }
      }
    case FormMark.star:
      const star = [
        '...iii...', //
        '..iigii..',
        'iiigggiii',
        'igggwgggi',
        'iiggwggii',
        '.iigggii.',
        '.iggiggi.',
        '.iiiiiii.',
      ];
      for (final (dy, row) in star.indexed) {
        for (var dx = 0; dx < row.length; dx++) {
          if (row[dx] == '.') continue;
          g[15 + dy][28 + dx] = switch (row[dx]) {
            'i' => ink,
            'g' => _gold,
            _ => _paleGold,
          };
        }
      }
    case FormMark.curl:
      const curl = [
        '...lmmm...', //
        '..lmmmmm..',
        '.lmm..mmm.',
        '.lm....mm.',
        '.lmm...mm.',
        '..mmm.mm..',
        '......mm..',
        '.....mmm..',
        '....mmm...',
      ];
      final top = _placeY(form, body.top * 2).round() - 7;
      for (final (dy, row) in curl.indexed) {
        for (var dx = 0; dx < row.length; dx++) {
          if (row[dx] == '.') continue;
          // Its root, the last rows, stays on the head.
          final x = 26 + dx + (dy < 6 ? crest : 0);
          g[top + dy][x] = row[dx] == 'l' ? p.light : p.mid;
        }
      }
    default:
  }
}

/// The shape and colour of each eyes gene.
typedef _Eyes = ({double rx, double ry, String iris, double pupil});

_Eyes _eyes(EyesGene gene) => switch (gene) {
  EyesGene.round ||
  EyesGene.ringed => (rx: 4.3, ry: 5.3, iris: '#3A2D5C', pupil: 0.55),
  EyesGene.large => (rx: 5.3, ry: 6.3, iris: '#3A2D5C', pupil: 0.55),
  EyesGene.beady => (rx: 3.2, ry: 3.8, iris: '#3A2D5C', pupil: 0.8),
  EyesGene.tall => (rx: 3.5, ry: 6.3, iris: '#3A2D5C', pupil: 0.55),
  EyesGene.wide => (rx: 5.4, ry: 4.2, iris: '#3A2D5C', pupil: 0.55),
  EyesGene.amber => (rx: 4.5, ry: 5.3, iris: '#E08A1E', pupil: 0.3),
  EyesGene.sea => (rx: 4.5, ry: 5.3, iris: '#1FA39A', pupil: 0.3),
};

/// The colours around the eyes, which closed eyes are drawn on.
List<String> eyeSurface(Genome genome, {bool elder = false}) {
  final p = _plumage(genome, elder);
  // The ring is drawn over the mask.
  if (genome.eyes == EyesGene.ringed) return [p.speck];
  if (genome.markings == MarkingsGene.mask) return [p.accent];
  return [p.mid, p.light];
}

/// The colour closed eyes are drawn with.
String eyeLine(Genome genome, {bool elder = false}) =>
    Palette.eyeLine(eyeSurface(genome, elder: elder));

void _drawEyes(
  _Canvas g,
  Palette p,
  CreatureForm form,
  Genome genome,
  Expression expression,
  bool elder,
) {
  final face = form.face;
  final gene = _eyes(genome.eyes);
  final (rx, ry) = (gene.rx * face, gene.ry * face);
  final ringed = genome.eyes == EyesGene.ringed;
  final line = eyeLine(genome, elder: elder);
  final ey = _eyeLineY(form);
  final spread = _eyeSpread(form);
  for (final ex in [2 * _cx - spread, 2 * _cx + spread]) {
    final left = ex < 2 * _cx;
    void ellipse(double rx, double ry, String colour) {
      _eachPixel(form, (x, y, _, _) {
        if (g[y][x] != null && ellipseIn(x, y, ex, ey, rx, ry)) {
          g[y][x] = colour;
        }
      });
    }

    if (ringed) ellipse(6.2 * face, _ringHeight * face, p.speck);

    if (expression == Expression.happy || expression == Expression.asleep) {
      final reach = rx.floor();
      for (var dx = -reach; dx <= reach; dx++) {
        final x = (ex + dx).toInt();
        final y = expression == Expression.happy
            ? ey - 1 + dx.abs() * 0.6
            : ey + 1.5 - dx.abs() * 0.45;
        g[y.toInt()][x] = line;
        g[y.toInt() + 1][x] = line;
      }
      continue;
    }

    // A thin rim keeps the white of the eye apart from pale plumage, and from
    // stripes running into it.
    if (line == ink || genome.markings == MarkingsGene.stripes) {
      ellipse(rx + 1, ry + 1, ink);
    }
    ellipse(rx, ry, _white);

    final (pcx, pcy) = switch (expression) {
      Expression.lookUp => (ex + (left ? 1 : -1), ey - 1.8),
      Expression.lookLeft => (ex - rx * 0.35, ey + 0.8),
      Expression.lookRight => (ex + rx * 0.35, ey + 0.8),
      Expression.sad || Expression.sick => (ex, ey + 1.6),
      _ => (ex + (left ? 1.2 : -1.2), ey + 0.8),
    };
    final prx = rx * 0.65, pry = ry * 0.64;
    _eachPixel(form, (x, y, _, _) {
      final d = sq((x + 0.5 - pcx) / prx) + sq((y + 0.5 - pcy) / pry);
      if (d <= 1 && ellipseIn(x, y, ex, ey, rx, ry)) {
        g[y][x] = d < gene.pupil ? _pupil : gene.iris;
      }
    });
    final sx = (pcx - 1.5).toInt(), sy = (pcy - 2).toInt();
    for (final (x, y) in [(sx, sy), (sx + 1, sy), (sx, sy + 1)]) {
      g[y][x] = _white;
    }
    g[(pcy + 1.5).toInt()][(pcx + 1.2).toInt()] = _white;

    if (expression == Expression.sick) {
      // Heavy lids: the top of each eye is covered, with an outline at the
      // lid's edge.
      final lid = eyeSurface(genome, elder: elder).first;
      _eachPixel(form, (x, y, _, _) {
        if (!ellipseIn(x, y, ex, ey, rx, ry)) return;
        if (y < ey - 1) g[y][x] = lid;
        if (y == ey - 1) g[y][x] = ink;
      });
    }
  }
}

/// The brows of a sad creature without brows of its own, raised in the
/// middle: dark or pale, whichever stands out from more
/// of what it covers. A pale brow sits a pixel higher where it can, clear of
/// the white of the eye.
void _drawSadBrows(_Canvas g, CreatureForm form, EyesGene gene) {
  final spread = _eyeSpread(form);
  final eyeY = _eyeLineY(form);
  final length = (7 * form.face).round();
  // Above the eye, or above its ring.
  final top =
      (gene == EyesGene.ringed ? _ringHeight : _eyes(gene).ry) * form.face;
  var brows = [
    for (final side in const [-1, 1])
      for (var i = 0; i < length; i++)
        for (final up in const [0, 1])
          (
            (2 * _cx + side * spread - length / 2 + i).toInt(),
            (eyeY - top - 2.5 + (side < 0 ? length - 1 - i : i) * 0.4).toInt() -
                up,
          ),
  ];
  // A small head can end below them: they come down onto it.
  bool offHead(int lift) =>
      brows.any((pixel) => g[pixel.$2 - lift][pixel.$1] == null);
  while (offHead(0)) {
    brows = [for (final (x, y) in brows) (x, y + 1)];
  }
  int clear(String line, int lift) => brows.where((pixel) {
    final covered = g[pixel.$2 - lift][pixel.$1];
    return covered != null && contrast(line, covered) >= 3;
  }).length;

  var (line, lift) = (Palette.darkLine, 0);
  for (final other in const [(Palette.paleLine, 1), (Palette.paleLine, 0)]) {
    if (offHead(other.$2)) continue;
    if (clear(other.$1, other.$2) > clear(line, lift)) (line, lift) = other;
  }
  for (final (x, y) in brows) {
    g[y - lift][x] = line;
  }
}

/// An elder's beard, with a dark edge that keeps it apart from a pale belly.
void _drawBeard(_Canvas g) {
  const beard = [
    'iiwwwwwwwwwwii', //
    'iwwwwwwwwwwwwi',
    'iwwwwwwwwwwwwi',
    'iwwwswwwwswwwi',
    'iwwwswwwwswwwi',
    '.iwwwswwswwwi.',
    '.iwwwswwswwwi.',
    '..iwwwsswwwi..',
    '...iwwsswwi...',
    '....iwwwwi....',
    '.....iwwi.....',
    '......ii......',
  ];
  for (final (dy, row) in beard.indexed) {
    for (var dx = 0; dx < row.length; dx++) {
      if (row[dx] == '.') continue;
      g[37 + dy][25 + dx] = switch (row[dx]) {
        'i' => ink,
        'w' => _white,
        _ => _beardShade,
      };
    }
  }
}

void _drawBeak(_Canvas g, CreatureForm form, Expression expression) {
  final widths = form.face < 0.8 ? const [6, 5, 3, 1] : const [8, 7, 5, 3, 1];
  final top = _placeY(form, 34).round();
  for (final (i, width) in widths.indexed) {
    final y = top + i;
    for (
      var x = (_cx * 2 - width / 2).toInt();
      x < (_cx * 2 + width / 2 + 0.5).toInt();
      x++
    ) {
      g[y][x] = i == 0
          ? '#F7C36A'
          : (i >= 3 || x >= 32 ? '#D98530' : '#F2A33A');
    }
  }
  g[top][33 - widths.first ~/ 2] = '#FFE3A8';
  final under = top + widths.length + 1;
  final mouth = switch (expression) {
    Expression.sad => [
      (31, under),
      (32, under),
      (31, under + 1),
      (32, under + 1),
    ],
    // A wobbly mouth.
    Expression.sick => [
      (30, under + 1),
      (31, under),
      (32, under),
      (33, under + 1),
    ],
    _ => const <(int, int)>[],
  };
  for (final (x, y) in mouth) {
    g[y][x] = ink;
  }
}

/// Cheeks, pale green when sick.
void _drawCheeks(
  _Canvas g,
  Palette p,
  CreatureForm form,
  Expression expression,
) {
  final cheek = expression == Expression.sick ? _sickCheek : p.cheek;
  final (rx, ry) = (3.3 * form.face, 1.7 * form.face);
  final cy = _placeY(form, 37).roundToDouble();
  for (final side in const [-1, 1]) {
    final ccx = _placeX(form, _cx * 2 + side * 15 * form.slim);
    _eachPixel(form, (x, y, _, _) {
      if (g[y][x] != null && ellipseIn(x, y, ccx, cy, rx, ry)) {
        g[y][x] = cheek;
      }
    });
    g[cy.toInt() - 1][(ccx - 1).toInt()] = mix(cheek, _white, 0.6);
  }
}

void _drawFeet(_Canvas g, CreatureForm form) {
  final reach = form.face < 0.8 ? 2 : 3;
  for (final adultX in const [24.0, 40.0]) {
    final fx = _placeX(form, adultX).round();
    for (var x = fx - reach; x <= fx + reach; x++) {
      g[58][x] = '#F2A33A';
    }
    for (final x in [fx - reach, fx, fx + reach]) {
      g[59][x] = '#D98530';
    }
    g[58][fx - 1] = '#F7C36A';
  }
}

/// Stray feathers of a scruffy form.
void _drawStrays(_Canvas g, Palette p) {
  const strays = [
    (14, 12), (15, 11), (49, 13), (50, 12), (8, 30), (7, 31), //
    (56, 34), (57, 33), (30, 7), (36, 8), (37, 7),
  ];
  for (final (x, y) in strays) {
    g[y][x] ??= p.mid;
  }
}

/// A sweat drop beside the head.
void _drawSweat(_Canvas g, CreatureForm form) {
  const drop = [(1, 0), (0, 1), (1, 1), (0, 2), (1, 2), (2, 2)];
  final left = _placeX(form, 52).round(), top = _placeY(form, 15).round();
  for (final (x, y) in drop) {
    g[top + y][left + x] = _sweat;
  }
  g[top + 1][left] = _white;
}

void _drawShadow(_Canvas g, CreatureForm form) {
  _eachPixel(form, (x, y, _, _) {
    if (y >= 60 &&
        g[y][x] == null &&
        sq((x + 0.5 - 32) / (17 * form.scale)) + sq((y + 0.5 - 61) / 1.8) <=
            1) {
      g[y][x] = '#2B214026';
    }
  });
}

bool _rotEllipse(
  double u,
  double v,
  double cx,
  double cy,
  double rx,
  double ry,
  double deg,
) {
  final a = deg * (math.pi / 180);
  final du = u - cx, dv = v - cy;
  final x = du * math.cos(a) + dv * math.sin(a);
  final y = -du * math.sin(a) + dv * math.cos(a);
  return sq(x / rx) + sq(y / ry) <= 1;
}
