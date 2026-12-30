/// Read-only schedule version metadata stored in `schedule_versions`.
class ScheduleVersion {
  const ScheduleVersion({
    required this.id,
    required this.countryCode,
    required this.issuer,
    required this.title,
    required this.edition,
    required this.publicationYear,
    required this.regulatoryReference,
    required this.sourceDocumentPath,
    required this.sourceUrl,
    required this.publicationDate,
    required this.effectiveFrom,
    required this.effectiveTo,
    required this.verificationStatus,
    required this.notes,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ScheduleVersion.fromMap(Map<String, Object?> map) {
    return ScheduleVersion(
      id: map['id']! as String,
      countryCode: map['country_code']! as String,
      issuer: map['issuer']! as String,
      title: map['title']! as String,
      edition: map['edition'] as String?,
      publicationYear: map['publication_year'] as int?,
      regulatoryReference: map['regulatory_reference'] as String?,
      sourceDocumentPath: map['source_document_path'] as String?,
      sourceUrl: map['source_url'] as String?,
      publicationDate: map['publication_date'] as String?,
      effectiveFrom: map['effective_from'] as String?,
      effectiveTo: map['effective_to'] as String?,
      verificationStatus: map['verification_status']! as String,
      notes: map['notes'] as String?,
      isActive: (map['is_active']! as int) == 1,
      createdAt: DateTime.parse(map['created_at']! as String),
      updatedAt: DateTime.parse(map['updated_at']! as String),
    );
  }

  final String id;
  final String countryCode;
  final String issuer;
  final String title;
  final String? edition;
  final int? publicationYear;
  final String? regulatoryReference;
  final String? sourceDocumentPath;
  final String? sourceUrl;
  final String? publicationDate;
  final String? effectiveFrom;
  final String? effectiveTo;
  final String verificationStatus;
  final String? notes;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
}
