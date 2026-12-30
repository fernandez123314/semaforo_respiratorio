import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/features/family/data/child_repository.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_attachment_event.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_card_attachment.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_attachment_repository.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_fixtures.dart';

VaccinationCardAttachmentDraft _draft({
  required int childId,
  required String filePath,
  int? sortOrder,
}) {
  return VaccinationCardAttachmentDraft(
    childId: childId,
    filePath: filePath,
    sortOrder: sortOrder,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late VaccinationCardAttachmentRepository repository;

  setUp(() async {
    database = await openTestDatabase();
    repository = VaccinationCardAttachmentRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('add persists metadata and writes a created snapshot', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
    );

    final VaccinationCardAttachment created = await repository.addAttachment(
      _draft(
        childId: fixture.child.id,
        filePath: '  /cards/ana-1.jpg  ',
        sortOrder: 3,
      ),
    );

    expect(created.id, greaterThan(0));
    expect(created.childId, fixture.child.id);
    expect(created.filePath, '/cards/ana-1.jpg');
    expect(created.sortOrder, 3);
    expect(created.createdAt, isNotNull);

    final VaccinationCardAttachment? lookedUp = await repository.getAttachment(
      fixture.child.id,
      created.id,
    );
    expect(lookedUp, isNotNull);
    expect(lookedUp!.id, created.id);
    expect(lookedUp.filePath, '/cards/ana-1.jpg');
    expect(lookedUp.sortOrder, 3);

    final List<VaccinationCardAttachment> attachments = await repository
        .listAttachments(fixture.child.id);
    expect(attachments, hasLength(1));
    expect(attachments.single.id, created.id);

    final List<VaccinationAttachmentEvent> events = await repository
        .listEventsForChild(fixture.child.id);
    expect(events, hasLength(1));
    final VaccinationAttachmentEvent event = events.single;
    expect(event.eventType, VaccinationAttachmentEventType.created);
    expect(event.attachmentId, created.id);
    expect(event.childId, fixture.child.id);
    expect(event.createdAt, created.createdAt);

    final Map<String, Object?> storedEvent = (await database.database.query(
      'vaccination_card_attachment_events',
      where: 'id = ?',
      whereArgs: <Object?>[event.id],
    )).single;
    expect(storedEvent['attachment_id'], created.id);
    final List<Map<String, Object?>> nullAttachmentIds = await database.database
        .rawQuery(
          'SELECT COUNT(*) AS count FROM vaccination_card_attachment_events '
          'WHERE attachment_id IS NULL',
        );
    expect(nullAttachmentIds.single['count'], 0);

    final Map<String, dynamic> snapshot =
        VaccinationAttachmentSnapshotCodec.decode(event.snapshotJson);
    expect(snapshot.keys.toList(), <String>['schema', 'after']);
    expect(
      snapshot['schema'],
      VaccinationAttachmentSnapshotCodec.schemaVersion,
    );
    final Map<String, dynamic> after =
        snapshot['after'] as Map<String, dynamic>;
    expect(after['id'], created.id);
    expect(after['childId'], fixture.child.id);
    expect(after['filePath'], '/cards/ana-1.jpg');
    expect(after['sortOrder'], 3);
    expect(after.containsKey('bytes'), isFalse);
    expect(after.containsKey('imageBytes'), isFalse);
    expect(after.containsKey('status'), isFalse);
    expect(after.containsKey('verificationStatus'), isFalse);
  });

  test('auto order appends and listing uses sort, time, then id', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
    );
    final int childId = fixture.child.id;

    final VaccinationCardAttachment first = await repository.addAttachment(
      _draft(childId: childId, filePath: '/cards/a.jpg'),
    );
    final VaccinationCardAttachment second = await repository.addAttachment(
      _draft(childId: childId, filePath: '/cards/b.jpg'),
    );
    final VaccinationCardAttachment fifth = await repository.addAttachment(
      _draft(childId: childId, filePath: '/cards/c.jpg', sortOrder: 5),
    );
    expect(first.sortOrder, 0);
    expect(second.sortOrder, 1);
    expect(fifth.sortOrder, 5);

    // Direct rows isolate the ordering tie-breakers: created_at ascending and
    // then id ascending for identical timestamps.
    final int later = await database.database.insert(
      'vaccination_card_attachments',
      <String, Object?>{
        'child_id': childId,
        'file_path': '/cards/tie-later.jpg',
        'sort_order': 2,
        'created_at': '2026-02-01T00:00:00.000',
      },
    );
    final int earlier = await database.database.insert(
      'vaccination_card_attachments',
      <String, Object?>{
        'child_id': childId,
        'file_path': '/cards/tie-earlier.jpg',
        'sort_order': 2,
        'created_at': '2026-01-01T00:00:00.000',
      },
    );
    final int earlierSecond = await database.database.insert(
      'vaccination_card_attachments',
      <String, Object?>{
        'child_id': childId,
        'file_path': '/cards/tie-earlier-2.jpg',
        'sort_order': 2,
        'created_at': '2026-01-01T00:00:00.000',
      },
    );
    expect(later, lessThan(earlier));
    expect(earlier, lessThan(earlierSecond));

    final List<VaccinationCardAttachment> attachments = await repository
        .listAttachments(childId);
    expect(
      attachments.map((VaccinationCardAttachment item) => item.filePath),
      <String>[
        '/cards/a.jpg',
        '/cards/b.jpg',
        '/cards/tie-earlier.jpg',
        '/cards/tie-earlier-2.jpg',
        '/cards/tie-later.jpg',
        '/cards/c.jpg',
      ],
    );
    expect(attachments.map((VaccinationCardAttachment item) => item.id), <int>[
      first.id,
      second.id,
      earlier,
      earlierSecond,
      later,
      fifth.id,
    ]);
  });

  test(
    'duplicate paths are rejected per child but allowed for another child',
    () async {
      final VaccinationFamilyFixture fixture = await createFamilyWithChild(
        database,
      );
      final ChildProfile otherChild = await createFixtureChild(
        database,
        guardian: fixture.guardian,
        firstName: 'Luis',
        dateOfBirth: DateTime(2026, 2, 1),
        sex: ChildSex.male,
      );

      final VaccinationCardAttachment first = await repository.addAttachment(
        _draft(childId: fixture.child.id, filePath: '/cards/shared.jpg'),
      );

      await expectLater(
        repository.addAttachment(
          _draft(childId: fixture.child.id, filePath: '  /cards/shared.jpg  '),
        ),
        throwsA(
          isA<DuplicateVaccinationAttachmentException>().having(
            (DuplicateVaccinationAttachmentException error) =>
                error.existing.id,
            'existing.id',
            first.id,
          ),
        ),
      );
      expect(await repository.listAttachments(fixture.child.id), hasLength(1));
      expect(
        await repository.listEventsForChild(fixture.child.id),
        hasLength(1),
        reason: 'A rejected duplicate must not write an audit event.',
      );

      final VaccinationCardAttachment other = await repository.addAttachment(
        _draft(childId: otherChild.id, filePath: '/cards/shared.jpg'),
      );
      expect(other.childId, otherChild.id);
      expect(await repository.listAttachments(otherChild.id), hasLength(1));
      expect(await repository.listEventsForChild(otherChild.id), hasLength(1));
    },
  );

  test(
    'the 12-attachment limit is enforced per child without extra events',
    () async {
      final VaccinationFamilyFixture fixture = await createFamilyWithChild(
        database,
      );
      final ChildProfile otherChild = await createFixtureChild(
        database,
        guardian: fixture.guardian,
        firstName: 'Luis',
        dateOfBirth: DateTime(2026, 2, 1),
        sex: ChildSex.male,
      );

      for (
        int index = 0;
        index < VaccinationCardAttachmentRepository.maxAttachmentsPerChild;
        index++
      ) {
        await repository.addAttachment(
          _draft(childId: fixture.child.id, filePath: '/cards/ana-$index.jpg'),
        );
      }

      await expectLater(
        repository.addAttachment(
          _draft(
            childId: fixture.child.id,
            filePath: '/cards/ana-overflow.jpg',
          ),
        ),
        throwsA(
          isA<VaccinationAttachmentLimitException>().having(
            (VaccinationAttachmentLimitException error) => error.limit,
            'limit',
            VaccinationCardAttachmentRepository.maxAttachmentsPerChild,
          ),
        ),
      );

      expect(
        await repository.listAttachments(fixture.child.id),
        hasLength(VaccinationCardAttachmentRepository.maxAttachmentsPerChild),
      );
      expect(
        await repository.listEventsForChild(fixture.child.id),
        hasLength(VaccinationCardAttachmentRepository.maxAttachmentsPerChild),
      );

      final VaccinationCardAttachment other = await repository.addAttachment(
        _draft(childId: otherChild.id, filePath: '/cards/luis-1.jpg'),
      );
      expect(other.childId, otherChild.id);
    },
  );

  test(
    'get and delete are child-scoped and reject cross-child access',
    () async {
      final VaccinationFamilyFixture fixture = await createFamilyWithChild(
        database,
      );
      final ChildProfile otherChild = await createFixtureChild(
        database,
        guardian: fixture.guardian,
        firstName: 'Luis',
        dateOfBirth: DateTime(2026, 2, 1),
        sex: ChildSex.male,
      );
      final VaccinationCardAttachment created = await repository.addAttachment(
        _draft(childId: fixture.child.id, filePath: '/cards/ana.jpg'),
      );

      expect(await repository.getAttachment(fixture.child.id, 9999), isNull);
      await expectLater(
        repository.getAttachment(otherChild.id, created.id),
        throwsA(isA<VaccinationAttachmentOwnershipException>()),
      );
      await expectLater(
        repository.deleteAttachment(
          childId: otherChild.id,
          attachmentId: created.id,
        ),
        throwsA(isA<VaccinationAttachmentOwnershipException>()),
      );
      expect(
        await repository.getAttachment(fixture.child.id, created.id),
        isNotNull,
      );
      expect(
        await repository.listEventsForChild(fixture.child.id),
        hasLength(1),
      );

      await expectLater(
        repository.deleteAttachment(
          childId: fixture.child.id,
          attachmentId: 9999,
        ),
        throwsA(isA<VaccinationAttachmentNotFoundException>()),
      );
      expect(
        await repository.listEventsForChild(fixture.child.id),
        hasLength(1),
      );

      await expectLater(
        repository.listAttachments(9999),
        throwsA(isA<VaccinationAttachmentChildNotFoundException>()),
      );
      await expectLater(
        repository.getAttachment(9999, created.id),
        throwsA(isA<VaccinationAttachmentChildNotFoundException>()),
      );
      await expectLater(
        repository.addAttachment(
          _draft(childId: 9999, filePath: '/cards/missing.jpg'),
        ),
        throwsA(isA<VaccinationAttachmentChildNotFoundException>()),
      );
      await expectLater(
        repository.deleteAttachment(childId: 9999, attachmentId: created.id),
        throwsA(isA<VaccinationAttachmentChildNotFoundException>()),
      );
      await expectLater(
        repository.listEventsForChild(9999),
        throwsA(isA<VaccinationAttachmentChildNotFoundException>()),
      );

      await repository.deleteAttachment(
        childId: fixture.child.id,
        attachmentId: created.id,
      );
      expect(
        await repository.getAttachment(fixture.child.id, created.id),
        isNull,
      );
      expect(await repository.listAttachments(fixture.child.id), isEmpty);
    },
  );

  test(
    'delete keeps a metadata-only snapshot after the attachment is gone',
    () async {
      final VaccinationFamilyFixture fixture = await createFamilyWithChild(
        database,
      );
      final VaccinationCardAttachment created = await repository.addAttachment(
        _draft(
          childId: fixture.child.id,
          filePath: '/cards/ana-delete.jpg',
          sortOrder: 4,
        ),
      );

      await repository.deleteAttachment(
        childId: fixture.child.id,
        attachmentId: created.id,
      );

      expect(await repository.listAttachments(fixture.child.id), isEmpty);
      final List<VaccinationAttachmentEvent> events = await repository
          .listEventsForChild(fixture.child.id);
      expect(events, hasLength(2));
      expect(events.first.eventType, VaccinationAttachmentEventType.created);
      final VaccinationAttachmentEvent deleted = events.last;
      expect(deleted.eventType, VaccinationAttachmentEventType.deleted);
      expect(deleted.attachmentId, created.id);
      expect(deleted.childId, fixture.child.id);

      final Map<String, Object?> storedDeletedEvent =
          (await database.database.query(
            'vaccination_card_attachment_events',
            where: 'id = ?',
            whereArgs: <Object?>[deleted.id],
          )).single;
      expect(storedDeletedEvent['attachment_id'], created.id);
      expect(storedDeletedEvent['snapshot_json'], deleted.snapshotJson);

      final Map<String, dynamic> snapshot =
          VaccinationAttachmentSnapshotCodec.decode(deleted.snapshotJson);
      expect(snapshot.keys.toList(), <String>['schema', 'before']);
      expect(snapshot.containsKey('after'), isFalse);
      final Map<String, dynamic> before =
          snapshot['before'] as Map<String, dynamic>;
      expect(before['id'], created.id);
      expect(before['childId'], fixture.child.id);
      expect(before['filePath'], '/cards/ana-delete.jpg');
      expect(before['sortOrder'], 4);
      expect(before.containsKey('bytes'), isFalse);
      expect(before.containsKey('status'), isFalse);
      expect(before.containsKey('verificationStatus'), isFalse);
    },
  );

  test(
    'add and delete roll back when the audit event cannot be written',
    () async {
      final VaccinationFamilyFixture fixture = await createFamilyWithChild(
        database,
      );
      final VaccinationCardAttachment created = await repository.addAttachment(
        _draft(childId: fixture.child.id, filePath: '/cards/existing.jpg'),
      );

      await database.database.execute(
        'DROP TABLE vaccination_card_attachment_events',
      );

      await expectLater(
        repository.addAttachment(
          _draft(childId: fixture.child.id, filePath: '/cards/rollback.jpg'),
        ),
        throwsA(anything),
      );
      final List<Map<String, Object?>> rollbackRows = await database.database
          .query(
            'vaccination_card_attachments',
            where: 'file_path = ?',
            whereArgs: <Object?>['/cards/rollback.jpg'],
          );
      expect(rollbackRows, isEmpty);

      await expectLater(
        repository.deleteAttachment(
          childId: fixture.child.id,
          attachmentId: created.id,
        ),
        throwsA(anything),
      );
      expect(
        await repository.getAttachment(fixture.child.id, created.id),
        isNotNull,
      );
    },
  );

  test('attachment mutations never touch records or record events', () async {
    await seedVaccinationSchedule(database);
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
    );
    final int recordId = await insertChildVaccinationRecord(
      database,
      childId: fixture.child.id,
      scheduledDoseId: 'sd-bcg-unica',
      datePrecision: 'exact',
      administeredOn: '2026-01-15',
    );
    await database.database.insert(
      'vaccination_record_events',
      <String, Object?>{
        'child_id': fixture.child.id,
        'record_id': recordId,
        'event_type': 'created',
        'snapshot_json': '{}',
        'created_at': '2026-01-15T12:00:00.000',
      },
    );

    Future<List<Map<String, Object?>>> snapshotTable(String table) {
      return database.database.query(table, orderBy: 'id ASC');
    }

    final List<Map<String, Object?>> recordsBefore = await snapshotTable(
      'child_vaccination_records',
    );
    final List<Map<String, Object?>> recordEventsBefore = await snapshotTable(
      'vaccination_record_events',
    );

    final VaccinationCardAttachment attachment = await repository.addAttachment(
      _draft(childId: fixture.child.id, filePath: '/cards/ana.jpg'),
    );
    await repository.deleteAttachment(
      childId: fixture.child.id,
      attachmentId: attachment.id,
    );

    expect(await snapshotTable('child_vaccination_records'), recordsBefore);
    expect(
      await snapshotTable('vaccination_record_events'),
      recordEventsBefore,
    );
    expect(await repository.listEventsForChild(fixture.child.id), hasLength(2));
  });

  test('child deletion cascades attachments and attachment events', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
    );
    await repository.addAttachment(
      _draft(childId: fixture.child.id, filePath: '/cards/ana-1.jpg'),
    );
    await repository.addAttachment(
      _draft(childId: fixture.child.id, filePath: '/cards/ana-2.jpg'),
    );
    expect(await repository.listAttachments(fixture.child.id), hasLength(2));
    expect(await repository.listEventsForChild(fixture.child.id), hasLength(2));

    await ChildRepository(database).deleteChild(fixture.child.id);

    expect(
      await database.database.query(
        'vaccination_card_attachments',
        where: 'child_id = ?',
        whereArgs: <Object?>[fixture.child.id],
      ),
      isEmpty,
    );
    expect(
      await database.database.query(
        'vaccination_card_attachment_events',
        where: 'child_id = ?',
        whereArgs: <Object?>[fixture.child.id],
      ),
      isEmpty,
    );
  });

  test('attachments and events persist after closing and reopening', () async {
    final Directory directory = await Directory.systemTemp.createTemp(
      'semaforo_attachments_persist_',
    );
    addTearDown(() async {
      if (directory.existsSync()) {
        await directory.delete(recursive: true);
      }
    });

    await database.close();
    final String path = p.join(directory.path, 'attachments.db');
    database = await openTestDatabase(path: path);
    repository = VaccinationCardAttachmentRepository(database);
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
    );
    final VaccinationCardAttachment created = await repository.addAttachment(
      _draft(
        childId: fixture.child.id,
        filePath: '/cards/persist.jpg',
        sortOrder: 2,
      ),
    );
    await database.close();

    database = await openTestDatabase(path: path);
    repository = VaccinationCardAttachmentRepository(database);

    final List<VaccinationCardAttachment> attachments = await repository
        .listAttachments(fixture.child.id);
    expect(attachments, hasLength(1));
    expect(attachments.single.id, created.id);
    expect(attachments.single.filePath, '/cards/persist.jpg');
    expect(attachments.single.sortOrder, 2);

    final List<VaccinationAttachmentEvent> events = await repository
        .listEventsForChild(fixture.child.id);
    expect(events, hasLength(1));
    expect(events.single.eventType, VaccinationAttachmentEventType.created);
    expect(events.single.attachmentId, created.id);

    await database.close();
    database = await openTestDatabase();
  });
}
