import '../../../../core/utils/app_date_utils.dart';

enum ChildSex {
  female('female'),
  male('male'),
  unspecified('unspecified');

  const ChildSex(this.storageValue);

  final String storageValue;

  static ChildSex fromStorage(String value) {
    for (final ChildSex sex in values) {
      if (sex.storageValue == value) {
        return sex;
      }
    }
    return ChildSex.unspecified;
  }
}

class ChildProfileDraft {
  const ChildProfileDraft({
    required this.guardianId,
    required this.firstName,
    required this.lastName,
    required this.dateOfBirth,
    required this.sex,
    this.photoPath,
    this.birthWeight,
    this.birthHeight,
    this.notes,
  });

  final int guardianId;
  final String firstName;
  final String lastName;
  final DateTime dateOfBirth;
  final ChildSex sex;
  final String? photoPath;
  final double? birthWeight;
  final double? birthHeight;
  final String? notes;
}

class ChildProfile {
  const ChildProfile({
    required this.id,
    required this.guardianId,
    required this.firstName,
    required this.lastName,
    required this.dateOfBirth,
    required this.sex,
    required this.createdAt,
    required this.updatedAt,
    this.photoPath,
    this.birthWeight,
    this.birthHeight,
    this.notes,
  });

  final int id;
  final int guardianId;
  final String firstName;
  final String lastName;
  final DateTime dateOfBirth;
  final ChildSex sex;
  final String? photoPath;
  final double? birthWeight;
  final double? birthHeight;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get fullName => '$firstName $lastName';

  String get initials {
    final String first = firstName.trim().isEmpty ? '' : firstName.trim()[0];
    final String last = lastName.trim().isEmpty ? '' : lastName.trim()[0];
    return '$first$last'.toUpperCase();
  }

  ChildProfile copyWith({
    String? firstName,
    String? lastName,
    DateTime? dateOfBirth,
    ChildSex? sex,
    String? photoPath,
    bool clearPhoto = false,
    double? birthWeight,
    bool clearBirthWeight = false,
    double? birthHeight,
    bool clearBirthHeight = false,
    String? notes,
    bool clearNotes = false,
    DateTime? updatedAt,
  }) {
    return ChildProfile(
      id: id,
      guardianId: guardianId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      sex: sex ?? this.sex,
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
      birthWeight: clearBirthWeight
          ? null
          : (birthWeight ?? this.birthWeight),
      birthHeight: clearBirthHeight
          ? null
          : (birthHeight ?? this.birthHeight),
      notes: clearNotes ? null : (notes ?? this.notes),
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'guardian_id': guardianId,
      'first_name': firstName,
      'last_name': lastName,
      'date_of_birth': AppDateUtils.serializeDate(dateOfBirth),
      'sex': sex.storageValue,
      'photo_path': photoPath,
      'birth_weight': birthWeight,
      'birth_height': birthHeight,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory ChildProfile.fromMap(Map<String, Object?> map) {
    return ChildProfile(
      id: map['id']! as int,
      guardianId: map['guardian_id']! as int,
      firstName: map['first_name']! as String,
      lastName: map['last_name']! as String,
      dateOfBirth: AppDateUtils.parseDate(map['date_of_birth']! as String),
      sex: ChildSex.fromStorage(map['sex']! as String),
      photoPath: map['photo_path'] as String?,
      birthWeight: (map['birth_weight'] as num?)?.toDouble(),
      birthHeight: (map['birth_height'] as num?)?.toDouble(),
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at']! as String),
      updatedAt: DateTime.parse(map['updated_at']! as String),
    );
  }
}

Map<String, Object?> childDraftToMap(
  ChildProfileDraft draft,
  DateTime now,
) {
  return <String, Object?>{
    'guardian_id': draft.guardianId,
    'first_name': draft.firstName.trim(),
    'last_name': draft.lastName.trim(),
    'date_of_birth': AppDateUtils.serializeDate(draft.dateOfBirth),
    'sex': draft.sex.storageValue,
    'photo_path': draft.photoPath,
    'birth_weight': draft.birthWeight,
    'birth_height': draft.birthHeight,
    'notes': normalizeChildNotes(draft.notes),
    'created_at': now.toIso8601String(),
    'updated_at': now.toIso8601String(),
  };
}

String? normalizeChildNotes(String? notes) {
  final String? trimmed = notes?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}
