import '../../core/values/app_constants.dart';

/// Une ligne d'un ticket de caisse.
class SaleItem {
  SaleItem({
    this.id,
    this.saleId,
    required this.productId,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    this.unitCost = 0,
  });

  final int? id;
  final int? saleId;
  final int productId;

  /// Nom fige au moment de la vente.
  final String name;
  final double quantity;
  final double unitPrice;
  final double unitCost;

  double get total => quantity * unitPrice;
  double get margin => quantity * (unitPrice - unitCost);

  SaleItem copyWith({double? quantity, double? unitPrice, int? saleId}) =>
      SaleItem(
        id: id,
        saleId: saleId ?? this.saleId,
        productId: productId,
        name: name,
        quantity: quantity ?? this.quantity,
        unitPrice: unitPrice ?? this.unitPrice,
        unitCost: unitCost,
      );

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'sale_id': saleId,
        'product_id': productId,
        'name': name,
        'quantity': quantity,
        'unit_price': unitPrice,
        'unit_cost': unitCost,
      };

  factory SaleItem.fromMap(Map<String, Object?> m) => SaleItem(
        id: m['id'] as int?,
        saleId: m['sale_id'] as int?,
        productId: m['product_id'] as int? ?? 0,
        name: m['name'] as String? ?? '',
        quantity: (m['quantity'] as num? ?? 0).toDouble(),
        unitPrice: (m['unit_price'] as num? ?? 0).toDouble(),
        unitCost: (m['unit_cost'] as num? ?? 0).toDouble(),
      );
}

/// Un ticket de caisse de la boutique.
class Sale {
  Sale({
    this.id,
    required this.code,
    this.memberId,
    this.memberName,
    required this.subtotal,
    this.discount = 0,
    required this.total,
    this.paid = 0,
    this.method = PaymentMethod.cash,
    this.staffId,
    this.staffName,
    this.note,
    this.items = const <SaleItem>[],
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final int? id;
  final String code;
  final int? memberId;
  final String? memberName;
  final double subtotal;
  final double discount;
  final double total;
  final double paid;
  final PaymentMethod method;
  final int? staffId;
  final String? staffName;
  final String? note;
  final List<SaleItem> items;
  final DateTime createdAt;

  double get change => (paid - total).clamp(0, double.infinity);
  double get margin => items.fold<double>(0, (double a, SaleItem b) => a + b.margin) - discount;
  int get itemCount => items.length;

  Sale copyWith({int? id, List<SaleItem>? items}) => Sale(
        id: id ?? this.id,
        code: code,
        memberId: memberId,
        memberName: memberName,
        subtotal: subtotal,
        discount: discount,
        total: total,
        paid: paid,
        method: method,
        staffId: staffId,
        staffName: staffName,
        note: note,
        items: items ?? this.items,
        createdAt: createdAt,
      );

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'code': code,
        'member_id': memberId,
        'subtotal': subtotal,
        'discount': discount,
        'total': total,
        'paid': paid,
        'method': method.name,
        'staff_id': staffId,
        'note': note,
        'created_at': createdAt.toIso8601String(),
      };

  factory Sale.fromMap(Map<String, Object?> m,
          {List<SaleItem> items = const <SaleItem>[]}) =>
      Sale(
        id: m['id'] as int?,
        code: m['code'] as String? ?? '',
        memberId: m['member_id'] as int?,
        memberName: m['member_name'] as String?,
        subtotal: (m['subtotal'] as num? ?? 0).toDouble(),
        discount: (m['discount'] as num? ?? 0).toDouble(),
        total: (m['total'] as num? ?? 0).toDouble(),
        paid: (m['paid'] as num? ?? 0).toDouble(),
        method: PaymentMethod.fromName(m['method'] as String?),
        staffId: m['staff_id'] as int?,
        staffName: m['staff_name'] as String?,
        note: m['note'] as String?,
        items: items,
        createdAt:
            DateTime.tryParse(m['created_at'] as String? ?? '') ?? DateTime.now(),
      );
}
