import 'dart:io';

import 'package:csv/csv.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;

import '../../../core/utils/extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/stats.dart';
import '../../../data/providers/database_provider.dart';
import '../../../data/repositories/stats_repository.dart';
import '../../finance/controllers/finance_controller.dart';

/// Rapport statistique complet sur une periode choisie.
class AnalyticsController extends GetxController {
  AnalyticsController(this._stats);

  final StatsRepository _stats;

  final RxBool loading = false.obs;
  final Rx<Period> period = Period.quarter.obs;
  final Rxn<DateTime> customFrom = Rxn<DateTime>();
  final Rxn<DateTime> customTo = Rxn<DateTime>();
  final Rx<AnalyticsReport> report = const AnalyticsReport().obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  (DateTime, DateTime) get range {
    if (period.value == Period.custom &&
        customFrom.value != null &&
        customTo.value != null) {
      return (customFrom.value!.startOfDay, customTo.value!.endOfDay);
    }
    return period.value.range();
  }

  Future<void> load() async {
    loading.value = true;
    try {
      final (DateTime from, DateTime to) = range;
      report.value = await _stats.report(from, to);
    } finally {
      loading.value = false;
    }
  }

  Future<void> setPeriod(Period p) async {
    period.value = p;
    await load();
  }

  Future<void> setCustomRange(DateTime from, DateTime to) async {
    customFrom.value = from;
    customTo.value = to;
    period.value = Period.custom;
    await load();
  }

  /// Exporte le rapport en CSV dans le dossier de sauvegardes.
  Future<void> exportCsv() async {
    try {
      final AnalyticsReport r = report.value;
      final (DateTime from, DateTime to) = range;

      final List<List<Object?>> rows = <List<Object?>>[
        <Object?>['Rapport IronCore', '${Fmt.date(from)} - ${Fmt.date(to)}'],
        <Object?>[],
        <Object?>['Indicateur', 'Valeur'],
        <Object?>['Recettes', r.totalRevenue],
        <Object?>['Depenses', r.totalExpenses],
        <Object?>['Resultat net', r.net],
        <Object?>['Marge boutique', r.totalMargin],
        <Object?>['Entrees', r.totalCheckIns],
        <Object?>['Nouveaux adherents', r.newMembers],
        <Object?>['Panier moyen', r.avgTicket],
        <Object?>['Visites par adherent', r.avgVisitsPerMember],
        <Object?>[],
        <Object?>['Date', 'Recettes', 'Depenses', 'Entrees'],
        for (int i = 0; i < r.revenueSeries.length; i++)
          <Object?>[
            Fmt.date(r.revenueSeries[i].date),
            r.revenueSeries[i].value,
            r.revenueSeries[i].secondary,
            i < r.attendanceSeries.length ? r.attendanceSeries[i].value : 0,
          ],
        <Object?>[],
        <Object?>['Meilleures ventes', 'Chiffre d\'affaires', 'Quantite'],
        for (final NamedValue v in r.topProducts)
          <Object?>[v.name, v.value, v.extra],
        <Object?>[],
        <Object?>['Formules vendues', 'Chiffre d\'affaires', 'Nombre'],
        for (final NamedValue v in r.planDistribution)
          <Object?>[v.name, v.value, v.extra],
      ];

      final String path = p.join(
        DatabaseProvider.to.backupsPath,
        'rapport_${DateTime.now().millisecondsSinceEpoch}.csv',
      );
      await File(path).writeAsString(
        const ListToCsvConverter(fieldDelimiter: ';').convert(rows),
      );
      Ui.success('Rapport exporte : $path');
    } catch (e) {
      Ui.error('Export impossible : $e');
    }
  }
}
