/// Every sprite and app icon exported as a PNG, and the file it goes to.
library;

import 'package:starling/art/pixels.dart';

import 'app_icon.dart';
import 'items.dart';

const itemsDir = 'assets/images/items';

/// Every exported PNG, keyed by its path.
Map<String, Grid Function()> catalog() => {
  for (final MapEntry(:key, :value) in items.entries)
    '$itemsDir/$key.png': value,
  ...appIcons(),
};
