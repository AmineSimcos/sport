import '../../core/values/app_constants.dart';

/// Une formule vendue par la salle : abonnement a duree, carnet de seances
/// ou acces a la journee.
class Plan {
  Plan({
    this.id,
    required this.name,
    required this.type,
    required this.price,
    this.durationDays = 0,
    this.sessionsCount = 0,
    this.discipline,
    this.description,
    this.colorValue = 0xFFFF5A1F,
    this.isActive = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final int? id;
  final String name;
  final PlanType type;
  final double price;

  /// Duree de validite en jours (formules a duree).
  final int durationDays;

  /// Nombre de seances incluses (carnets).
  final int sessionsCount;
  final String? discipline;
  final String? description;
  final int colorValue;
  final bool isActive;
  final DateTime createdAt;

  /// Libelle court du contenu de la formule.
  String get contentLabel => switch (type) {
        PlanType.duration => '$durationDays jours',
        PlanType.sessions => '$sessionsCount seances',
        PlanType.dayPass => '1 seance',
      };

  /// Prix ramene a la seance ou au jour, utile pour comparer les formules.
  double get unitPrice {
    if (type == PlanType.sessions && sessionsCount > 0) {
      return price / sessionsCount;
    }
    if (type == PlanType.duration && durationDays > 0) {
      return price / durationDays;
    }
    return price;
  }

  Plan copyWith({
    int? id,
    String? name,
    PlanType? type,
    double? price,
    int? durationDays,
    int? sessionsCount,
    String? discipline,
    String? description,
    int? colorValue,
    bool? isActive,
  }) {
    return Plan(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      price: price ?? this.price,
      durationDays: durationDays ?? this.durationDays,
      sessionsCount: sessionsCount ?? this.sessionsCount,
      discipline: discipline ?? this.discipline,
      description: description ?? this.description,
      colorValue: colorValue ?? this.colorValue,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'name': name,
        'type': type.name,
        'price': price,
        'duration_days': durationDays,
        'sessions_count': sessionsCount,
        'discipline': discipline,
        'description': description,
        'color_value': colorValue,
        'is_active': isActive ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  factory Plan.fromMap(Map<String, Object?> m) => Plan(
        id: m['id'] as int?,
        name: m['name'] as String? ?? '',
        type: PlanType.fromName(m['type'] as String?),
        price: (m['price'] as num? ?? 0).toDouble(),
        durationDays: m['duration_days'] as int? ?? 0,
        sessionsCount: m['sessions_count'] as int? ?? 0,
        discipline: m['discipline'] as String?,
        description: m['description'] as String?,
        colorValue: m['color_value'] as int? ?? 0xFFFF5A1F,
        isActive: (m['is_active'] as int? ?? 1) == 1,
        createdAt:
            DateTime.tryParse(m['created_at'] as String? ?? '') ?? DateTime.now(),
      );
}
