/// Every sprite exported as a PNG, and the asset it goes to.
library;

import 'package:starling/art/pixels.dart';

import 'items.dart';

const itemsDir = 'assets/images/items';

/// Every exported sprite, keyed by its asset path.
Map<String, Grid Function()> catalog() => {
  for (final MapEntry(:key, :value) in items.entries)
    '$itemsDir/$key.png': value,
};
