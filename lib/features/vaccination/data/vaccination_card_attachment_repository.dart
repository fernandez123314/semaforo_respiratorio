import 'package:sqflite/sqflite.dart';

import '../../../core/database/app_database.dart';
import 'models/vaccination_attachment_event.dart';
import 'models/vaccination_card_attachment.dart';

/// Local persistence for child vaccination-card photo attachments and their
/// internal audit events.
///
/// Attachment mutations and their audit-event inserts share one SQLite
/// transaction so both commit together or neither does. Attachments are
/// documentary only: this repository never touches vaccination records,
/// record events, dose calculations, or verification status.
class VaccinationCardAttachmentRepository {
  VaccinationCardAttachmentRepository(this._appDatabase);

  static const int maxAttachmentsPerChild = 12;

  final AppDatabase _appDatabase;

  Database get _db => _appDatabase.database;

  /// Lists one child's attachments in deterministic display order.
  Future<List<VaccinationCardAttachment>> listAttachments(int childId) async {
    await _requireChild(_db, childId);
    final List<Map<String, Object?>> rows = await _db.query(
      'vaccination_card_attachments',
      where: 'child_id = ?',
      whereArgs: <Object?>[childId],
      orderBy: 'sort_order ASC, created_at ASC, id ASC',
    );
    return rows.map(VaccinationCardAttachment.fromMap).toList(growable: false);
  }

  /// Returns one attachment only when it belongs to [childId].
  ///
  /// Returns `null` when the attachment id does not exist. Throws
  /// [VaccinationAttachmentOwnershipException] when it belongs to another
  /// child, so cross-child reads cannot silently succeed.
  Future<VaccinationCardAttachment?> getAttachment(
    int childId,
    int attachmentId,
  ) async {
    await _requireChild(_db, childId);
    final List<Map<String, Object?>> rows = await _queryAttachment(
      _db,
      attachmentId,
    );
    if (rows.isEmpty) {
      return null;
    }
    final VaccinationCardAttachment attachment =
        VaccinationCardAttachment.fromMap(rows.first);
    if (attachment.childId != childId) {
      throw VaccinationAttachmentOwnershipException(attachmentId, childId);
    }
    return attachment;
  }

  /// Appends one attachment and writes a `created` audit event atomically.
  ///
  /// Duplicate detection is exact `child_id + file_path`, matching the
  /// database unique constraint. The per-child limit is checked inside the
  /// transaction.
  Future<VaccinationCardAttachment> addAttachment(
    VaccinationCardAttachmentDraft draft,
  ) async {
    final String filePath = draft.normalizedFilePath;
    if (filePath.isEmpty) {
      throw ArgumentError.value(
        draft.filePath,
        'filePath',
        'Attachment file path cannot be empty.',
      );
    }

    final DateTime now = DateTime.now();
    final String timestamp = now.toIso8601String();

    return _db.transaction((Transaction txn) async {
      await _requireChild(txn, draft.childId);

      final List<Map<String, Object?>> duplicates = await txn.query(
        'vaccination_card_attachments',
        where: 'child_id = ? AND file_path = ?',
        whereArgs: <Object?>[draft.childId, filePath],
        limit: 1,
      );
      if (duplicates.isNotEmpty) {
        throw DuplicateVaccinationAttachmentException(
          VaccinationCardAttachment.fromMap(duplicates.first),
        );
      }

      final List<Map<String, Object?>> countRows = await txn.rawQuery(
        'SELECT COUNT(*) AS count FROM vaccination_card_attachments '
        'WHERE child_id = ?',
        <Object?>[draft.childId],
      );
      final int count = countRows.single['count']! as int;
      if (count >= maxAttachmentsPerChild) {
        throw VaccinationAttachmentLimitException(
          draft.childId,
          maxAttachmentsPerChild,
        );
      }

      final int sortOrder =
          draft.sortOrder ?? await _nextSortOrder(txn, draft.childId);
      final int id = await txn.insert(
        'vaccination_card_attachments',
        <String, Object?>{
          'child_id': draft.childId,
          'file_path': filePath,
          'sort_order': sortOrder,
          'created_at': timestamp,
        },
      );

      final VaccinationCardAttachment created = VaccinationCardAttachment(
        id: id,
        childId: draft.childId,
        filePath: filePath,
        sortOrder: sortOrder,
        createdAt: now,
      );

      await _insertEvent(
        txn,
        childId: created.childId,
        attachmentId: created.id,
        eventType: VaccinationAttachmentEventType.created,
        snapshotJson: VaccinationAttachmentSnapshotCodec.encodeCreated(created),
        createdAt: now,
      );
      return created;
    });
  }

  /// Hard-deletes one child-scoped attachment and writes a `deleted` audit
  /// snapshot atomically.
  ///
  /// The audit row does not reference the attachment row, so the snapshot
  /// survives the deletion. A missing child, missing attachment, or cross-child
  /// id is rejected without writing an event.
  Future<void> deleteAttachment({
    required int childId,
    required int attachmentId,
  }) async {
    final DateTime now = DateTime.now();

    await _db.transaction((Transaction txn) async {
      await _requireChild(txn, childId);

      final List<Map<String, Object?>> rows = await _queryAttachment(
        txn,
        attachmentId,
      );
      if (rows.isEmpty) {
        throw VaccinationAttachmentNotFoundException(attachmentId);
      }
      final VaccinationCardAttachment before =
          VaccinationCardAttachment.fromMap(rows.first);
      if (before.childId != childId) {
        throw VaccinationAttachmentOwnershipException(attachmentId, childId);
      }

      final int count = await txn.delete(
        'vaccination_card_attachments',
        where: 'id = ? AND child_id = ?',
        whereArgs: <Object?>[attachmentId, childId],
      );
      if (count == 0) {
        throw VaccinationAttachmentNotFoundException(attachmentId);
      }

      await _insertEvent(
        txn,
        childId: before.childId,
        attachmentId: before.id,
        eventType: VaccinationAttachmentEventType.deleted,
        snapshotJson: VaccinationAttachmentSnapshotCodec.encodeDeleted(before),
        createdAt: now,
      );
    });
  }

  /// Lists internal attachment audit events for one child.
  Future<List<VaccinationAttachmentEvent>> listEventsForChild(
    int childId,
  ) async {
    await _requireChild(_db, childId);
    final List<Map<String, Object?>> rows = await _db.query(
      'vaccination_card_attachment_events',
      where: 'child_id = ?',
      whereArgs: <Object?>[childId],
      orderBy: 'created_at ASC, id ASC',
    );
    return rows.map(VaccinationAttachmentEvent.fromMap).toList(growable: false);
  }

  /// Lists every attachment across children for internal reconciliation.
  ///
  /// This intentionally does not require a child id and must not be exposed to
  /// UI code. Reconciliation only reads this metadata; it never edits records.
  Future<List<VaccinationCardAttachment>>
  listAllAttachmentsForReconciliation() async {
    final List<Map<String, Object?>> rows = await _db.query(
      'vaccination_card_attachments',
      orderBy: 'child_id ASC, sort_order ASC, created_at ASC, id ASC',
    );
    return rows.map(VaccinationCardAttachment.fromMap).toList(growable: false);
  }

  /// Reports whether a child profile still exists, without throwing.
  Future<bool> childExists(int childId) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'children',
      columns: <String>['id'],
      where: 'id = ?',
      whereArgs: <Object?>[childId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Reports whether any attachment row remains for [childId].
  ///
  /// Unlike [listAttachments], this is safe to call after the child profile
  /// has been deleted because it does not require the child row.
  Future<bool> hasAttachmentsForChild(int childId) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'vaccination_card_attachments',
      columns: <String>['id'],
      where: 'child_id = ?',
      whereArgs: <Object?>[childId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<void> _requireChild(DatabaseExecutor executor, int childId) async {
    final List<Map<String, Object?>> rows = await executor.query(
      'children',
      columns: <String>['id'],
      where: 'id = ?',
      whereArgs: <Object?>[childId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw VaccinationAttachmentChildNotFoundException(childId);
    }
  }

  Future<List<Map<String, Object?>>> _queryAttachment(
    DatabaseExecutor executor,
    int attachmentId,
  ) {
    return executor.query(
      'vaccination_card_attachments',
      where: 'id = ?',
      whereArgs: <Object?>[attachmentId],
      limit: 1,
    );
  }

  Future<int> _nextSortOrder(Transaction txn, int childId) async {
    final List<Map<String, Object?>> rows = await txn.rawQuery(
      'SELECT COALESCE(MAX(sort_order), -1) + 1 AS next '
      'FROM vaccination_card_attachments WHERE child_id = ?',
      <Object?>[childId],
    );
    return rows.single['next']! as int;
  }

  Future<void> _insertEvent(
    Transaction txn, {
    required int childId,
    required int attachmentId,
    required VaccinationAttachmentEventType eventType,
    required String snapshotJson,
    required DateTime createdAt,
  }) {
    return txn.insert('vaccination_card_attachment_events', <String, Object?>{
      'child_id': childId,
      'attachment_id': attachmentId,
      'event_type': eventType.storageValue,
      'snapshot_json': snapshotJson,
      'created_at': createdAt.toIso8601String(),
    });
  }
}
