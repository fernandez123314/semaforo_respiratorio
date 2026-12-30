/// Documentary photo attachment for one child vaccination card.
///
/// Attachments are child-scoped metadata only. They never carry image bytes,
/// clinical status, verification, or dose linkage.
class VaccinationCardAttachment {
  const VaccinationCardAttachment({
    required this.id,
    required this.childId,
    required this.filePath,
    required this.sortOrder,
    required this.createdAt,
  });

  factory VaccinationCardAttachment.fromMap(Map<String, Object?> map) {
    return VaccinationCardAttachment(
      id: map['id']! as int,
      childId: map['child_id']! as int,
      filePath: map['file_path']! as String,
      sortOrder: map['sort_order']! as int,
      createdAt: DateTime.parse(map['created_at']! as String),
    );
  }

  final int id;
  final int childId;
  final String filePath;
  final int sortOrder;
  final DateTime createdAt;
}

/// Input values for attaching one documentary photo to a child profile.
class VaccinationCardAttachmentDraft {
  const VaccinationCardAttachmentDraft({
    required this.childId,
    required this.filePath,
    this.sortOrder,
  });

  final int childId;
  final String filePath;

  /// Optional explicit order. When omitted the repository appends the
  /// attachment after the current last item.
  final int? sortOrder;

  String get normalizedFilePath => filePath.trim();
}

/// The requested child profile does not exist.
class VaccinationAttachmentChildNotFoundException implements Exception {
  const VaccinationAttachmentChildNotFoundException(this.childId);

  final int childId;

  @override
  String toString() =>
      'VaccinationAttachmentChildNotFoundException(childId: $childId)';
}

/// The child already has an attachment with the same path.
class DuplicateVaccinationAttachmentException implements Exception {
  const DuplicateVaccinationAttachmentException(this.existing);

  final VaccinationCardAttachment existing;

  @override
  String toString() =>
      'DuplicateVaccinationAttachmentException('
      'attachmentId: ${existing.id})';
}

/// The child already has the maximum number of attachments.
class VaccinationAttachmentLimitException implements Exception {
  const VaccinationAttachmentLimitException(this.childId, this.limit);

  final int childId;
  final int limit;

  @override
  String toString() =>
      'VaccinationAttachmentLimitException('
      'childId: $childId, limit: $limit)';
}

/// The requested attachment id does not exist.
class VaccinationAttachmentNotFoundException implements Exception {
  const VaccinationAttachmentNotFoundException(this.attachmentId);

  final int attachmentId;

  @override
  String toString() =>
      'VaccinationAttachmentNotFoundException(attachmentId: $attachmentId)';
}

/// The attachment belongs to a different child profile.
class VaccinationAttachmentOwnershipException implements Exception {
  const VaccinationAttachmentOwnershipException(
    this.attachmentId,
    this.expectedChildId,
  );

  final int attachmentId;
  final int expectedChildId;

  @override
  String toString() =>
      'VaccinationAttachmentOwnershipException('
      'attachmentId: $attachmentId, expectedChildId: $expectedChildId)';
}
