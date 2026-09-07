import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/utils/extensions.dart';
import '../models/member.dart';
import '../models/member_view.dart';
import '../models/subscription.dart';
import '../providers/database_provider.dart';

/// Acces aux adherents et a leur abonnement courant.
class MemberRepository {
  Database get _db => DatabaseProvider.to.db;

  Future<List<Member>> all({bool onlyActive = false}) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'members',
      where: onlyActive ? 'is_active = 1' : null,
      orderBy: 'last_name COLLATE NOCASE, first_name COLLATE NOCASE',
    );
    return rows.map(Member.fromMap).toList();
  }

  Future<Member?> byId(int id) async {
    final List<Map<String, Object?>> rows = await _db
        .query('members', where: 'id = ?', whereArgs: <Object?>[id], limit: 1);
    return rows.isEmpty ? null : Member.fromMap(rows.first);
  }

  Future<Member?> byCode(String code) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'members',
      where: 'code = ? COLLATE NOCASE',
      whereArgs: <Object?>[code.trim()],
      limit: 1,
    );
    return rows.isEmpty ? null : Member.fromMap(rows.first);
  }

  /// Membres possedant un gabarit facial, utilises pour la reconnaissance.
  Future<List<Member>> withFaceTemplates() async {
    final List<Map<String, Object?>> rows = await _db.query(
      'members',
      where: "face_embedding IS NOT NULL AND face_embedding != '' AND is_active = 1",
    );
    return rows.map(Member.fromMap).toList();
  }

  Future<int> insert(Member m) async => _db.insert('members', m.toMap());

  Future<void> update(Member m) async {
    await _db.update('members', m.toMap(),
        where: 'id = ?', whereArgs: <Object?>[m.id]);
  }

  Future<void> delete(int id) async {
    await _db.delete('members', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<void> setActive(int id, bool active) async {
    await _db.update('members', <String, Object?>{'is_active': active ? 1 : 0},
        where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<void> saveFace(int memberId, List<double>? embedding) async {
    await _db.update(
      'members',
      <String, Object?>{
        'face_embedding': embedding == null ? null : jsonEncode(embedding),
      },
      where: 'id = ?',
      whereArgs: <Object?>[memberId],
    );
  }

  /// Genere le prochain code adherent (IC-000001, IC-000002...).
  Future<String> nextCode() async {
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      "SELECT code FROM members WHERE code LIKE 'IC-%' ORDER BY id DESC LIMIT 1",
    );
    int next = 1;
    if (rows.isNotEmpty) {
      final String last = rows.first['code'] as String? ?? '';
      next = (int.tryParse(last.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0) + 1;
    }
    return 'IC-${next.toString().padLeft(6, '0')}';
  }

  /// Charge les membres accompagnes de leur abonnement le plus pertinent.
  ///
  /// L'abonnement retenu est le dernier cree parmi ceux encore utilisables ;
  /// a defaut, le dernier cree tout court, afin d'afficher « expire depuis ».
  Future<List<MemberView>> views({String? query}) async {
    final List<Member> members = await all();
    final Map<int, Subscription> current = await _currentSubscriptions();
    final Map<int, _MemberAgg> aggs = await _aggregates();

    Iterable<MemberView> out = members.map((Member m) {
      final _MemberAgg? a = aggs[m.id];
      return MemberView(
        member: m,
        subscription: current[m.id],
        lastCheckIn: a?.lastCheckIn,
        totalCheckIns: a?.checkIns ?? 0,
        totalSpent: a?.spent ?? 0,
      );
    });

    final String q = (query ?? '').trim().searchable;
    if (q.isNotEmpty) {
      out = out.where((MemberView v) => v.member.searchIndex.contains(q));
    }
    return out.toList();
  }

  Future<MemberView?> view(int memberId) async {
    final Member? m = await byId(memberId);
    if (m == null) return null;
    final Map<int, Subscription> current =
        await _currentSubscriptions(memberId: memberId);
    final Map<int, _MemberAgg> aggs = await _aggregates(memberId: memberId);
    final _MemberAgg? a = aggs[memberId];
    return MemberView(
      member: m,
      subscription: current[memberId],
      lastCheckIn: a?.lastCheckIn,
      totalCheckIns: a?.checkIns ?? 0,
      totalSpent: a?.spent ?? 0,
    );
  }

  Future<Map<int, Subscription>> _currentSubscriptions({int? memberId}) async {
    final String filter = memberId == null ? '' : 'WHERE member_id = $memberId';
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT * FROM subscriptions $filter
      ORDER BY member_id, created_at DESC, id DESC
    ''');

    final Map<int, Subscription> best = <int, Subscription>{};
    final Map<int, Subscription> fallback = <int, Subscription>{};
    for (final Map<String, Object?> r in rows) {
      final Subscription s = Subscription.fromMap(r);
      fallback.putIfAbsent(s.memberId, () => s);
      if (s.isUsable) best.putIfAbsent(s.memberId, () => s);
    }
    for (final MapEntry<int, Subscription> e in fallback.entries) {
      best.putIfAbsent(e.key, () => e.value);
    }
    return best;
  }

  Future<Map<int, _MemberAgg>> _aggregates({int? memberId}) async {
    final String f = memberId == null ? '' : 'WHERE member_id = $memberId';
    final List<Map<String, Object?>> att = await _db.rawQuery('''
      SELECT member_id, COUNT(*) AS c, MAX(check_in_at) AS last
      FROM attendances $f GROUP BY member_id
    ''');
    final List<Map<String, Object?>> pay = await _db.rawQuery('''
      SELECT member_id, SUM(amount) AS s
      FROM payments ${memberId == null ? 'WHERE member_id IS NOT NULL' : '$f AND member_id IS NOT NULL'}
      GROUP BY member_id
    ''');

    final Map<int, _MemberAgg> out = <int, _MemberAgg>{};
    for (final Map<String, Object?> r in att) {
      final int id = r['member_id'] as int;
      out[id] = _MemberAgg(
        checkIns: (r['c'] as num? ?? 0).toInt(),
        lastCheckIn: DateTime.tryParse(r['last'] as String? ?? ''),
        spent: 0,
      );
    }
    for (final Map<String, Object?> r in pay) {
      final int id = r['member_id'] as int;
      final _MemberAgg prev =
          out[id] ?? const _MemberAgg(checkIns: 0, lastCheckIn: null, spent: 0);
      out[id] = _MemberAgg(
        checkIns: prev.checkIns,
        lastCheckIn: prev.lastCheckIn,
        spent: (r['s'] as num? ?? 0).toDouble(),
      );
    }
    return out;
  }
}

class _MemberAgg {
  const _MemberAgg({
    required this.checkIns,
    required this.lastCheckIn,
    required this.spent,
  });
  final int checkIns;
  final DateTime? lastCheckIn;
  final double spent;
}
