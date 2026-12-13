class GuardianDraft {
  const GuardianDraft({required this.firstName, required this.lastName});

  final String firstName;
  final String lastName;
}

class Guardian {
  const Guardian({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String firstName;
  final String lastName;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get fullName => '$firstName $lastName';

  Guardian copyWith({
    String? firstName,
    String? lastName,
    DateTime? updatedAt,
  }) {
    return Guardian(
      id: id,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'first_name': firstName,
      'last_name': lastName,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory Guardian.fromMap(Map<String, Object?> map) {
    return Guardian(
      id: map['id']! as int,
      firstName: map['first_name']! as String,
      lastName: map['last_name']! as String,
      createdAt: DateTime.parse(map['created_at']! as String),
      updatedAt: DateTime.parse(map['updated_at']! as String),
    );
  }

  String get initials {
    final String first = firstName.trim().isEmpty ? '' : firstName.trim()[0];
    final String last = lastName.trim().isEmpty ? '' : lastName.trim()[0];
    return '$first$last'.toUpperCase();
  }
}

/// Convenience for serializing a new guardian without an identifier.
Map<String, Object?> guardianDraftToMap(
  GuardianDraft draft,
  DateTime now,
) {
  return <String, Object?>{
    'first_name': draft.firstName.trim(),
    'last_name': draft.lastName.trim(),
    'created_at': now.toIso8601String(),
    'updated_at': now.toIso8601String(),
  };
}
