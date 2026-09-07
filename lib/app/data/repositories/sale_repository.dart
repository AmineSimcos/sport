import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/utils/series.dart';
import '../../core/values/app_constants.dart';
import '../models/payment.dart';
import '../models/sale.dart';
import '../models/stats.dart';
import '../providers/database_provider.dart';

/// Tickets de caisse de la boutique.
class SaleRepository {
  Database get _db => DatabaseProvider.to.db;

  /// Enregistre un ticket : lignes, mouvements de stock et encaissement
  /// sont ecrits dans une transaction unique.
  Future<int> checkout(Sale sale) async {
    return _db.transaction<int>((Transaction txn) async {
      final int saleId = await txn.insert('sales', sale.toMap());

      for (final SaleItem item in sale.items) {
        await txn.insert('sale_items', item.copyWith(saleId: saleId).toMap());
        await txn.rawUpdate(
          'UPDATE products SET stock = stock - ? WHERE id = ? AND track_stock = 1',
          <Object?>[item.quantity, item.productId],
        );
        await txn.insert('stock_moves', <String, Object?>{
          'product_id': item.productId,
          'quantity': -item.quantity,
          'reason': 'Vente $saleId',
          'created_at': DateTime.now().toIso8601String(),
        });
      }

      await txn.insert(
        'payments',
        Payment(
          memberId: sale.memberId,
          saleId: saleId,
          amount: sale.total,
          method: sale.method,
          kind: PaymentKind.pos,
          label: 'Ticket ${sale.code}',
          staffId: sale.staffId,
          paidAt: sale.createdAt,
        ).toMap(),
      );
      return saleId;
    });
  }

  /// Prochain numero de ticket du jour (T-20260831-0007).
  Future<String> nextCode() async {
    final DateTime now = DateTime.now();
    final String day =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final List<Map<String, Object?>> r = await _db.rawQuery(
      "SELECT COUNT(*) AS c FROM sales WHERE code LIKE 'T-$day-%'",
    );
    final int n = (r.first['c'] as num? ?? 0).toInt() + 1;
    return 'T-$day-${n.toString().padLeft(4, '0')}';
  }

  Future<List<Sale>> history({
    DateTime? from,
    DateTime? to,
    int? memberId,
    int limit = 200,
  }) async {
    final List<String> where = <String>[];
    final List<Object?> args = <Object?>[];
    if (from != null) {
      where.add('s.created_at >= ?');
      args.add(from.toIso8601String());
    }
    if (to != null) {
      where.add('s.created_at <= ?');
      args.add(to.toIso8601String());
    }
    if (memberId != null) {
      where.add('s.member_id = ?');
      args.add(memberId);
    }
    final String clause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT s.*, m.first_name || ' ' || m.last_name AS member_name,
             st.name AS staff_name
      FROM sales s
      LEFT JOIN members m ON m.id = s.member_id
      LEFT JOIN staff st ON st.id = s.staff_id
      $clause ORDER BY s.created_at DESC LIMIT $limit
    ''', args);

    final List<Sale> out = <Sale>[];
    for (final Map<String, Object?> r in rows) {
      out.add(Sale.fromMap(r, items: await itemsOf(r['id'] as int)));
    }
    return out;
  }

  Future<List<SaleItem>> itemsOf(int saleId) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'sale_items',
      where: 'sale_id = ?',
      whereArgs: <Object?>[saleId],
    );
    return rows.map(SaleItem.fromMap).toList();
  }

  /// Annule un ticket et remet les articles en stock.
  Future<void> refund(Sale sale) async {
    await _db.transaction<void>((Transaction txn) async {
      for (final SaleItem item in sale.items) {
        await txn.rawUpdate(
          'UPDATE products SET stock = stock + ? WHERE id = ? AND track_stock = 1',
          <Object?>[item.quantity, item.productId],
        );
        await txn.insert('stock_moves', <String, Object?>{
          'product_id': item.productId,
          'quantity': item.quantity,
          'reason': 'Annulation ${sale.code}',
          'created_at': DateTime.now().toIso8601String(),
        });
      }
      await txn.delete('sales', where: 'id = ?', whereArgs: <Object?>[sale.id]);
    });
  }

  /// Chiffre d'affaires boutique jour par jour, avec la marge en secondaire.
  Future<List<TimePoint>> dailySeries(DateTime from, DateTime to) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT substr(created_at, 1, 10) AS d, SUM(total) AS t
      FROM sales WHERE created_at BETWEEN ? AND ?
      GROUP BY d ORDER BY d
    ''', <Object?>[from.toIso8601String(), to.toIso8601String()]);
    return Series.fillDays(from, to, <String, double>{
      for (final Map<String, Object?> r in rows)
        r['d'] as String: (r['t'] as num? ?? 0).toDouble(),
    });
  }

  /// Meilleures ventes sur la periode (quantite et chiffre d'affaires).
  Future<List<NamedValue>> topProducts(DateTime from, DateTime to,
      {int limit = 10}) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT i.name AS n, SUM(i.quantity) AS q, SUM(i.quantity * i.unit_price) AS ca
      FROM sale_items i JOIN sales s ON s.id = i.sale_id
      WHERE s.created_at BETWEEN ? AND ?
      GROUP BY i.product_id ORDER BY ca DESC LIMIT $limit
    ''', <Object?>[from.toIso8601String(), to.toIso8601String()]);
    return rows
        .map((Map<String, Object?> r) => NamedValue(
              r['n'] as String? ?? '',
              (r['ca'] as num? ?? 0).toDouble(),
              extra: (r['q'] as num? ?? 0).toDouble(),
            ))
        .toList();
  }

  /// Repartition du chiffre d'affaires boutique par categorie d'article.
  Future<List<NamedValue>> byCategory(DateTime from, DateTime to) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT COALESCE(p.category, 'Divers') AS c,
             SUM(i.quantity * i.unit_price) AS ca
      FROM sale_items i
      JOIN sales s ON s.id = i.sale_id
      LEFT JOIN products p ON p.id = i.product_id
      WHERE s.created_at BETWEEN ? AND ?
      GROUP BY c ORDER BY ca DESC
    ''', <Object?>[from.toIso8601String(), to.toIso8601String()]);
    return rows
        .map((Map<String, Object?> r) =>
            NamedValue(r['c'] as String? ?? '', (r['ca'] as num? ?? 0).toDouble()))
        .toList();
  }

  /// Marge brute degagee par la boutique sur la periode.
  Future<double> margin(DateTime from, DateTime to) async {
    final List<Map<String, Object?>> r = await _db.rawQuery('''
      SELECT SUM(i.quantity * (i.unit_price - i.unit_cost)) AS m
      FROM sale_items i JOIN sales s ON s.id = i.sale_id
      WHERE s.created_at BETWEEN ? AND ?
    ''', <Object?>[from.toIso8601String(), to.toIso8601String()]);
    return (r.first['m'] as num? ?? 0).toDouble();
  }

  Future<(int count, double total)> summary(DateTime from, DateTime to) async {
    final List<Map<String, Object?>> r = await _db.rawQuery(
      'SELECT COUNT(*) AS c, SUM(total) AS t FROM sales WHERE created_at BETWEEN ? AND ?',
      <Object?>[from.toIso8601String(), to.toIso8601String()],
    );
    return (
      (r.first['c'] as num? ?? 0).toInt(),
      (r.first['t'] as num? ?? 0).toDouble(),
    );
  }
}
