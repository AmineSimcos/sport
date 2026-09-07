import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../data/models/stats.dart';
import '../theme/app_colors.dart';
import '../utils/extensions.dart';
import '../utils/formatters.dart';
import 'common.dart';

/// Format applique aux valeurs d'un graphique (axe et info-bulle).
enum ValueFormat { number, money, integer }

String _fmt(ValueFormat f, num v) => switch (f) {
  ValueFormat.money => Fmt.money(v),
  ValueFormat.integer => Fmt.integer(v),
  ValueFormat.number => Fmt.number(v),
};

/// Abrege les grands nombres sur l'axe vertical (12 500 -> 12,5 k).
String _compact(num v) {
  if (v.abs() >= 1000000) return '${(v / 1000000).toStringAsFixed(1)} M';
  if (v.abs() >= 1000)
    return '${(v / 1000).toStringAsFixed(v.abs() >= 10000 ? 0 : 1)} k';
  return Fmt.number(v);
}

/// Courbe (ou aire) temporelle, avec une seconde serie optionnelle.
///
/// Les deux series partagent le meme axe : elles doivent donc etre de meme
/// nature (des montants dans la meme devise, par exemple recettes / depenses).
class TimeSeriesChart extends StatelessWidget {
  const TimeSeriesChart({
    super.key,
    required this.points,
    this.label = 'Serie',
    this.secondaryLabel,
    this.showSecondary = false,
    this.format = ValueFormat.number,
    this.colorIndex = 0,
    this.secondaryColorIndex = 1,
    this.filled = true,
    this.showDots = false,
  });

  final List<TimePoint> points;
  final String label;
  final String? secondaryLabel;
  final bool showSecondary;
  final ValueFormat format;
  final int colorIndex;
  final int secondaryColorIndex;
  final bool filled;
  final bool showDots;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    if (points.length < 2) {
      return const EmptyState(
        icon: Icons.show_chart_rounded,
        title: 'Pas encore de donnees',
        message: 'La courbe apparaitra des les premiers enregistrements.',
        compact: true,
      );
    }

    final Color c1 = AppColors.series(colorIndex, p.isDark);
    final Color c2 = AppColors.series(secondaryColorIndex, p.isDark);

    double maxY = 0;
    for (final TimePoint t in points) {
      maxY = math.max(maxY, t.value);
      if (showSecondary) maxY = math.max(maxY, t.secondary);
    }
    maxY = maxY == 0 ? 1 : maxY * 1.18;

    final double labelEvery = math.max(1, (points.length / 6).floorToDouble());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (showSecondary && secondaryLabel != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ChartLegend(
              items: <LegendItem>[
                LegendItem(label, c1),
                LegendItem(secondaryLabel!, c2),
              ],
            ),
          ),
        Expanded(
          child: LineChart(
            LineChartData(
              minY: 0,
              maxY: maxY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: maxY / 4,
                getDrawingHorizontalLine: (double _) => FlLine(
                  color: p.border.withValues(alpha: .7),
                  strokeWidth: 1,
                  dashArray: <int>[4, 6],
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 46,
                    interval: maxY / 4,
                    getTitlesWidget: (double v, TitleMeta meta) =>
                        SideTitleWidget(
                          meta: meta,
                          space: 6,
                          child: Text(
                            _compact(v),
                            style: context.texts.labelSmall,
                          ),
                        ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 26,
                    interval: labelEvery,
                    getTitlesWidget: (double v, TitleMeta meta) {
                      final int i = v.round();
                      if (i < 0 || i >= points.length) {
                        return const SizedBox.shrink();
                      }
                      return SideTitleWidget(
                        meta: meta,
                        space: 6,
                        child: Text(
                          Fmt.dateShort(points[i].date),
                          style: context.texts.labelSmall,
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (LineBarSpot _) =>
                      p.isDark ? AppColors.dCardAlt : const Color(0xFF1E2936),
                  tooltipBorderRadius: BorderRadius.circular(10),
                  tooltipPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  getTooltipItems: (List<LineBarSpot> spots) {
                    return spots.map((LineBarSpot s) {
                      final TimePoint tp = points[s.x.toInt()];
                      final bool primary = s.barIndex == 0;
                      return LineTooltipItem(
                        '${Fmt.date(tp.date)}\n',
                        const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                        children: <TextSpan>[
                          TextSpan(
                            text:
                                '${primary ? label : secondaryLabel ?? ''} : ',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          TextSpan(
                            text: _fmt(format, s.y),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      );
                    }).toList();
                  },
                ),
                getTouchedSpotIndicator: (LineChartBarData bar, List<int> idx) {
                  return idx
                      .map(
                        (int _) => TouchedSpotIndicatorData(
                          FlLine(color: bar.color ?? c1, strokeWidth: 1.5),
                          FlDotData(
                            getDotPainter: (_, __, ___, ____) =>
                                FlDotCirclePainter(
                                  radius: 4.5,
                                  color: bar.color ?? c1,
                                  strokeWidth: 2,
                                  strokeColor: p.card,
                                ),
                          ),
                        ),
                      )
                      .toList();
                },
              ),
              lineBarsData: <LineChartBarData>[
                _bar(points.map((TimePoint e) => e.value).toList(), c1, p),
                if (showSecondary)
                  _bar(
                    points.map((TimePoint e) => e.secondary).toList(),
                    c2,
                    p,
                    dashed: true,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  LineChartBarData _bar(
    List<double> values,
    Color color,
    AppPalette p, {
    bool dashed = false,
  }) {
    return LineChartBarData(
      spots: <FlSpot>[
        for (int i = 0; i < values.length; i++) FlSpot(i.toDouble(), values[i]),
      ],
      isCurved: true,
      curveSmoothness: .22,
      preventCurveOverShooting: true,
      color: color,
      barWidth: 2,
      dashArray: dashed ? <int>[5, 4] : null,
      dotData: FlDotData(show: showDots && values.length <= 20),
      belowBarData: BarAreaData(
        show: filled && !dashed,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            color.withValues(alpha: .28),
            color.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }
}

/// Histogramme vertical a partir de valeurs nommees.
class BarsChart extends StatelessWidget {
  const BarsChart({
    super.key,
    required this.values,
    this.format = ValueFormat.integer,
    this.colorIndex = 0,
    this.highlightMax = true,
    this.labelEvery = 1,
  });

  final List<NamedValue> values;
  final ValueFormat format;
  final int colorIndex;

  /// Met en avant la barre la plus haute (heure de pointe, meilleur jour...).
  final bool highlightMax;
  final int labelEvery;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    if (values.isEmpty) {
      return const EmptyState(
        icon: Icons.bar_chart_rounded,
        title: 'Aucune donnee',
        compact: true,
      );
    }

    final Color base = AppColors.series(colorIndex, p.isDark);
    double maxV = 0;
    for (final NamedValue v in values) {
      maxV = math.max(maxV, v.value);
    }
    final double maxY = maxV == 0 ? 1 : maxV * 1.2;
    final int maxIdx = values.indexWhere((NamedValue v) => v.value == maxV);

    return BarChart(
      BarChartData(
        maxY: maxY,
        alignment: BarChartAlignment.spaceAround,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 4,
          getDrawingHorizontalLine: (double _) => FlLine(
            color: p.border.withValues(alpha: .7),
            strokeWidth: 1,
            dashArray: <int>[4, 6],
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 42,
              interval: maxY / 4,
              getTitlesWidget: (double v, TitleMeta meta) => SideTitleWidget(
                meta: meta,
                space: 6,
                child: Text(_compact(v), style: context.texts.labelSmall),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              getTitlesWidget: (double v, TitleMeta meta) {
                final int i = v.round();
                if (i < 0 || i >= values.length) return const SizedBox.shrink();
                if (labelEvery > 1 && i % labelEvery != 0) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  space: 6,
                  child: Text(values[i].name, style: context.texts.labelSmall),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (BarChartGroupData _) =>
                p.isDark ? AppColors.dCardAlt : const Color(0xFF1E2936),
            tooltipBorderRadius: BorderRadius.circular(10),
            getTooltipItem:
                (BarChartGroupData g, int gi, BarChartRodData r, int ri) {
                  return BarTooltipItem(
                    '${values[g.x].name}\n',
                    const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                    children: <TextSpan>[
                      TextSpan(
                        text: _fmt(format, r.toY),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  );
                },
          ),
        ),
        barGroups: <BarChartGroupData>[
          for (int i = 0; i < values.length; i++)
            BarChartGroupData(
              x: i,
              barRods: <BarChartRodData>[
                BarChartRodData(
                  toY: values[i].value,
                  width: math.max(6, math.min(26, 260 / values.length)),
                  color: highlightMax && i == maxIdx
                      ? base
                      : base.withValues(alpha: .45),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Anneau de repartition, accompagne d'une legende chiffree.
///
/// Au-dela de [maxSlices] parts, le reste est regroupe dans « Autres » :
/// une part de camembert n'est lisible que si elle reste rare et etiquetee.
class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.values,
    this.format = ValueFormat.money,
    this.maxSlices = 6,
    this.centerLabel,
    this.centerValue,
  });

  final List<NamedValue> values;
  final ValueFormat format;
  final int maxSlices;
  final String? centerLabel;
  final String? centerValue;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<NamedValue> data = _fold();
    final double total = data.fold<double>(
      0,
      (double a, NamedValue b) => a + b.value,
    );

    if (data.isEmpty || total <= 0) {
      return const EmptyState(
        icon: Icons.pie_chart_outline_rounded,
        title: 'Aucune donnee',
        compact: true,
      );
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final bool row = c.maxWidth > 340;
        final Widget chart = SizedBox(
          height: row ? double.infinity : 170,
          width: row ? 170 : double.infinity,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 48,
                  startDegreeOffset: -90,
                  sections: <PieChartSectionData>[
                    for (int i = 0; i < data.length; i++)
                      PieChartSectionData(
                        value: data[i].value,
                        color: AppColors.series(i, p.isDark),
                        radius: 22,
                        showTitle: false,
                        borderSide: BorderSide(color: p.card, width: 2),
                      ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    centerValue ?? _fmt(format, total),
                    style: context.texts.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(centerLabel ?? 'Total', style: context.texts.labelSmall),
                ],
              ),
            ],
          ),
        );

        final Widget legend = Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (int i = 0; i < data.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: AppColors.series(i, p.isDark),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        data[i].name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.bodySmall,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        _fmt(format, data[i].value),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: context.texts.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    SizedBox(
                      width: 42,
                      child: Text(
                        '${(data[i].value / total * 100).toStringAsFixed(0)} %',
                        textAlign: TextAlign.right,
                        style: context.texts.labelSmall,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );

        if (!row) {
          return Column(
            children: <Widget>[chart, const SizedBox(height: 14), legend],
          );
        }
        return Row(
          children: <Widget>[
            chart,
            const SizedBox(width: 20),
            Expanded(child: legend),
          ],
        );
      },
    );
  }

  /// Conserve les plus grosses parts et regroupe la traine.
  List<NamedValue> _fold() {
    final List<NamedValue> sorted = List<NamedValue>.from(values)
      ..sort((NamedValue a, NamedValue b) => b.value.compareTo(a.value));
    final List<NamedValue> kept = sorted
        .where((NamedValue v) => v.value > 0)
        .toList();
    if (kept.length <= maxSlices) return kept;
    final List<NamedValue> head = kept.take(maxSlices - 1).toList();
    final double rest = kept
        .skip(maxSlices - 1)
        .fold<double>(0, (double a, NamedValue b) => a + b.value);
    return <NamedValue>[...head, NamedValue('Autres', rest)];
  }
}

/// Classement horizontal (top produits, top membres...).
class RankingBars extends StatelessWidget {
  const RankingBars({
    super.key,
    required this.values,
    this.format = ValueFormat.money,
    this.colorIndex = 0,
    this.maxItems = 8,
    this.trailingBuilder,
  });

  final List<NamedValue> values;
  final ValueFormat format;
  final int colorIndex;
  final int maxItems;
  final String Function(NamedValue)? trailingBuilder;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<NamedValue> data = values.take(maxItems).toList();
    if (data.isEmpty) {
      return const EmptyState(
        icon: Icons.leaderboard_rounded,
        title: 'Aucune donnee',
        compact: true,
      );
    }
    final double maxV = data
        .map((NamedValue e) => e.value)
        .fold<double>(0, (double a, double b) => math.max(a, b));
    final Color color = AppColors.series(colorIndex, p.isDark);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int i = 0; i < data.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    SizedBox(
                      width: 20,
                      child: Text(
                        '${i + 1}',
                        style: context.texts.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        data[i].name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.bodyMedium,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      trailingBuilder?.call(data[i]) ??
                          _fmt(format, data[i].value),
                      style: context.texts.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.only(left: 20),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: maxV == 0 ? 0 : data[i].value / maxV,
                      minHeight: 6,
                      backgroundColor: p.cardAlt,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        color.withValues(alpha: i == 0 ? 1 : .65),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Element de legende : pastille + libelle.
class LegendItem {
  const LegendItem(this.label, this.color);
  final String label;
  final Color color;
}

class ChartLegend extends StatelessWidget {
  const ChartLegend({super.key, required this.items});

  final List<LegendItem> items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 6,
      children: items
          .map(
            (LegendItem e) => Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: e.color,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 7),
                Text(e.label, style: context.texts.bodySmall),
              ],
            ),
          )
          .toList(),
    );
  }
}
