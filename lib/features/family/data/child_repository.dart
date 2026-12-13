import 'package:sqflite/sqflite.dart';

import '../../../core/database/app_database.dart';
import 'models/child_profile.dart';

class ChildRepository {
  ChildRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Database get _db => _appDatabase.database;

  Future<List<ChildProfile>> listChildren(int guardianId) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'children',
      where: 'guardian_id = ?',
      whereArgs: <Object?>[guardianId],
      orderBy: 'last_name COLLATE NOCASE, first_name COLLATE NOCASE',
    );
    return rows.map(ChildProfile.fromMap).toList(growable: false);
  }

  Future<ChildProfile?> getChild(int id) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'children',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return ChildProfile.fromMap(rows.first);
  }

  Future<ChildProfile> createChild(ChildProfileDraft draft) async {
    final DateTime now = DateTime.now();
    final int id = await _db.insert('children', childDraftToMap(draft, now));

    return ChildProfile(
      id: id,
      guardianId: draft.guardianId,
      firstName: draft.firstName.trim(),
      lastName: draft.lastName.trim(),
      dateOfBirth: draft.dateOfBirth,
      sex: draft.sex,
      photoPath: draft.photoPath,
      birthWeight: draft.birthWeight,
      birthHeight: draft.birthHeight,
      notes: normalizeChildNotes(draft.notes),
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<ChildProfile> updateChild(ChildProfile child) async {
    final ChildProfile updated = child.copyWith(updatedAt: DateTime.now());
    final Map<String, Object?> values = updated.toMap()..remove('id');
    final int count = await _db.update(
      'children',
      values,
      where: 'id = ?',
      whereArgs: <Object?>[updated.id],
    );
    if (count == 0) {
      throw StateError('Child profile not found.');
    }
    return updated;
  }

  Future<void> deleteChild(int id) async {
    await _db.delete('children', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  /// Used before removing a photo file so an image still referenced by another
  /// profile is never deleted.
  Future<bool> isPhotoReferenced(String photoPath, {int? excludingChildId}) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'children',
      columns: <String>['id'],
      where: excludingChildId == null
          ? 'photo_path = ?'
          : 'photo_path = ? AND id != ?',
      whereArgs: excludingChildId == null
          ? <Object?>[photoPath]
          : <Object?>[photoPath, excludingChildId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }
}
