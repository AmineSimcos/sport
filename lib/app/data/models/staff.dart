import '../../core/values/app_constants.dart';

/// Un compte utilisateur du logiciel (accueil, coach, gerant...).
class Staff {
  Staff({
    this.id,
    required this.name,
    required this.username,
    required this.passwordHash,
    this.role = StaffRole.reception,
    this.phone,
    this.isActive = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final int? id;
  final String name;
  final String username;
  final String passwordHash;
  final StaffRole role;
  final String? phone;
  final bool isActive;
  final DateTime createdAt;

  Staff copyWith({
    String? name,
    String? username,
    String? passwordHash,
    StaffRole? role,
    String? phone,
    bool? isActive,
  }) =>
      Staff(
        id: id,
        name: name ?? this.name,
        username: username ?? this.username,
        passwordHash: passwordHash ?? this.passwordHash,
        role: role ?? this.role,
        phone: phone ?? this.phone,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt,
      );

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'name': name,
        'username': username,
        'password_hash': passwordHash,
        'role': role.name,
        'phone': phone,
        'is_active': isActive ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  factory Staff.fromMap(Map<String, Object?> m) => Staff(
        id: m['id'] as int?,
        name: m['name'] as String? ?? '',
        username: m['username'] as String? ?? '',
        passwordHash: m['password_hash'] as String? ?? '',
        role: StaffRole.fromName(m['role'] as String?),
        phone: m['phone'] as String?,
        isActive: (m['is_active'] as int? ?? 1) == 1,
        createdAt:
            DateTime.tryParse(m['created_at'] as String? ?? '') ?? DateTime.now(),
      );
}
