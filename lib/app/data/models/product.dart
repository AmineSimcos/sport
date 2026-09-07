import '../../core/utils/extensions.dart';

/// Un article vendu au comptoir (boisson, complement, textile, accessoire...).
class Product {
  Product({
    this.id,
    required this.name,
    required this.category,
    required this.price,
    this.cost = 0,
    this.stock = 0,
    this.minStock = 5,
    this.unit = 'piece',
    this.barcode,
    this.imagePath,
    this.colorValue = 0xFF4C8DFF,
    this.isActive = true,
    this.trackStock = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final int? id;
  final String name;
  final String category;
  final double price;

  /// Prix d'achat, sert au calcul de la marge dans les statistiques.
  final double cost;
  final double stock;
  final double minStock;

  /// « piece », « dose », « bouteille »... Les doses de whey se vendent au gramme
  /// ou a l'unite selon le parametrage.
  final String unit;
  final String? barcode;
  final String? imagePath;
  final int colorValue;
  final bool isActive;

  /// Faux pour les prestations sans stock (ex. dose preparee a la demande).
  final bool trackStock;
  final DateTime createdAt;

  double get margin => price - cost;
  double get marginRate => price == 0 ? 0 : (margin / price) * 100;
  bool get isLowStock => trackStock && stock <= minStock;
  bool get isOutOfStock => trackStock && stock <= 0;
  String get searchIndex => '$name $category ${barcode ?? ''}'.searchable;

  Product copyWith({
    int? id,
    String? name,
    String? category,
    double? price,
    double? cost,
    double? stock,
    double? minStock,
    String? unit,
    String? barcode,
    String? imagePath,
    int? colorValue,
    bool? isActive,
    bool? trackStock,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      price: price ?? this.price,
      cost: cost ?? this.cost,
      stock: stock ?? this.stock,
      minStock: minStock ?? this.minStock,
      unit: unit ?? this.unit,
      barcode: barcode ?? this.barcode,
      imagePath: imagePath ?? this.imagePath,
      colorValue: colorValue ?? this.colorValue,
      isActive: isActive ?? this.isActive,
      trackStock: trackStock ?? this.trackStock,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'name': name,
        'category': category,
        'price': price,
        'cost': cost,
        'stock': stock,
        'min_stock': minStock,
        'unit': unit,
        'barcode': barcode,
        'image_path': imagePath,
        'color_value': colorValue,
        'is_active': isActive ? 1 : 0,
        'track_stock': trackStock ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  factory Product.fromMap(Map<String, Object?> m) => Product(
        id: m['id'] as int?,
        name: m['name'] as String? ?? '',
        category: m['category'] as String? ?? 'Divers',
        price: (m['price'] as num? ?? 0).toDouble(),
        cost: (m['cost'] as num? ?? 0).toDouble(),
        stock: (m['stock'] as num? ?? 0).toDouble(),
        minStock: (m['min_stock'] as num? ?? 0).toDouble(),
        unit: m['unit'] as String? ?? 'piece',
        barcode: m['barcode'] as String?,
        imagePath: m['image_path'] as String?,
        colorValue: m['color_value'] as int? ?? 0xFF4C8DFF,
        isActive: (m['is_active'] as int? ?? 1) == 1,
        trackStock: (m['track_stock'] as int? ?? 1) == 1,
        createdAt:
            DateTime.tryParse(m['created_at'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Mouvement de stock (entree, sortie, ajustement, vente).
class StockMove {
  StockMove({
    this.id,
    required this.productId,
    required this.quantity,
    required this.reason,
    this.note,
    this.productName,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final int? id;
  final int productId;

  /// Positif pour une entree, negatif pour une sortie.
  final double quantity;
  final String reason;
  final String? note;
  final String? productName;
  final DateTime createdAt;

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'product_id': productId,
        'quantity': quantity,
        'reason': reason,
        'note': note,
        'created_at': createdAt.toIso8601String(),
      };

  factory StockMove.fromMap(Map<String, Object?> m) => StockMove(
        id: m['id'] as int?,
        productId: m['product_id'] as int? ?? 0,
        quantity: (m['quantity'] as num? ?? 0).toDouble(),
        reason: m['reason'] as String? ?? '',
        note: m['note'] as String?,
        productName: m['product_name'] as String?,
        createdAt:
            DateTime.tryParse(m['created_at'] as String? ?? '') ?? DateTime.now(),
      );
}
