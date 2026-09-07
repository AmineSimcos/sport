import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/product.dart';
import '../providers/database_provider.dart';

/// Catalogue boutique et mouvements de stock.
class ProductRepository {
  Database get _db => DatabaseProvider.to.db;

  Future<List<Product>> all({bool onlyActive = false}) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'products',
      where: onlyActive ? 'is_active = 1' : null,
      orderBy: 'category, name COLLATE NOCASE',
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<Product?> byId(int id) async {
    final List<Map<String, Object?>> rows = await _db
        .query('products', where: 'id = ?', whereArgs: <Object?>[id], limit: 1);
    return rows.isEmpty ? null : Product.fromMap(rows.first);
  }

  Future<Product?> byBarcode(String code) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'products',
      where: 'barcode = ?',
      whereArgs: <Object?>[code.trim()],
      limit: 1,
    );
    return rows.isEmpty ? null : Product.fromMap(rows.first);
  }

  Future<int> insert(Product p) async => _db.insert('products', p.toMap());

  Future<void> update(Product p) async {
    await _db.update('products', p.toMap(),
        where: 'id = ?', whereArgs: <Object?>[p.id]);
  }

  Future<void> delete(int id) async {
    await _db.delete('products', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<List<Product>> lowStock() async {
    final List<Map<String, Object?>> rows = await _db.query(
      'products',
      where: 'is_active = 1 AND track_stock = 1 AND stock <= min_stock',
      orderBy: 'stock ASC',
    );
    return rows.map(Product.fromMap).toList();
  }

  /// Applique un mouvement de stock et journalise l'operation.
  Future<void> adjustStock(
    int productId,
    double delta, {
    required String reason,
    String? note,
    DatabaseExecutor? executor,
  }) async {
    final DatabaseExecutor ex = executor ?? _db;
    await ex.rawUpdate(
      'UPDATE products SET stock = stock + ? WHERE id = ? AND track_stock = 1',
      <Object?>[delta, productId],
    );
    await ex.insert(
      'stock_moves',
      StockMove(productId: productId, quantity: delta, reason: reason, note: note)
          .toMap(),
    );
  }

  Future<List<StockMove>> moves({int? productId, int limit = 200}) async {
    final String where = productId == null ? '' : 'WHERE s.product_id = $productId';
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT s.*, p.name AS product_name
      FROM stock_moves s LEFT JOIN products p ON p.id = s.product_id
      $where ORDER BY s.created_at DESC LIMIT $limit
    ''');
    return rows.map(StockMove.fromMap).toList();
  }

  /// Valeur du stock au prix d'achat et au prix de vente.
  Future<(double cost, double retail)> stockValue() async {
    final List<Map<String, Object?>> r = await _db.rawQuery(
      'SELECT SUM(stock * cost) AS c, SUM(stock * price) AS p FROM products WHERE track_stock = 1',
    );
    return (
      (r.first['c'] as num? ?? 0).toDouble(),
      (r.first['p'] as num? ?? 0).toDouble(),
    );
  }
}
