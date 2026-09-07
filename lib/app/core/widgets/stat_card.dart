import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/extensions.dart';
import '../utils/formatters.dart';
import 'app_card.dart';
import 'sparkline.dart';

/// Tuile d'indicateur du tableau de bord : valeur, tendance et mini-courbe.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.color = AppColors.primary,
    this.trend,
    this.trendLabel,
    this.footnote,
    this.spark = const <double>[],
    this.onTap,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Color color;

  /// Variation en pourcentage ; positive en vert, negative en rouge.
  final double? trend;
  final String? trendLabel;
  final String? footnote;
  final List<double> spark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool up = (trend ?? 0) >= 0;
    final Color trendColor = up ? AppColors.success : AppColors.danger;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
                const SizedBox(width: 11),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.labelMedium,
                ),
              ),
              if (trend != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: trendColor.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        up ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                        size: 13,
                        color: trendColor,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${trend!.abs().toStringAsFixed(0)} %',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: trendColor,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: context.texts.headlineMedium?.copyWith(height: 1.1),
            ),
          ),
          if (spark.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            SizedBox(height: 34, child: Sparkline(values: spark, color: color)),
          ],
          if (footnote != null || trendLabel != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              footnote ?? trendLabel!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.texts.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

/// Petite ligne « libelle : valeur » utilisee dans les panneaux de detail.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.valueColor,
    this.dense = false,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Color? valueColor;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: dense ? 4 : 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 15, color: context.palette.textMuted),
            const SizedBox(width: 9),
          ],
          Expanded(
            flex: 4,
            child: Text(label, style: context.texts.bodySmall),
          ),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: context.texts.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Grande valeur avec libelle, utilisee dans les bandeaux de synthese.
class BigMetric extends StatelessWidget {
  const BigMetric({
    super.key,
    required this.label,
    required this.value,
    this.color,
    this.icon,
  });

  final String label;
  final String value;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 14, color: color ?? context.palette.textMuted),
              const SizedBox(width: 6),
            ],
            Text(label, style: context.texts.labelSmall),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: context.texts.headlineSmall?.copyWith(color: color),
        ),
      ],
    );
  }
}

/// Formate une valeur monetaire pour les tuiles.
String moneyOf(num v) => Fmt.money(v);
