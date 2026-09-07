import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

extension ContextX on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.dark;
  TextTheme get texts => Theme.of(this).textTheme;
  ColorScheme get scheme => Theme.of(this).colorScheme;

  /// GetX expose deja `width` sur BuildContext : on prefixe pour eviter
  /// toute ambiguite d'extension.
  double get screenWidth => MediaQuery.sizeOf(this).width;
  double get screenHeight => MediaQuery.sizeOf(this).height;

  /// Points de rupture penses pour une fenetre desktop redimensionnable.
  bool get isCompact => screenWidth < 1100;
  bool get isMedium => screenWidth >= 1100 && screenWidth < 1500;
  bool get isWide => screenWidth >= 1500;
}

extension DateX on DateTime {
  DateTime get startOfDay => DateTime(year, month, day);
  DateTime get endOfDay => DateTime(year, month, day, 23, 59, 59, 999);
  DateTime get startOfMonth => DateTime(year, month);
  DateTime get endOfMonth => DateTime(year, month + 1, 0, 23, 59, 59, 999);
  DateTime get startOfWeek =>
      startOfDay.subtract(Duration(days: weekday - DateTime.monday));

  bool isSameDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;

  /// Nombre de jours calendaires entre aujourd'hui et cette date.
  int get daysFromToday {
    final DateTime a = DateTime.now().startOfDay;
    final DateTime b = startOfDay;
    return b.difference(a).inDays;
  }
}

extension IterableX<T> on Iterable<T> {
  double sumBy(double Function(T) selector) =>
      fold<double>(0, (double a, T b) => a + selector(b));

  Map<K, List<T>> groupBy<K>(K Function(T) key) {
    final Map<K, List<T>> out = <K, List<T>>{};
    for (final T item in this) {
      out.putIfAbsent(key(item), () => <T>[]).add(item);
    }
    return out;
  }
}

extension StringX on String {
  String get capitalized =>
      isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';

  /// Version sans accents ni casse, pour la recherche plein texte locale.
  String get searchable {
    const String from = 'àâäáãåçéèêëíìîïñóòôöõúùûüýÿœæ';
    const String to = 'aaaaaaceeeeiiiinooooouuuuyyoa';
    final StringBuffer sb = StringBuffer();
    for (final int rune in toLowerCase().runes) {
      final String ch = String.fromCharCode(rune);
      final int idx = from.indexOf(ch);
      sb.write(idx >= 0 ? to[idx] : ch);
    }
    return sb.toString();
  }
}

extension ColorX on Color {
  Color get onTop =>
      computeLuminance() > .55 ? const Color(0xFF141C26) : Colors.white;
}
