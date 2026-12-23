/// Every sprite the game ships: the parameters of each one and the asset it
/// is exported to.
library;

import 'creature.dart';
import 'egg.dart';
import 'items.dart';
import 'pixels.dart';

const creaturesDir = 'assets/images/creatures';
const itemsDir = 'assets/images/items';

/// Life stages with their own look. Only adults are drawn so far.
enum Stage { adult }

/// The body shape of an adult form.
typedef Shape = ({double slim, int tufts, bool scruffy});

/// The adult forms drawn so far, each with its own palette of the same name.
const forms = <String, Shape>{
  'darter': (slim: 0.86, tufts: 3, scruffy: false),
  'sage': (slim: 1.0, tufts: 2, scruffy: false),
  'bulwark': (slim: 1.12, tufts: 1, scruffy: false),
  'lumen': (slim: 1.0, tufts: 2, scruffy: false),
  'aurora': (slim: 1.0, tufts: 3, scruffy: false),
  'scrapwing': (slim: 0.86, tufts: 3, scruffy: true),
};

/// The expressions the game shows.
const shownExpressions = [
  Expression.idle,
  Expression.happy,
  Expression.sad,
  Expression.asleep,
  Expression.sick,
];

/// One creature sprite. [tint] names the palette; an inherited colour is a
/// tint other than the form's own.
class CreatureSprite {
  const CreatureSprite(this.stage, this.form, this.expression, {String? tint})
    : tint = tint ?? form;

  final Stage stage;
  final String form;
  final Expression expression;
  final String tint;

  String get path {
    final tinted = tint == form ? '' : '_$tint';
    return '$creaturesDir/${stage.name}_$form${tinted}_${expression.name}.png';
  }

  Grid draw() {
    final shape = forms[form]!;
    return creature(
      expression: expression,
      palette: tint,
      slim: shape.slim,
      tufts: shape.tufts,
      scruffy: shape.scruffy,
    );
  }
}

/// Every exported sprite, keyed by its asset path.
Map<String, Grid Function()> catalog() => {
  for (final sprite in [
    for (final form in forms.keys)
      for (final expression in shownExpressions)
        CreatureSprite(Stage.adult, form, expression),
  ])
    sprite.path: sprite.draw,
  '$creaturesDir/egg.png': egg,
  for (final MapEntry(:key, :value) in items.entries)
    '$itemsDir/$key.png': value,
};
