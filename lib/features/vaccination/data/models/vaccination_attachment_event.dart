import 'dart:convert';

import 'vaccination_card_attachment.dart';

enum VaccinationAttachmentEventType {
  created('created'),
  deleted('deleted');

  const VaccinationAttachmentEventType(this.storageValue);

  final String storageValue;

  static VaccinationAttachmentEventType fromStorage(String value) {
    for (final VaccinationAttachmentEventType type in values) {
      if (type.storageValue == value) {
        return type;
      }
    }
    throw ArgumentError.value(value, 'value', 'Unknown attachment event type.');
  }
}

/// Internal audit event stored in `vaccination_card_attachment_events`.
///
/// The model is intentionally internal: CP7 exposes no audit screen.
class VaccinationAttachmentEvent {
  const VaccinationAttachmentEvent({
    required this.id,
    required this.childId,
    required this.attachmentId,
    required this.eventType,
    required this.snapshotJson,
    required this.createdAt,
  });

  factory VaccinationAttachmentEvent.fromMap(Map<String, Object?> map) {
    return VaccinationAttachmentEvent(
      id: map['id']! as int,
      childId: map['child_id']! as int,
      attachmentId: map['attachment_id']! as int,
      eventType: VaccinationAttachmentEventType.fromStorage(
        map['event_type']! as String,
      ),
      snapshotJson: map['snapshot_json']! as String,
      createdAt: DateTime.parse(map['created_at']! as String),
    );
  }

  final int id;
  final int childId;
  final int attachmentId;
  final VaccinationAttachmentEventType eventType;
  final String snapshotJson;
  final DateTime createdAt;
}

/// Deterministic JSON snapshots for internal attachment audit events.
///
/// Envelope keys are always written in a fixed order:
/// * created: `{schema, after}`
/// * deleted: `{schema, before}`
///
/// Snapshots contain attachment metadata only. Image bytes and derived
/// vaccination statuses are never included.
abstract final class VaccinationAttachmentSnapshotCodec {
  static const int schemaVersion = 1;

  static Map<String, Object?> snapshotOf(VaccinationCardAttachment attachment) {
    return <String, Object?>{
      'id': attachment.id,
      'childId': attachment.childId,
      'filePath': attachment.filePath,
      'sortOrder': attachment.sortOrder,
      'createdAt': attachment.createdAt.toIso8601String(),
    };
  }

  static String encodeCreated(VaccinationCardAttachment after) {
    return jsonEncode(<String, Object?>{
      'schema': schemaVersion,
      'after': snapshotOf(after),
    });
  }

  static String encodeDeleted(VaccinationCardAttachment before) {
    return jsonEncode(<String, Object?>{
      'schema': schemaVersion,
      'before': snapshotOf(before),
    });
  }

  static Map<String, dynamic> decode(String snapshotJson) {
    return jsonDecode(snapshotJson) as Map<String, dynamic>;
  }
}
