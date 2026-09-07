import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/utils/extensions.dart';
import '../../core/utils/series.dart';
import '../../core/values/app_constants.dart';
import '../models/stats.dart';
import '../providers/database_provider.dart';
import 'attendance_repository.dart';
import 'finance_repository.dart';
import 'sale_repository.dart';

/// Agregation de tous les indicateurs affiches par le tableau de bord et
/// l'ecran de statistiques.
class StatsRepository {
  StatsRepository(this._attendance, this._finance, this._sales);

  final AttendanceRepository _attendance;
  final FinanceRepository _finance;
  final SaleRepository _sales;

  Database get _db => DatabaseProvider.to.db;

  Future<DashboardStats> dashboard({int expiryAlertDays = 7}) async {
    final DateTime now = DateTime.now();
    final DateTime todayStart = now.startOfDay;
    final DateTime todayEnd = now.endOfDay;
    final DateTime yStart = todayStart.subtract(const Duration(days: 1));
    final DateTime monthStart = now.startOfMonth;
    final DateTime prevMonthStart = DateTime(now.year, now.month - 1);
    final DateTime prevMonthEnd = monthStart.subtract(const Duration(seconds: 1));

    final int membersTotal = await _count('SELECT COUNT(*) AS c FROM members');
    final int membersActive = await _count('''
      SELECT COUNT(DISTINCT s.member_id) AS c FROM subscriptions s
      WHERE s.status = 'active'
        AND ((s.plan_type = 'duration' AND s.end_date >= ?)
          OR (s.plan_type IN ('sessions','dayPass') AND s.sessions_used < s.sessions_total))
    ''', <Object?>[todayStart.toIso8601String()]);

    final int newThisMonth = await _count(
      'SELECT COUNT(*) AS c FROM members WHERE created_at >= ?',
      <Object?>[monthStart.toIso8601String()],
    );

    final DateTime alertLimit =
        todayStart.add(Duration(days: expiryAlertDays)).endOfDay;
    final int expiringSoon = await _count('''
      SELECT COUNT(*) AS c FROM subscriptions
      WHERE status = 'active' AND plan_type = 'duration'
        AND end_date BETWEEN ? AND ?
    ''', <Object?>[todayStart.toIso8601String(), alertLimit.toIso8601String()]);

    final int expired = await _count('''
      SELECT COUNT(*) AS c FROM subscriptions
      WHERE status = 'active' AND plan_type = 'duration' AND end_date < ?
    ''', <Object?>[todayStart.toIso8601String()]);

    final int checkInsToday =
        await _attendance.countBetween(todayStart, todayEnd);
    final int checkInsYesterday = await _attendance.countBetween(
      yStart,
      yStart.endOfDay,
    );
    final int presentNow = await _attendance.presentWithin(3);

    final double revenueToday =
        await _finance.revenueBetween(todayStart, todayEnd);
    final double revenueMonth = await _finance.revenueBetween(monthStart, todayEnd);
    final double revenuePrev =
        await _finance.revenueBetween(prevMonthStart, prevMonthEnd);
    final double revSubs = await _finance.revenueBetween(monthStart, todayEnd,
        kind: PaymentKind.subscription);
    final double revShop = await _finance.revenueBetween(monthStart, todayEnd,
        kind: PaymentKind.pos);
    final double expensesMonth =
        await _finance.expensesBetween(monthStart, todayEnd);
    final double unpaid = await _finance.outstandingBalance();

    final int lowStock = await _count(
      'SELECT COUNT(*) AS c FROM products WHERE is_active = 1 AND track_stock = 1 AND stock <= min_stock',
    );

    final DateTime weekStart = todayStart.subtract(const Duration(days: 6));
    final List<TimePoint> week =
        await _attendance.dailySeries(weekStart, todayEnd);
    final List<TimePoint> revenue30 = await _finance.dailyRevenue(
      todayStart.subtract(const Duration(days: 29)),
      todayEnd,
    );
    final List<NamedValue> hours =
        await _attendance.hourHistogram(todayStart, todayEnd);

    return DashboardStats(
      membersTotal: membersTotal,
      membersActive: membersActive,
      membersNewThisMonth: newThisMonth,
      expiringSoon: expiringSoon,
      expired: expired,
      checkInsToday: checkInsToday,
      checkInsYesterday: checkInsYesterday,
      presentNow: presentNow,
      revenueToday: revenueToday,
      revenueMonth: revenueMonth,
      revenuePrevMonth: revenuePrev,
      revenueSubscriptionsMonth: revSubs,
      revenueShopMonth: revShop,
      expensesMonth: expensesMonth,
      unpaidBalance: unpaid,
      lowStockCount: lowStock,
      attendanceWeek: week,
      revenue30d: revenue30,
      hourlyToday: hours
          .map((NamedValue v) => TimePoint(
                DateTime(now.year, now.month, now.day,
                    int.tryParse(v.name.replaceAll('h', '')) ?? 0),
                v.value,
              ))
          .toList(),
    );
  }

  /// Rapport complet sur une periode arbitraire.
  Future<AnalyticsReport> report(DateTime from, DateTime to) async {
    final DateTime f = from.startOfDay;
    final DateTime t = to.endOfDay;

    final List<TimePoint> revenueSeries = await _finance.dailyRevenue(f, t);
    final List<TimePoint> attendanceSeries = await _attendance.dailySeries(f, t);
    final List<TimePoint> newMembersSeries = await _newMembersSeries(f, t);

    final double totalRevenue = await _finance.revenueBetween(f, t);
    final double totalExpenses = await _finance.expensesBetween(f, t);
    final double shopMargin = await _sales.margin(f, t);
    final (int salesCount, double salesTotal) = await _sales.summary(f, t);
    final int totalCheckIns = await _attendance.countBetween(f, t);

    final int newMembers = await _count(
      'SELECT COUNT(*) AS c FROM members WHERE created_at BETWEEN ? AND ?',
      <Object?>[f.toIso8601String(), t.toIso8601String()],
    );
    final int churned = await _count('''
      SELECT COUNT(*) AS c FROM subscriptions
      WHERE plan_type = 'duration' AND end_date BETWEEN ? AND ?
        AND member_id NOT IN (
          SELECT member_id FROM subscriptions WHERE start_date > ?
        )
    ''', <Object?>[f.toIso8601String(), t.toIso8601String(), f.toIso8601String()]);

    final int distinctVisitors = await _count(
      'SELECT COUNT(DISTINCT member_id) AS c FROM attendances WHERE check_in_at BETWEEN ? AND ?',
      <Object?>[f.toIso8601String(), t.toIso8601String()],
    );

    return AnalyticsReport(
      revenueSeries: revenueSeries,
      attendanceSeries: attendanceSeries,
      newMembersSeries: newMembersSeries,
      revenueByKind: await _finance.revenueByKind(f, t),
      revenueByMethod: await _finance.revenueByMethod(f, t),
      topProducts: await _sales.topProducts(f, t),
      topCategories: await _sales.byCategory(f, t),
      planDistribution: await _planDistribution(f, t),
      disciplineDistribution: await _disciplineDistribution(),
      genderDistribution: await _genderDistribution(),
      ageDistribution: await _ageDistribution(),
      hourHistogram: await _attendance.hourHistogram(f, t),
      weekdayHistogram: await _attendance.weekdayHistogram(f, t),
      topMembers: await _attendance.topMembers(f, t),
      expensesByCategory: await _finance.expensesByCategory(f, t),
      totalRevenue: totalRevenue,
      totalExpenses: totalExpenses,
      totalMargin: shopMargin,
      totalCheckIns: totalCheckIns,
      newMembers: newMembers,
      churned: churned,
      avgTicket: salesCount == 0 ? 0 : salesTotal / salesCount,
      avgVisitsPerMember:
          distinctVisitors == 0 ? 0 : totalCheckIns / distinctVisitors,
    );
  }

  Future<List<TimePoint>> _newMembersSeries(DateTime f, DateTime t) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT substr(created_at, 1, 10) AS d, COUNT(*) AS c
      FROM members WHERE created_at BETWEEN ? AND ? GROUP BY d ORDER BY d
    ''', <Object?>[f.toIso8601String(), t.toIso8601String()]);
    return Series.fillDays(f, t, <String, double>{
      for (final Map<String, Object?> r in rows)
        r['d'] as String: (r['c'] as num).toDouble(),
    });
  }

  Future<List<NamedValue>> _planDistribution(DateTime f, DateTime t) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT plan_name AS n, COUNT(*) AS c, SUM(price) AS ca
      FROM subscriptions WHERE created_at BETWEEN ? AND ?
      GROUP BY plan_name ORDER BY ca DESC
    ''', <Object?>[f.toIso8601String(), t.toIso8601String()]);
    return rows
        .map((Map<String, Object?> r) => NamedValue(
              r['n'] as String? ?? '',
              (r['ca'] as num? ?? 0).toDouble(),
              extra: (r['c'] as num? ?? 0).toDouble(),
            ))
        .toList();
  }

  Future<List<NamedValue>> _disciplineDistribution() async {
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT COALESCE(NULLIF(discipline, ''), 'Non precise') AS d, COUNT(*) AS c
      FROM members WHERE is_active = 1 GROUP BY d ORDER BY c DESC
    ''');
    return rows
        .map((Map<String, Object?> r) =>
            NamedValue(r['d'] as String? ?? '', (r['c'] as num).toDouble()))
        .toList();
  }

  Future<List<NamedValue>> _genderDistribution() async {
    final List<Map<String, Object?>> rows = await _db.rawQuery('''
      SELECT gender AS g, COUNT(*) AS c FROM members
      WHERE is_active = 1 GROUP BY g
    ''');
    return rows
        .map((Map<String, Object?> r) => NamedValue(
              (r['g'] as String? ?? 'H') == 'F' ? 'Femmes' : 'Hommes',
              (r['c'] as num).toDouble(),
            ))
        .toList();
  }

  Future<List<NamedValue>> _ageDistribution() async {
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      "SELECT birth_date FROM members WHERE is_active = 1 AND birth_date IS NOT NULL",
    );
    const List<String> buckets = <String>[
      '< 18',
      '18-25',
      '26-35',
      '36-45',
      '46-55',
      '> 55',
    ];
    final List<double> counts = List<double>.filled(buckets.length, 0);
    final DateTime now = DateTime.now();
    for (final Map<String, Object?> r in rows) {
      final DateTime? b = DateTime.tryParse(r['birth_date'] as String? ?? '');
      if (b == null) continue;
      final int age = now.year -
          b.year -
          ((now.month < b.month || (now.month == b.month && now.day < b.day))
              ? 1
              : 0);
      final int idx = age < 18
          ? 0
          : age <= 25
              ? 1
              : age <= 35
                  ? 2
                  : age <= 45
                      ? 3
                      : age <= 55
                          ? 4
                          : 5;
      counts[idx] += 1;
    }
    return List<NamedValue>.generate(
      buckets.length,
      (int i) => NamedValue(buckets[i], counts[i]),
    );
  }

  Future<int> _count(String sql, [List<Object?> args = const <Object?>[]]) async {
    final List<Map<String, Object?>> r = await _db.rawQuery(sql, args);
    return (r.first['c'] as num? ?? 0).toInt();
  }
}
