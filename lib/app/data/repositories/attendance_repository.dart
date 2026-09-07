import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/utils/extensions.dart';
import '../../core/utils/series.dart';
import '../../core/values/app_constants.dart';
import '../models/attendance.dart';
import '../models/check_in_result.dart';
import '../models/member.dart';
import '../models/stats.dart';
import '../models/subscription.dart';
import '../providers/database_provider.dart';
import 'member_repository.dart';
import 'subscription_repository.dart';

/// Pointages d'entree : enregistrement, historique et series.
class AttendanceRepository {
  AttendanceRepository(this._members, this._subs);

  final MemberRepository _members;
  final SubscriptionRepository _subs;

  Database get _db => DatabaseProvider.to.db;

  /// Applique toutes les regles d'acces puis enregistre le pointage.
  ///
  /// [cooldownMinutes] evite les doublons quand un membre repasse devant la
  /// camera quelques secondes apres son entree.
  Future<CheckInResult> checkIn(
    Member member, {
    CheckInMethod method = CheckInMethod.manual,
    double? confidence,
    int cooldownMinutes = 120,
    bool force = false,
  }) async {
    if (!member.isActive) {
      return CheckInResult.failure(CheckInOutcome.inactiveMember,
          member: member);
    }

    final Subscription? sub = await _subs.activeFor(member.id!);
    if (sub == null) {
      final List<Subscription> history = await _subs.forMember(member.id!);
      if (history.isEmpty) {
        return CheckInResult.failure(CheckInOutcome.noSubscription,
            member: member);
      }
      final Subscription last = history.first;
      if (last.status == SubscriptionStatus.frozen) {
        return CheckInResult(
          outcome: CheckInOutcome.frozen,
          member: member,
          subscription: last,
        );
      }
      if (last.planType == PlanType.sessions && last.sessionsLeft <= 0) {
        return CheckInResult(
          outcome: CheckInOutcome.noSessionsLeft,
          member: member,
          subscription: last,
        );
      }
      return CheckInResult(
        outcome: CheckInOutcome.expired,
        member: member,
        subscription: last,
      );
    }

    if (!force) {
      final DateTime since =
          DateTime.now().subtract(Duration(minutes: cooldownMinutes));
      final List<Map<String, Object?>> recent = await _db.query(
        'attendances',
        where: 'member_id = ? AND check_in_at >= ?',
        whereArgs: <Object?>[member.id, since.toIso8601String()],
        limit: 1,
      );
      if (recent.isNotEmpty) {
        return CheckInResult(
          outcome: CheckInOutcome.alreadyCheckedIn,
          member: member,
          subscription: sub,
          method: method,
          confidence: confidence,
          at: DateTime.tryParse(recent.first['check_in_at'] as String? ?? ''),
        );
      }
    }

    final DateTime now = DateTime.now();
    await _db.transaction<void>((Transaction txn) async {
      await txn.insert(
        'attendances',
        Attendance(
          memberId: member.id!,
          subscriptionId: sub.id,
          checkInAt: now,
          method: method,
          confidence: confidence,
        ).toMap(),
      );
      // Les carnets et les tickets a la journee consomment une unite.
      if (sub.planType == PlanType.sessions || sub.planType == PlanType.dayPass) {
        await _subs.consumeSession(sub.id!, txn: txn);
      }
    });

    final Subscription updated = sub.planType == PlanType.duration
        ? sub
        : sub.copyWith(sessionsUsed: sub.sessionsUsed + 1);

    return CheckInResult(
      outcome: CheckInOutcome.granted,
      member: member,
      subscription: updated,
      method: method,
      confidence: confidence,
      at: now,
    );
  }

  /// Pointage a partir du contenu d'un QR code ou d'un code adherent saisi.
  Future<CheckInResult> checkInByCode(
    String rawCode, {
    int cooldownMinutes = 120,
  }) async {
    final String code = _normalizeCode(rawCode);
    if (code.isEmpty) {
      return const CheckInResult.failure(CheckInOutcome.unknownCode);
    }
    final Member? m = await _members.byCode(code);
    if (m == null) {
      return const CheckInResult.failure(CheckInOutcome.unknownCode);
    }
    return checkIn(m,
        method: CheckInMethod.qr, cooldownMinutes: cooldownMinutes);
  }

  /// Les douchettes USB ajoutent souvent un prefixe ou un retour chariot ;
  /// le QR genere par l'application encode « IRONCORE:IC-000123 ».
  String _normalizeCode(String raw) {
    String s = raw.trim().replaceAll(RegExp(r'[\r\n]'), '');
    if (s.toUpperCase().startsWith('IRONCORE:')) s = s.substring(9);
    return s.trim();
  }

  Future<void> deleteAttendance(int id) async {
    await _db.delete('attendances', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  /// Historique enrichi du nom du membre.
  Future<List<Attendance>> history({
    DateTime? from,
    DateTime? to,
    int? memberId,
    int limit = 300,
  }) async {
    final List<String> where = <String>[];
    final List<Object?> args = <Object?>[];
    if (from != null) {
      where.add('a.check_in_at >= ?');
      args.add(from.toIso8601String());
    }
    if (to != null) {
      where.add('a.check_in_at <= ?');
      args.add(to.toIso8601String());
    }
    if (memberId != null) {
      where.add('a.member_id = ?');
      args.add(memberId);
    }
    final String clause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT a.*, m.first_name || ' ' || m.last_name AS member_name,
             m.code AS member_code
      FROM attendances a
      JOIN members m ON m.id = a.member_id
      $clause
      ORDER BY a.check_in_at DESC
      LIMIT $limit
    ''', args);
    return rows.map(Attendance.fromMap).toList();
  }

  Future<List<Attendance>> today() => history(
        from: DateTime.now().startOfDay,
        to: DateTime.now().endOfDay,
      );

  Future<int> countBetween(DateTime from, DateTime to) async {
    final List<Map<String, Object?>> r = await _db.rawQuery(
      'SELECT COUNT(*) AS c FROM attendances WHERE check_in_at BETWEEN ? AND ?',
      <Object?>[from.toIso8601String(), to.toIso8601String()],
    );
    return (r.first['c'] as num? ?? 0).toInt();
  }

  /// Nombre de membres distincts pointes dans les [hours] dernieres heures.
  Future<int> presentWithin(int hours) async {
    final DateTime since = DateTime.now().subtract(Duration(hours: hours));
    final List<Map<String, Object?>> r = await _db.rawQuery(
      'SELECT COUNT(DISTINCT member_id) AS c FROM attendances WHERE check_in_at >= ?',
      <Object?>[since.toIso8601String()],
    );
    return (r.first['c'] as num? ?? 0).toInt();
  }

  /// Serie journaliere du nombre d'entrees.
  Future<List<TimePoint>> dailySeries(DateTime from, DateTime to) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT substr(check_in_at, 1, 10) AS d, COUNT(*) AS c
      FROM attendances WHERE check_in_at BETWEEN ? AND ?
      GROUP BY d ORDER BY d
    ''', <Object?>[from.toIso8601String(), to.toIso8601String()]);

    final Map<String, double> byDay = <String, double>{
      for (final Map<String, Object?> r in rows)
        r['d'] as String: (r['c'] as num).toDouble(),
    };
    return Series.fillDays(from, to, byDay);
  }

  /// Repartition horaire des entrees (0h a 23h).
  Future<List<NamedValue>> hourHistogram(DateTime from, DateTime to) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT substr(check_in_at, 12, 2) AS h, COUNT(*) AS c
      FROM attendances WHERE check_in_at BETWEEN ? AND ?
      GROUP BY h ORDER BY h
    ''', <Object?>[from.toIso8601String(), to.toIso8601String()]);
    final Map<int, double> byHour = <int, double>{
      for (final Map<String, Object?> r in rows)
        int.tryParse(r['h'] as String? ?? '') ?? 0: (r['c'] as num).toDouble(),
    };
    return List<NamedValue>.generate(
      24,
      (int h) => NamedValue('${h.toString().padLeft(2, '0')}h', byHour[h] ?? 0),
    );
  }

  /// Repartition par jour de semaine (lundi -> dimanche).
  Future<List<NamedValue>> weekdayHistogram(DateTime from, DateTime to) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT check_in_at FROM attendances WHERE check_in_at BETWEEN ? AND ?
    ''', <Object?>[from.toIso8601String(), to.toIso8601String()]);
    final List<double> counts = List<double>.filled(7, 0);
    for (final Map<String, Object?> r in rows) {
      final DateTime? d = DateTime.tryParse(r['check_in_at'] as String? ?? '');
      if (d != null) counts[d.weekday - 1] += 1;
    }
    const List<String> labels = <String>[
      'Lun',
      'Mar',
      'Mer',
      'Jeu',
      'Ven',
      'Sam',
      'Dim',
    ];
    return List<NamedValue>.generate(
      7,
      (int i) => NamedValue(labels[i], counts[i]),
    );
  }

  /// Classement des membres les plus assidus.
  Future<List<NamedValue>> topMembers(DateTime from, DateTime to,
      {int limit = 10}) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT m.id AS mid, m.first_name || ' ' || m.last_name AS n, COUNT(*) AS c
      FROM attendances a JOIN members m ON m.id = a.member_id
      WHERE a.check_in_at BETWEEN ? AND ?
      GROUP BY a.member_id ORDER BY c DESC LIMIT $limit
    ''', <Object?>[from.toIso8601String(), to.toIso8601String()]);
    return rows
        .map((Map<String, Object?> r) => NamedValue(
              r['n'] as String? ?? '',
              (r['c'] as num).toDouble(),
              id: r['mid'] as int?,
            ))
        .toList();
  }
}
