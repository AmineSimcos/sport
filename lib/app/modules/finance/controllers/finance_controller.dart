import 'package:get/get.dart';

import '../../../core/utils/extensions.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/payment.dart';
import '../../../data/models/stats.dart';
import '../../../data/repositories/finance_repository.dart';

/// Periodes proposees sur les ecrans financiers et statistiques.
enum Period { today, week, month, quarter, year, custom }

extension PeriodX on Period {
  String get label => switch (this) {
        Period.today => 'Aujourd\'hui',
        Period.week => '7 jours',
        Period.month => 'Ce mois',
        Period.quarter => '3 mois',
        Period.year => '12 mois',
        Period.custom => 'Personnalise',
      };

  /// Bornes de la periode, en partant de maintenant.
  (DateTime from, DateTime to) range() {
    final DateTime now = DateTime.now();
    return switch (this) {
      Period.today => (now.startOfDay, now.endOfDay),
      Period.week => (
          now.startOfDay.subtract(const Duration(days: 6)),
          now.endOfDay
        ),
      Period.month => (now.startOfMonth, now.endOfDay),
      Period.quarter => (
          DateTime(now.year, now.month - 2, 1),
          now.endOfDay
        ),
      Period.year => (DateTime(now.year, now.month - 11, 1), now.endOfDay),
      Period.custom => (now.startOfMonth, now.endOfDay),
    };
  }
}

/// Recettes, depenses et resultat sur une periode.
class FinanceController extends GetxController {
  FinanceController(this._repo);

  final FinanceRepository _repo;

  final RxBool loading = false.obs;
  final Rx<Period> period = Period.month.obs;
  final Rxn<DateTime> customFrom = Rxn<DateTime>();
  final Rxn<DateTime> customTo = Rxn<DateTime>();

  final RxList<Payment> payments = <Payment>[].obs;
  final RxList<Expense> expenses = <Expense>[].obs;
  final RxList<TimePoint> series = <TimePoint>[].obs;
  final RxList<NamedValue> byKind = <NamedValue>[].obs;
  final RxList<NamedValue> byMethod = <NamedValue>[].obs;
  final RxList<NamedValue> expenseByCategory = <NamedValue>[].obs;

  final RxDouble revenue = 0.0.obs;
  final RxDouble expenseTotal = 0.0.obs;
  final RxDouble outstanding = 0.0.obs;

  /// Filtre du journal des encaissements.
  final Rxn<PaymentKind> kindFilter = Rxn<PaymentKind>();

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
      payments.value =
          await _repo.payments(from: from, to: to, kind: kindFilter.value);
      expenses.value = await _repo.expenses(from: from, to: to);
      series.value = await _repo.dailyRevenue(from, to);
      byKind.value = await _repo.revenueByKind(from, to);
      byMethod.value = await _repo.revenueByMethod(from, to);
      expenseByCategory.value = await _repo.expensesByCategory(from, to);
      revenue.value = await _repo.revenueBetween(from, to);
      expenseTotal.value = await _repo.expensesBetween(from, to);
      outstanding.value = await _repo.outstandingBalance();
    } finally {
      loading.value = false;
    }
  }

  double get net => revenue.value - expenseTotal.value;

  double get margin =>
      revenue.value == 0 ? 0 : (net / revenue.value) * 100;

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

  Future<void> setKindFilter(PaymentKind? k) async {
    kindFilter.value = k;
    await load();
  }

  Future<void> addExpense(Expense e) async {
    await _repo.addExpense(e);
    await load();
    Ui.success('Depense enregistree.');
  }

  Future<void> updateExpense(Expense e) async {
    await _repo.updateExpense(e);
    await load();
    Ui.success('Depense mise a jour.');
  }

  Future<void> deleteExpense(Expense e) async {
    final bool ok = await Ui.confirm(
      title: 'Supprimer la depense',
      message: '« ${e.label} » sera retiree du calcul du resultat.',
      confirmLabel: 'Supprimer',
      danger: true,
    );
    if (!ok) return;
    await _repo.deleteExpense(e.id!);
    await load();
  }

  Future<void> addManualPayment(Payment p) async {
    await _repo.addPayment(p);
    await load();
    Ui.success('Encaissement enregistre.');
  }

  Future<void> deletePayment(Payment p) async {
    final bool ok = await Ui.confirm(
      title: 'Supprimer l\'encaissement',
      message:
          'Cette recette de ${p.amount} sera retiree des statistiques. '
          'A n\'utiliser qu\'en cas d\'erreur de saisie.',
      confirmLabel: 'Supprimer',
      danger: true,
    );
    if (!ok) return;
    await _repo.deletePayment(p.id!);
    await load();
  }
}
