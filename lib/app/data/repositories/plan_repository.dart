import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/plan.dart';
import '../providers/database_provider.dart';

/// Acces aux formules d'abonnement.
class PlanRepository {
  Database get _db => DatabaseProvider.to.db;

  Future<List<Plan>> all({bool onlyActive = false}) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'plans',
      where: onlyActive ? 'is_active = 1' : null,
      orderBy: 'type, price',
    );
    return rows.map(Plan.fromMap).toList();
  }

  Future<Plan?> byId(int id) async {
    final List<Map<String, Object?>> rows = await _db
        .query('plans', where: 'id = ?', whereArgs: <Object?>[id], limit: 1);
    return rows.isEmpty ? null : Plan.fromMap(rows.first);
  }

  Future<int> insert(Plan p) async => _db.insert('plans', p.toMap());

  Future<void> update(Plan p) async {
    await _db
        .update('plans', p.toMap(), where: 'id = ?', whereArgs: <Object?>[p.id]);
  }

  Future<void> delete(int id) async {
    await _db.delete('plans', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  /// Nombre d'abonnements vendus par formule, pour l'ecran des formules.
  Future<Map<int, int>> salesCount() async {
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      'SELECT plan_id, COUNT(*) AS c FROM subscriptions WHERE plan_id IS NOT NULL GROUP BY plan_id',
    );
    return <int, int>{
      for (final Map<String, Object?> r in rows)
        r['plan_id'] as int: (r['c'] as num).toInt(),
    };
  }
}
