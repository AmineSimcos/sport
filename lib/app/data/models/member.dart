import 'dart:convert';

import '../../core/utils/extensions.dart';

/// Un adherent de la salle.
class Member {
  Member({
    this.id,
    required this.code,
    required this.firstName,
    required this.lastName,
    this.phone,
    this.email,
    this.gender = 'H',
    this.birthDate,
    this.address,
    this.discipline,
    this.photoPath,
    this.faceEmbedding,
    this.emergencyContact,
    this.notes,
    this.isActive = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final int? id;

  /// Identifiant court imprime sur la carte et encode dans le QR (ex. IC-000148).
  final String code;
  final String firstName;
  final String lastName;
  final String? phone;
  final String? email;
  final String gender;
  final DateTime? birthDate;
  final String? address;
  final String? discipline;
  final String? photoPath;

  /// Vecteur biometrique du visage (normalise). `null` si non enrole.
  final List<double>? faceEmbedding;
  final String? emergencyContact;
  final String? notes;
  final bool isActive;
  final DateTime createdAt;

  String get fullName => '$firstName $lastName'.trim();
  bool get hasFace => faceEmbedding != null && faceEmbedding!.isNotEmpty;
  String get searchIndex => '$fullName $code ${phone ?? ''}'.searchable;

  int? get age {
    if (birthDate == null) return null;
    final DateTime now = DateTime.now();
    int a = now.year - birthDate!.year;
    if (now.month < birthDate!.month ||
        (now.month == birthDate!.month && now.day < birthDate!.day)) {
      a--;
    }
    return a;
  }

  Member copyWith({
    int? id,
    String? code,
    String? firstName,
    String? lastName,
    String? phone,
    String? email,
    String? gender,
    DateTime? birthDate,
    String? address,
    String? discipline,
    String? photoPath,
    List<double>? faceEmbedding,
    String? emergencyContact,
    String? notes,
    bool? isActive,
    DateTime? createdAt,
    bool clearFace = false,
    bool clearPhoto = false,
  }) {
    return Member(
      id: id ?? this.id,
      code: code ?? this.code,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      address: address ?? this.address,
      discipline: discipline ?? this.discipline,
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
      faceEmbedding: clearFace ? null : (faceEmbedding ?? this.faceEmbedding),
      emergencyContact: emergencyContact ?? this.emergencyContact,
      notes: notes ?? this.notes,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'code': code,
        'first_name': firstName,
        'last_name': lastName,
        'phone': phone,
        'email': email,
        'gender': gender,
        'birth_date': birthDate?.toIso8601String(),
        'address': address,
        'discipline': discipline,
        'photo_path': photoPath,
        'face_embedding':
            faceEmbedding == null ? null : jsonEncode(faceEmbedding),
        'emergency_contact': emergencyContact,
        'notes': notes,
        'is_active': isActive ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  factory Member.fromMap(Map<String, Object?> m) {
    List<double>? emb;
    final Object? raw = m['face_embedding'];
    if (raw is String && raw.isNotEmpty) {
      emb = (jsonDecode(raw) as List<dynamic>)
          .map((dynamic e) => (e as num).toDouble())
          .toList();
    }
    return Member(
      id: m['id'] as int?,
      code: m['code'] as String? ?? '',
      firstName: m['first_name'] as String? ?? '',
      lastName: m['last_name'] as String? ?? '',
      phone: m['phone'] as String?,
      email: m['email'] as String?,
      gender: m['gender'] as String? ?? 'H',
      birthDate: _date(m['birth_date']),
      address: m['address'] as String?,
      discipline: m['discipline'] as String?,
      photoPath: m['photo_path'] as String?,
      faceEmbedding: emb,
      emergencyContact: m['emergency_contact'] as String?,
      notes: m['notes'] as String?,
      isActive: (m['is_active'] as int? ?? 1) == 1,
      createdAt: _date(m['created_at']) ?? DateTime.now(),
    );
  }

  static DateTime? _date(Object? v) =>
      v is String && v.isNotEmpty ? DateTime.tryParse(v) : null;
}
