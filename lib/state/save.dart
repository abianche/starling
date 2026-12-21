import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/save.dart';
import '../data/save_repository.dart';

/// Where the pet is saved. `main` overrides it with the opened repository;
/// tests with a fake.
final saveRepositoryProvider = Provider<SaveRepository>(
  (ref) => throw UnimplementedError('Override with the opened repository'),
);

/// What loading the save found at start. `main` loads it before the app
/// runs and overrides this with the result.
final loadedSaveProvider = Provider<LoadResult>(
  (ref) => throw UnimplementedError('Override with the loaded save'),
);
