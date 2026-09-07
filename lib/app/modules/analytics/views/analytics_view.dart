import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/charts.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../data/models/stats.dart';
import '../../finance/controllers/finance_controller.dart';
import '../controllers/analytics_controller.dart';

/// Rapport statistique detaille de la salle.
class AnalyticsView extends GetView<AnalyticsController> {
  const AnalyticsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final AnalyticsReport r = controller.report.value;
      final (DateTime from, DateTime to) = controller.range;

      return LoadingOverlay(
        loading: controller.loading.value,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: <Widget>[
            PageHeader(
              title: 'Statistiques',
              subtitle:
                  'Analyse de l\'activite du ${Fmt.date(from)} au ${Fmt.date(to)}',
              actions: <Widget>[
                OutlinedButton.icon(
                  onPressed: controller.exportCsv,
                  icon: const Icon(Icons.download_rounded, size: 16),
                  label: const Text('Exporter en CSV'),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _PeriodBar(),
            const SizedBox(height: 16),
            _KpiGrid(report: r),
            const SizedBox(height: 16),
            SectionCard(
              title: 'Recettes et depenses',
              subtitle: 'Suivi quotidien sur la periode',
              icon: Icons.show_chart_rounded,
              height: 330,
              child: TimeSeriesChart(
                points: r.revenueSeries,
                label: 'Recettes',
                secondaryLabel: 'Depenses',
                showSecondary: true,
                format: ValueFormat.money,
                colorIndex: 2,
                secondaryColorIndex: 7,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  flex: 6,
                  child: SectionCard(
                    title: 'Frequentation',
                    subtitle: 'Entrees enregistrees par jour',
                    icon: Icons.stacked_line_chart_rounded,
                    height: 300,
                    child: TimeSeriesChart(
                      points: r.attendanceSeries,
                      label: 'Entrees',
                      format: ValueFormat.integer,
                      colorIndex: 0,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 5,
                  child: SectionCard(
                    title: 'Nouveaux adherents',
                    subtitle: 'Inscriptions par jour',
                    icon: Icons.person_add_alt_rounded,
                    height: 300,
                    child: TimeSeriesChart(
                      points: r.newMembersSeries,
                      label: 'Inscriptions',
                      format: ValueFormat.integer,
                      colorIndex: 6,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: SectionCard(
                    title: 'Affluence par heure',
                    subtitle: 'Reperer les creneaux satures',
                    icon: Icons.schedule_rounded,
                    height: 300,
                    child: BarsChart(
                      values: r.hourHistogram
                          .where(
                            (NamedValue v) =>
                                int.tryParse(v.name.replaceAll('h', '')) !=
                                    null &&
                                int.parse(v.name.replaceAll('h', '')) >= 6,
                          )
                          .toList(),
                      format: ValueFormat.integer,
                      colorIndex: 3,
                      labelEvery: 3,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: SectionCard(
                    title: 'Affluence par jour de semaine',
                    subtitle: 'Equilibrer le planning des coachs',
                    icon: Icons.calendar_view_week_rounded,
                    height: 300,
                    child: BarsChart(
                      values: r.weekdayHistogram,
                      format: ValueFormat.integer,
                      colorIndex: 2,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: SectionCard(
                    title: 'Origine des recettes',
                    subtitle: 'Abonnements contre boutique',
                    icon: Icons.donut_large_rounded,
                    height: 300,
                    child: DonutChart(
                      values: r.revenueByKind,
                      centerLabel: 'Recettes',
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: SectionCard(
                    title: 'Chiffre d\'affaires boutique',
                    subtitle: 'Par categorie d\'article',
                    icon: Icons.category_rounded,
                    height: 300,
                    child: DonutChart(
                      values: r.topCategories,
                      centerLabel: 'Boutique',
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: SectionCard(
                    title: 'Postes de depense',
                    subtitle: 'Repartition des charges',
                    icon: Icons.pie_chart_outline_rounded,
                    height: 300,
                    child: DonutChart(
                      values: r.expensesByCategory,
                      centerLabel: 'Depenses',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: SectionCard(
                    title: 'Meilleures ventes',
                    subtitle: 'Articles les plus rentables',
                    icon: Icons.local_fire_department_rounded,
                    child: RankingBars(
                      values: r.topProducts,
                      colorIndex: 1,
                      trailingBuilder: (NamedValue v) =>
                          '${Fmt.money(v.value)}  ·  ${Fmt.integer(v.extra)} u.',
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: SectionCard(
                    title: 'Formules les plus vendues',
                    subtitle: 'Chiffre d\'affaires par formule',
                    icon: Icons.card_membership_rounded,
                    child: RankingBars(
                      values: r.planDistribution,
                      colorIndex: 0,
                      trailingBuilder: (NamedValue v) =>
                          '${Fmt.money(v.value)}  ·  ${Fmt.integer(v.extra)} vendus',
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: SectionCard(
                    title: 'Adherents les plus assidus',
                    subtitle: 'Nombre de visites sur la periode',
                    icon: Icons.emoji_events_rounded,
                    child: RankingBars(
                      values: r.topMembers,
                      colorIndex: 2,
                      format: ValueFormat.integer,
                      trailingBuilder: (NamedValue v) =>
                          '${Fmt.integer(v.value)} visites',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: SectionCard(
                    title: 'Disciplines pratiquees',
                    subtitle: 'Repartition des adherents actifs',
                    icon: Icons.sports_martial_arts_rounded,
                    height: 300,
                    child: DonutChart(
                      values: r.disciplineDistribution,
                      format: ValueFormat.integer,
                      centerLabel: 'Adherents',
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: SectionCard(
                    title: 'Tranches d\'age',
                    subtitle: 'Profil de la clientele',
                    icon: Icons.groups_rounded,
                    height: 300,
                    child: BarsChart(
                      values: r.ageDistribution,
                      format: ValueFormat.integer,
                      colorIndex: 4,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: SectionCard(
                    title: 'Repartition hommes / femmes',
                    subtitle: 'Adherents actifs',
                    icon: Icons.wc_rounded,
                    height: 300,
                    child: DonutChart(
                      values: r.genderDistribution,
                      format: ValueFormat.integer,
                      centerLabel: 'Adherents',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }
}

class _PeriodBar extends GetView<AnalyticsController> {
  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final (DateTime from, DateTime to) = controller.range;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          SegmentedFilter<Period>(
            value: controller.period.value,
            onChanged: controller.setPeriod,
            items: <Period, String>{
              for (final Period p in Period.values)
                if (p != Period.custom) p: p.label,
            },
          ),
          OutlinedButton.icon(
            onPressed: () async {
              final DateTimeRange? r = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2020),
                lastDate: DateTime.now(),
                initialDateRange: DateTimeRange(start: from, end: to),
                helpText: 'Periode personnalisee',
              );
              if (r != null) await controller.setCustomRange(r.start, r.end);
            },
            icon: const Icon(Icons.date_range_rounded, size: 16),
            label: Text('${Fmt.date(from)} → ${Fmt.date(to)}'),
          ),
          OutlinedButton.icon(
            onPressed: controller.load,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Actualiser'),
          ),
        ],
      );
    });
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.report});

  final AnalyticsReport report;

  @override
  Widget build(BuildContext context) {
    final List<Widget> tiles = <Widget>[
      StatCard(
        label: 'Recettes',
        value: Fmt.money(report.totalRevenue),
        icon: Icons.trending_up_rounded,
        color: AppColors.success,
      ),
      StatCard(
        label: 'Resultat net',
        value: Fmt.money(report.net),
        icon: Icons.account_balance_rounded,
        color: report.net >= 0 ? AppColors.success : AppColors.danger,
        footnote: 'Depenses : ${Fmt.money(report.totalExpenses)}',
      ),
      StatCard(
        label: 'Marge boutique',
        value: Fmt.money(report.totalMargin),
        icon: Icons.storefront_rounded,
        color: AppColors.violet,
        footnote: 'Panier moyen : ${Fmt.money(report.avgTicket)}',
      ),
      StatCard(
        label: 'Entrees',
        value: Fmt.integer(report.totalCheckIns),
        icon: Icons.login_rounded,
        color: AppColors.info,
        footnote:
            '${report.avgVisitsPerMember.toStringAsFixed(1)} visites / adherent',
      ),
      StatCard(
        label: 'Nouveaux adherents',
        value: Fmt.integer(report.newMembers),
        icon: Icons.person_add_rounded,
        color: AppColors.primary,
      ),
      StatCard(
        label: 'Abonnements arrives a terme',
        value: Fmt.integer(report.churned),
        icon: Icons.exit_to_app_rounded,
        color: AppColors.warning,
        footnote: 'Sans renouvellement sur la periode',
      ),
    ];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final int columns = c.maxWidth > 1420
            ? 6
            : c.maxWidth > 1080
            ? 3
            : 2;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: columns >= 6 ? 1.15 : 1.7,
          children: tiles,
        );
      },
    );
  }
}
