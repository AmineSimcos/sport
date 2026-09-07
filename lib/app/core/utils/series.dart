import '../../data/models/stats.dart';
import 'extensions.dart';

/// Outils de mise en forme des series temporelles issues de SQL.
class Series {
  Series._();

  /// Complete les jours sans donnee entre [from] et [to] par des zeros.
  ///
  /// Les cles des maps sont au format ISO court (yyyy-MM-dd), comme le
  /// retourne `substr(date, 1, 10)` en SQLite.
  static List<TimePoint> fillDays(
    DateTime from,
    DateTime to,
    Map<String, double> primary, [
    Map<String, double>? secondary,
  ]) {
    final List<TimePoint> out = <TimePoint>[];
    DateTime cursor = from.startOfDay;
    final DateTime end = to.startOfDay;
    while (!cursor.isAfter(end)) {
      final String key = _key(cursor);
      out.add(TimePoint(
        cursor,
        primary[key] ?? 0,
        secondary: secondary?[key] ?? 0,
      ));
      cursor = cursor.add(const Duration(days: 1));
    }
    return out;
  }

  /// Variante mensuelle : cles au format yyyy-MM.
  static List<TimePoint> fillMonths(
    DateTime from,
    DateTime to,
    Map<String, double> primary, [
    Map<String, double>? secondary,
  ]) {
    final List<TimePoint> out = <TimePoint>[];
    DateTime cursor = DateTime(from.year, from.month);
    final DateTime end = DateTime(to.year, to.month);
    while (!cursor.isAfter(end)) {
      final String key =
          '${cursor.year}-${cursor.month.toString().padLeft(2, '0')}';
      out.add(TimePoint(
        cursor,
        primary[key] ?? 0,
        secondary: secondary?[key] ?? 0,
      ));
      cursor = DateTime(cursor.year, cursor.month + 1);
    }
    return out;
  }

  static String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
