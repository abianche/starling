/// Every sprite, room, app icon and store picture exported as a PNG, and the
/// file it goes to.
library;

import 'package:starling/art/pixels.dart';

import 'app_icon.dart';
import 'items.dart';
import 'room.dart';
import 'store_art.dart';

const itemsDir = 'assets/images/items', roomDir = 'assets/images/room';

/// Every exported PNG, keyed by its path.
Map<String, Grid Function()> catalog() => {
  for (final MapEntry(:key, :value) in items.entries)
    '$itemsDir/$key.png': value,
  for (final MapEntry(:key, :value) in rooms.entries)
    '$roomDir/$key.png': value,
  ...appIcons(),
  ...storeArt(),
};
