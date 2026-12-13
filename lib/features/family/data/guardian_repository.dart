import 'package:sqflite/sqflite.dart';

import '../../../core/database/app_database.dart';
import 'models/guardian.dart';

class GuardianRepository {
  GuardianRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Database get _db => _appDatabase.database;

  /// The application supports a single local guardian profile.
  Future<Guardian?> getGuardian() async {
    final List<Map<String, Object?>> rows = await _db.query(
      'guardians',
      orderBy: 'id ASC',
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return Guardian.fromMap(rows.first);
  }

  Future<Guardian> createGuardian(GuardianDraft draft) async {
    final DateTime now = DateTime.now();

    return _db.transaction<Guardian>((Transaction transaction) async {
      final int existing =
          Sqflite.firstIntValue(
            await transaction.rawQuery('SELECT COUNT(*) FROM guardians'),
          ) ??
          0;
      if (existing > 0) {
        throw StateError('A local guardian already exists.');
      }

      final int id = await transaction.insert(
        'guardians',
        guardianDraftToMap(draft, now),
      );

      return Guardian(
        id: id,
        firstName: draft.firstName.trim(),
        lastName: draft.lastName.trim(),
        createdAt: now,
        updatedAt: now,
      );
    });
  }

  Future<Guardian> updateGuardian(Guardian guardian) async {
    final Guardian updated = guardian.copyWith(updatedAt: DateTime.now());
    final Map<String, Object?> values = updated.toMap()..remove('id');
    final int count = await _db.update(
      'guardians',
      values,
      where: 'id = ?',
      whereArgs: <Object?>[updated.id],
    );
    if (count == 0) {
      throw StateError('Guardian not found.');
    }
    return updated;
  }
}
