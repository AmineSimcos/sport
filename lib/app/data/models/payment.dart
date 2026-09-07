import '../../core/values/app_constants.dart';

/// Un encaissement, quelle qu'en soit l'origine (abonnement ou boutique).
///
/// Toutes les recettes passent par cette table : c'est elle qui alimente le
/// chiffre d'affaires des statistiques.
class Payment {
  Payment({
    this.id,
    this.memberId,
    this.memberName,
    this.subscriptionId,
    this.saleId,
    required this.amount,
    this.method = PaymentMethod.cash,
    this.kind = PaymentKind.other,
    this.label,
    this.staffId,
    DateTime? paidAt,
  }) : paidAt = paidAt ?? DateTime.now();

  final int? id;
  final int? memberId;
  final String? memberName;
  final int? subscriptionId;
  final int? saleId;
  final double amount;
  final PaymentMethod method;
  final PaymentKind kind;
  final String? label;
  final int? staffId;
  final DateTime paidAt;

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'member_id': memberId,
        'subscription_id': subscriptionId,
        'sale_id': saleId,
        'amount': amount,
        'method': method.name,
        'kind': kind.name,
        'label': label,
        'staff_id': staffId,
        'paid_at': paidAt.toIso8601String(),
      };

  factory Payment.fromMap(Map<String, Object?> m) => Payment(
        id: m['id'] as int?,
        memberId: m['member_id'] as int?,
        memberName: m['member_name'] as String?,
        subscriptionId: m['subscription_id'] as int?,
        saleId: m['sale_id'] as int?,
        amount: (m['amount'] as num? ?? 0).toDouble(),
        method: PaymentMethod.fromName(m['method'] as String?),
        kind: PaymentKind.fromName(m['kind'] as String?),
        label: m['label'] as String?,
        staffId: m['staff_id'] as int?,
        paidAt: DateTime.tryParse(m['paid_at'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Une depense de la salle, deduite du resultat net.
class Expense {
  Expense({
    this.id,
    required this.label,
    required this.category,
    required this.amount,
    this.note,
    DateTime? spentAt,
  }) : spentAt = spentAt ?? DateTime.now();

  final int? id;
  final String label;
  final String category;
  final double amount;
  final String? note;
  final DateTime spentAt;

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'label': label,
        'category': category,
        'amount': amount,
        'note': note,
        'spent_at': spentAt.toIso8601String(),
      };

  factory Expense.fromMap(Map<String, Object?> m) => Expense(
        id: m['id'] as int?,
        label: m['label'] as String? ?? '',
        category: m['category'] as String? ?? 'Autre',
        amount: (m['amount'] as num? ?? 0).toDouble(),
        note: m['note'] as String?,
        spentAt:
            DateTime.tryParse(m['spent_at'] as String? ?? '') ?? DateTime.now(),
      );
}
