import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// Overridden in `main.dart` with the database opened at startup.
final Provider<AppDatabase> appDatabaseProvider = Provider<AppDatabase>((ref) {
  throw StateError('AppDatabase must be overridden at startup.');
});
