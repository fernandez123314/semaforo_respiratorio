/// Read-only vaccine catalog entry stored in `vaccines`.
class Vaccine {
  const Vaccine({
    required this.id,
    required this.nameSource,
    required this.abbreviation,
    required this.inChildCatalog,
    required this.sortOrder,
    required this.notes,
  });

  factory Vaccine.fromMap(Map<String, Object?> map) {
    return Vaccine(
      id: map['id']! as String,
      nameSource: map['name_source']! as String,
      abbreviation: map['abbreviation'] as String?,
      inChildCatalog: (map['in_child_catalog']! as int) == 1,
      sortOrder: map['sort_order']! as int,
      notes: map['notes'] as String?,
    );
  }

  final String id;
  final String nameSource;
  final String? abbreviation;
  final bool inChildCatalog;
  final int sortOrder;
  final String? notes;
}
