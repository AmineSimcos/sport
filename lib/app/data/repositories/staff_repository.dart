import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/staff.dart';
import '../providers/database_provider.dart';

/// Comptes utilisateurs du logiciel.
class StaffRepository {
  Database get _db => DatabaseProvider.to.db;

  static String hash(String password) =>
      sha256.convert(utf8.encode(password)).toString();

  Future<List<Staff>> all() async {
    final List<Map<String, Object?>> rows =
        await _db.query('staff', orderBy: 'name COLLATE NOCASE');
    return rows.map(Staff.fromMap).toList();
  }

  Future<Staff?> authenticate(String username, String password) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'staff',
      where: 'username = ? COLLATE NOCASE AND password_hash = ? AND is_active = 1',
      whereArgs: <Object?>[username.trim(), hash(password)],
      limit: 1,
    );
    return rows.isEmpty ? null : Staff.fromMap(rows.first);
  }

  Future<bool> usernameTaken(String username, {int? exceptId}) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'staff',
      where: 'username = ? COLLATE NOCASE${exceptId == null ? '' : ' AND id != ?'}',
      whereArgs: <Object?>[
        username.trim(),
        if (exceptId != null) exceptId,
      ],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<int> insert(Staff s) async => _db.insert('staff', s.toMap());

  Future<void> update(Staff s) async {
    await _db.update('staff', s.toMap(), where: 'id = ?', whereArgs: <Object?>[s.id]);
  }

  Future<void> delete(int id) async {
    await _db.delete('staff', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<void> changePassword(int id, String newPassword) async {
    await _db.update(
      'staff',
      <String, Object?>{'password_hash': hash(newPassword)},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }
}
