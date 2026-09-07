import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../providers/database_provider.dart';

/// Lecture / ecriture du magasin clef-valeur des reglages.
class SettingsRepository {
  Database get _db => DatabaseProvider.to.db;

  Future<Map<String, String>> all() async {
    final List<Map<String, Object?>> rows = await _db.query('settings');
    return <String, String>{
      for (final Map<String, Object?> r in rows)
        r['key'] as String: (r['value'] as String?) ?? '',
    };
  }

  Future<String?> get(String key) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'settings',
      where: 'key = ?',
      whereArgs: <Object?>[key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  Future<void> set(String key, String value) async {
    await _db.insert(
      'settings',
      <String, Object?>{'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> setAll(Map<String, String> values) async {
    final Batch b = _db.batch();
    values.forEach((String k, String v) {
      b.insert(
        'settings',
        <String, Object?>{'key': k, 'value': v},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
    await b.commit(noResult: true);
  }
}
