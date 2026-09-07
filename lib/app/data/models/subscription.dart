import '../../core/utils/extensions.dart';
import '../../core/values/app_constants.dart';

/// Un abonnement souscrit par un membre a une date donnee.
///
/// Le modele porte a la fois les formules a duree (date de fin) et les
/// carnets de seances (compteur), ce qui permet d'afficher un « reste »
/// homogene sur l'ecran de pointage.
class Subscription {
  Subscription({
    this.id,
    required this.memberId,
    required this.planId,
    required this.planName,
    required this.planType,
    required this.startDate,
    this.endDate,
    this.sessionsTotal = 0,
    this.sessionsUsed = 0,
    required this.price,
    this.amountPaid = 0,
    this.status = SubscriptionStatus.active,
    this.note,
    this.frozenDays = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final int? id;
  final int memberId;
  final int? planId;

  /// Copie du nom et du type de la formule au moment de la vente : la
  /// modification ulterieure d'un tarif ne doit pas reecrire l'historique.
  final String planName;
  final PlanType planType;
  final DateTime startDate;
  final DateTime? endDate;
  final int sessionsTotal;
  final int sessionsUsed;
  final double price;
  final double amountPaid;
  final SubscriptionStatus status;
  final String? note;
  final int frozenDays;
  final DateTime createdAt;

  double get balance => (price - amountPaid).clamp(0, double.infinity);
  bool get isFullyPaid => balance <= 0.009;
  int get sessionsLeft => (sessionsTotal - sessionsUsed).clamp(0, 1 << 31);

  /// Jours restants avant expiration (negatif si deja expire).
  int get daysLeft =>
      endDate == null ? 0 : endDate!.daysFromToday;

  /// Vrai si l'abonnement permet encore d'entrer aujourd'hui.
  bool get isUsable {
    if (status != SubscriptionStatus.active) return false;
    if (planType == PlanType.sessions) return sessionsLeft > 0;
    if (endDate == null) return false;
    return !DateTime.now().startOfDay.isAfter(endDate!.startOfDay);
  }

  /// Valeur « restante » affichee a l'accueil.
  String get remainingLabel => switch (planType) {
        PlanType.sessions => '$sessionsLeft seance(s) restante(s)',
        PlanType.dayPass => sessionsLeft > 0 ? 'Valide' : 'Consomme',
        PlanType.duration => daysLeft < 0
            ? 'Expire depuis ${daysLeft.abs()} j'
            : '$daysLeft jour(s) restant(s)',
      };

  /// Progression consommee, entre 0 et 1 (pour les jauges).
  double get progress {
    if (planType == PlanType.sessions) {
      if (sessionsTotal == 0) return 0;
      return (sessionsUsed / sessionsTotal).clamp(0, 1);
    }
    if (endDate == null) return 0;
    final int total = endDate!.difference(startDate).inDays;
    if (total <= 0) return 1;
    final int done = DateTime.now().difference(startDate).inDays;
    return (done / total).clamp(0, 1);
  }

  Subscription copyWith({
    int? id,
    int? memberId,
    int? planId,
    String? planName,
    PlanType? planType,
    DateTime? startDate,
    DateTime? endDate,
    int? sessionsTotal,
    int? sessionsUsed,
    double? price,
    double? amountPaid,
    SubscriptionStatus? status,
    String? note,
    int? frozenDays,
  }) {
    return Subscription(
      id: id ?? this.id,
      memberId: memberId ?? this.memberId,
      planId: planId ?? this.planId,
      planName: planName ?? this.planName,
      planType: planType ?? this.planType,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      sessionsTotal: sessionsTotal ?? this.sessionsTotal,
      sessionsUsed: sessionsUsed ?? this.sessionsUsed,
      price: price ?? this.price,
      amountPaid: amountPaid ?? this.amountPaid,
      status: status ?? this.status,
      note: note ?? this.note,
      frozenDays: frozenDays ?? this.frozenDays,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'member_id': memberId,
        'plan_id': planId,
        'plan_name': planName,
        'plan_type': planType.name,
        'start_date': startDate.toIso8601String(),
        'end_date': endDate?.toIso8601String(),
        'sessions_total': sessionsTotal,
        'sessions_used': sessionsUsed,
        'price': price,
        'amount_paid': amountPaid,
        'status': status.name,
        'note': note,
        'frozen_days': frozenDays,
        'created_at': createdAt.toIso8601String(),
      };

  factory Subscription.fromMap(Map<String, Object?> m) => Subscription(
        id: m['id'] as int?,
        memberId: m['member_id'] as int? ?? 0,
        planId: m['plan_id'] as int?,
        planName: m['plan_name'] as String? ?? '',
        planType: PlanType.fromName(m['plan_type'] as String?),
        startDate:
            DateTime.tryParse(m['start_date'] as String? ?? '') ?? DateTime.now(),
        endDate: DateTime.tryParse(m['end_date'] as String? ?? ''),
        sessionsTotal: m['sessions_total'] as int? ?? 0,
        sessionsUsed: m['sessions_used'] as int? ?? 0,
        price: (m['price'] as num? ?? 0).toDouble(),
        amountPaid: (m['amount_paid'] as num? ?? 0).toDouble(),
        status: SubscriptionStatus.fromName(m['status'] as String?),
        note: m['note'] as String?,
        frozenDays: m['frozen_days'] as int? ?? 0,
        createdAt:
            DateTime.tryParse(m['created_at'] as String? ?? '') ?? DateTime.now(),
      );
}
