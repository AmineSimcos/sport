import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/utils/series.dart';
import '../../core/values/app_constants.dart';
import '../models/payment.dart';
import '../models/stats.dart';
import '../providers/database_provider.dart';

/// Encaissements et depenses.
class FinanceRepository {
  Database get _db => DatabaseProvider.to.db;

  // ── Encaissements ─────────────────────────────────────────────────────

  Future<List<Payment>> payments({
    DateTime? from,
    DateTime? to,
    int? memberId,
    PaymentKind? kind,
    int limit = 300,
  }) async {
    final List<String> where = <String>[];
    final List<Object?> args = <Object?>[];
    if (from != null) {
      where.add('p.paid_at >= ?');
      args.add(from.toIso8601String());
    }
    if (to != null) {
      where.add('p.paid_at <= ?');
      args.add(to.toIso8601String());
    }
    if (memberId != null) {
      where.add('p.member_id = ?');
      args.add(memberId);
    }
    if (kind != null) {
      where.add('p.kind = ?');
      args.add(kind.name);
    }
    final String clause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT p.*, m.first_name || ' ' || m.last_name AS member_name
      FROM payments p LEFT JOIN members m ON m.id = p.member_id
      $clause ORDER BY p.paid_at DESC LIMIT $limit
    ''', args);
    return rows.map(Payment.fromMap).toList();
  }

  Future<int> addPayment(Payment p) async => _db.insert('payments', p.toMap());

  Future<void> deletePayment(int id) async {
    await _db.delete('payments', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<double> revenueBetween(DateTime from, DateTime to,
      {PaymentKind? kind}) async {
    final String extra = kind == null ? '' : "AND kind = '${kind.name}'";
    final List<Map<String, Object?>> r = await _db.rawQuery(
      'SELECT SUM(amount) AS s FROM payments WHERE paid_at BETWEEN ? AND ? $extra',
      <Object?>[from.toIso8601String(), to.toIso8601String()],
    );
    return (r.first['s'] as num? ?? 0).toDouble();
  }

  /// Recettes jour par jour ; la valeur secondaire porte les depenses.
  Future<List<TimePoint>> dailyRevenue(DateTime from, DateTime to) async {
    final List<Map<String, Object?>> inc = await _db.rawQuery('''
      SELECT substr(paid_at, 1, 10) AS d, SUM(amount) AS s
      FROM payments WHERE paid_at BETWEEN ? AND ? GROUP BY d ORDER BY d
    ''', <Object?>[from.toIso8601String(), to.toIso8601String()]);
    final List<Map<String, Object?>> exp = await _db.rawQuery('''
      SELECT substr(spent_at, 1, 10) AS d, SUM(amount) AS s
      FROM expenses WHERE spent_at BETWEEN ? AND ? GROUP BY d ORDER BY d
    ''', <Object?>[from.toIso8601String(), to.toIso8601String()]);

    return Series.fillDays(
      from,
      to,
      <String, double>{
        for (final Map<String, Object?> r in inc)
          r['d'] as String: (r['s'] as num? ?? 0).toDouble(),
      },
      <String, double>{
        for (final Map<String, Object?> r in exp)
          r['d'] as String: (r['s'] as num? ?? 0).toDouble(),
      },
    );
  }

  Future<List<NamedValue>> revenueByKind(DateTime from, DateTime to) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT kind, SUM(amount) AS s FROM payments
      WHERE paid_at BETWEEN ? AND ? GROUP BY kind ORDER BY s DESC
    ''', <Object?>[from.toIso8601String(), to.toIso8601String()]);
    return rows
        .map((Map<String, Object?> r) => NamedValue(
              PaymentKind.fromName(r['kind'] as String?).label,
              (r['s'] as num? ?? 0).toDouble(),
            ))
        .toList();
  }

  Future<List<NamedValue>> revenueByMethod(DateTime from, DateTime to) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT method, SUM(amount) AS s FROM payments
      WHERE paid_at BETWEEN ? AND ? GROUP BY method ORDER BY s DESC
    ''', <Object?>[from.toIso8601String(), to.toIso8601String()]);
    return rows
        .map((Map<String, Object?> r) => NamedValue(
              PaymentMethod.fromName(r['method'] as String?).label,
              (r['s'] as num? ?? 0).toDouble(),
            ))
        .toList();
  }

  // ── Depenses ──────────────────────────────────────────────────────────

  Future<List<Expense>> expenses({
    DateTime? from,
    DateTime? to,
    int limit = 300,
  }) async {
    final List<String> where = <String>[];
    final List<Object?> args = <Object?>[];
    if (from != null) {
      where.add('spent_at >= ?');
      args.add(from.toIso8601String());
    }
    if (to != null) {
      where.add('spent_at <= ?');
      args.add(to.toIso8601String());
    }
    final List<Map<String, Object?>> rows = await _db.query(
      'expenses',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args,
      orderBy: 'spent_at DESC',
      limit: limit,
    );
    return rows.map(Expense.fromMap).toList();
  }

  Future<int> addExpense(Expense e) async => _db.insert('expenses', e.toMap());

  Future<void> updateExpense(Expense e) async {
    await _db.update('expenses', e.toMap(),
        where: 'id = ?', whereArgs: <Object?>[e.id]);
  }

  Future<void> deleteExpense(int id) async {
    await _db.delete('expenses', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<double> expensesBetween(DateTime from, DateTime to) async {
    final List<Map<String, Object?>> r = await _db.rawQuery(
      'SELECT SUM(amount) AS s FROM expenses WHERE spent_at BETWEEN ? AND ?',
      <Object?>[from.toIso8601String(), to.toIso8601String()],
    );
    return (r.first['s'] as num? ?? 0).toDouble();
  }

  Future<List<NamedValue>> expensesByCategory(DateTime from, DateTime to) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT category, SUM(amount) AS s FROM expenses
      WHERE spent_at BETWEEN ? AND ? GROUP BY category ORDER BY s DESC
    ''', <Object?>[from.toIso8601String(), to.toIso8601String()]);
    return rows
        .map((Map<String, Object?> r) => NamedValue(
            r['category'] as String? ?? 'Autre',
            (r['s'] as num? ?? 0).toDouble()))
        .toList();
  }

  /// Total des soldes restant dus sur les abonnements.
  Future<double> outstandingBalance() async {
    final List<Map<String, Object?>> r = await _db.rawQuery(
      "SELECT SUM(price - amount_paid) AS s FROM subscriptions "
      "WHERE status != 'cancelled' AND amount_paid < price",
    );
    return (r.first['s'] as num? ?? 0).toDouble();
  }
}
