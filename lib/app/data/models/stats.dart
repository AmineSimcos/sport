// Modeles de restitution des statistiques (aucune persistance).

/// Un point de serie temporelle.
class TimePoint {
  const TimePoint(this.date, this.value, {this.secondary = 0});
  final DateTime date;
  final double value;
  final double secondary;
}

/// Une part nommee, pour camemberts et classements.
class NamedValue {
  const NamedValue(this.name, this.value, {this.extra = 0, this.id});
  final String name;
  final double value;
  final double extra;
  final int? id;
}

/// Indicateurs affiches sur le tableau de bord.
class DashboardStats {
  const DashboardStats({
    this.membersTotal = 0,
    this.membersActive = 0,
    this.membersNewThisMonth = 0,
    this.expiringSoon = 0,
    this.expired = 0,
    this.checkInsToday = 0,
    this.checkInsYesterday = 0,
    this.presentNow = 0,
    this.revenueToday = 0,
    this.revenueMonth = 0,
    this.revenuePrevMonth = 0,
    this.revenueSubscriptionsMonth = 0,
    this.revenueShopMonth = 0,
    this.expensesMonth = 0,
    this.unpaidBalance = 0,
    this.lowStockCount = 0,
    this.attendanceWeek = const <TimePoint>[],
    this.revenue30d = const <TimePoint>[],
    this.hourlyToday = const <TimePoint>[],
  });

  final int membersTotal;
  final int membersActive;
  final int membersNewThisMonth;
  final int expiringSoon;
  final int expired;
  final int checkInsToday;
  final int checkInsYesterday;

  /// Membres pointes dans les 3 dernieres heures (estimation de la frequentation).
  final int presentNow;
  final double revenueToday;
  final double revenueMonth;
  final double revenuePrevMonth;
  final double revenueSubscriptionsMonth;
  final double revenueShopMonth;
  final double expensesMonth;
  final double unpaidBalance;
  final int lowStockCount;
  final List<TimePoint> attendanceWeek;
  final List<TimePoint> revenue30d;
  final List<TimePoint> hourlyToday;

  double get netMonth => revenueMonth - expensesMonth;

  /// Variation du CA par rapport au mois precedent, en pourcentage.
  double get revenueTrend {
    if (revenuePrevMonth <= 0) return revenueMonth > 0 ? 100 : 0;
    return ((revenueMonth - revenuePrevMonth) / revenuePrevMonth) * 100;
  }

  double get checkInTrend {
    if (checkInsYesterday <= 0) return checkInsToday > 0 ? 100 : 0;
    return ((checkInsToday - checkInsYesterday) / checkInsYesterday) * 100;
  }

  double get retentionRate =>
      membersTotal == 0 ? 0 : (membersActive / membersTotal) * 100;
}

/// Jeu complet de statistiques pour l'ecran dedie.
class AnalyticsReport {
  const AnalyticsReport({
    this.revenueSeries = const <TimePoint>[],
    this.attendanceSeries = const <TimePoint>[],
    this.newMembersSeries = const <TimePoint>[],
    this.revenueByKind = const <NamedValue>[],
    this.revenueByMethod = const <NamedValue>[],
    this.topProducts = const <NamedValue>[],
    this.topCategories = const <NamedValue>[],
    this.planDistribution = const <NamedValue>[],
    this.disciplineDistribution = const <NamedValue>[],
    this.genderDistribution = const <NamedValue>[],
    this.ageDistribution = const <NamedValue>[],
    this.hourHistogram = const <NamedValue>[],
    this.weekdayHistogram = const <NamedValue>[],
    this.topMembers = const <NamedValue>[],
    this.expensesByCategory = const <NamedValue>[],
    this.totalRevenue = 0,
    this.totalExpenses = 0,
    this.totalMargin = 0,
    this.totalCheckIns = 0,
    this.newMembers = 0,
    this.churned = 0,
    this.avgTicket = 0,
    this.avgVisitsPerMember = 0,
  });

  final List<TimePoint> revenueSeries;
  final List<TimePoint> attendanceSeries;
  final List<TimePoint> newMembersSeries;
  final List<NamedValue> revenueByKind;
  final List<NamedValue> revenueByMethod;
  final List<NamedValue> topProducts;
  final List<NamedValue> topCategories;
  final List<NamedValue> planDistribution;
  final List<NamedValue> disciplineDistribution;
  final List<NamedValue> genderDistribution;
  final List<NamedValue> ageDistribution;
  final List<NamedValue> hourHistogram;
  final List<NamedValue> weekdayHistogram;
  final List<NamedValue> topMembers;
  final List<NamedValue> expensesByCategory;
  final double totalRevenue;
  final double totalExpenses;
  final double totalMargin;
  final int totalCheckIns;
  final int newMembers;
  final int churned;
  final double avgTicket;
  final double avgVisitsPerMember;

  double get net => totalRevenue - totalExpenses;
}
