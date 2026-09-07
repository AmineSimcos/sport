import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/charts.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../data/models/payment.dart';
import '../../../data/models/stats.dart';
import '../controllers/finance_controller.dart';

/// Suivi des recettes, des depenses et du resultat.
class FinanceView extends GetView<FinanceController> {
  const FinanceView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => LoadingOverlay(
        loading: controller.loading.value,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: <Widget>[
            PageHeader(
              title: 'Finances',
              subtitle: 'Recettes, depenses et resultat de la salle',
              actions: <Widget>[
                OutlinedButton.icon(
                  onPressed: () => ExpenseForm.open(controller),
                  icon: const Icon(Icons.remove_circle_outline_rounded, size: 16),
                  label: const Text('Ajouter une depense'),
                ),
                FilledButton.icon(
                  onPressed: () => ManualPaymentForm.open(controller),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Encaissement manuel'),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _PeriodBar(),
            const SizedBox(height: 16),
            _Summary(),
            const SizedBox(height: 16),
            SectionCard(
              title: 'Recettes et depenses',
              subtitle: 'Evolution jour par jour sur la periode',
              icon: Icons.show_chart_rounded,
              height: 320,
              child: TimeSeriesChart(
                points: controller.series,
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
                  child: SectionCard(
                    title: 'Origine des recettes',
                    subtitle: 'Abonnements, boutique et autres',
                    icon: Icons.pie_chart_rounded,
                    height: 300,
                    child: DonutChart(
                      values: controller.byKind,
                      centerLabel: 'Recettes',
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: SectionCard(
                    title: 'Moyens de paiement',
                    subtitle: 'Repartition des encaissements',
                    icon: Icons.credit_card_rounded,
                    height: 300,
                    child: DonutChart(
                      values: controller.byMethod,
                      centerLabel: 'Total',
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: SectionCard(
                    title: 'Postes de depense',
                    subtitle: 'Ou part l\'argent',
                    icon: Icons.receipt_rounded,
                    height: 300,
                    child: DonutChart(
                      values: controller.expenseByCategory,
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
                Expanded(flex: 6, child: _PaymentsCard()),
                const SizedBox(width: 16),
                Expanded(flex: 5, child: _ExpensesCard()),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodBar extends GetView<FinanceController> {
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

class _Summary extends GetView<FinanceController> {
  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Row(
        children: <Widget>[
          Expanded(
            child: StatCard(
              label: 'Recettes',
              value: Fmt.money(controller.revenue.value),
              icon: Icons.trending_up_rounded,
              color: AppColors.success,
              footnote: '${controller.payments.length} encaissement(s)',
              spark: controller.series
                  .map((TimePoint e) => e.value)
                  .toList(),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: StatCard(
              label: 'Depenses',
              value: Fmt.money(controller.expenseTotal.value),
              icon: Icons.trending_down_rounded,
              color: AppColors.danger,
              footnote: '${controller.expenses.length} depense(s)',
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: StatCard(
              label: 'Resultat net',
              value: Fmt.money(controller.net),
              icon: Icons.account_balance_rounded,
              color: controller.net >= 0 ? AppColors.success : AppColors.danger,
              footnote: 'Marge ${controller.margin.toStringAsFixed(0)} %',
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: StatCard(
              label: 'Impayes en cours',
              value: Fmt.money(controller.outstanding.value),
              icon: Icons.request_quote_rounded,
              color: AppColors.warning,
              footnote: 'Soldes d\'abonnements a encaisser',
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentsCard extends GetView<FinanceController> {
  @override
  Widget build(BuildContext context) {
    return Obx(
      () => SectionCard(
        title: 'Journal des encaissements',
        subtitle: '${controller.payments.length} operation(s) sur la periode',
        icon: Icons.payments_rounded,
        height: 420,
        actions: <Widget>[
          SizedBox(
            width: 170,
            child: DropdownButtonFormField<PaymentKind?>(
              initialValue: controller.kindFilter.value,
              isExpanded: true,
              hint: const Text('Toutes origines'),
              items: <DropdownMenuItem<PaymentKind?>>[
                const DropdownMenuItem<PaymentKind?>(
                  child: Text('Toutes origines'),
                ),
                ...PaymentKind.values.map(
                  (PaymentKind k) => DropdownMenuItem<PaymentKind?>(
                    value: k,
                    child: Text(k.label),
                  ),
                ),
              ],
              onChanged: controller.setKindFilter,
            ),
          ),
        ],
        child: controller.payments.isEmpty
            ? const EmptyState(
                icon: Icons.receipt_long_rounded,
                title: 'Aucun encaissement',
                message: 'Aucune recette sur la periode selectionnee.',
                compact: true,
              )
            : ListView.separated(
                padding: EdgeInsets.zero,
                itemCount: controller.payments.length,
                separatorBuilder: (_, __) => Divider(
                  height: 12,
                  color: context.palette.border.withValues(alpha: .5),
                ),
                itemBuilder: (BuildContext context, int i) {
                  final Payment p = controller.payments[i];
                  final Color color = switch (p.kind) {
                    PaymentKind.subscription => AppColors.primary,
                    PaymentKind.pos => AppColors.info,
                    PaymentKind.other => AppColors.violet,
                  };
                  return Row(
                    children: <Widget>[
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: .14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          switch (p.kind) {
                            PaymentKind.subscription =>
                              Icons.card_membership_rounded,
                            PaymentKind.pos => Icons.shopping_bag_rounded,
                            PaymentKind.other => Icons.attach_money_rounded,
                          },
                          size: 15,
                          color: color,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              p.label ?? p.kind.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.texts.titleSmall,
                            ),
                            Text(
                              '${p.memberName ?? 'Client de passage'} · ${p.method.label}',
                              style: context.texts.bodySmall
                                  ?.copyWith(fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            Fmt.money(p.amount),
                            style: context.texts.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            Fmt.dateTime(p.paidAt),
                            style: context.texts.bodySmall
                                ?.copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                      IconAction(
                        icon: Icons.delete_outline_rounded,
                        tooltip: 'Supprimer',
                        color: AppColors.danger,
                        onPressed: () => controller.deletePayment(p),
                        size: 15,
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }
}

class _ExpensesCard extends GetView<FinanceController> {
  @override
  Widget build(BuildContext context) {
    return Obx(
      () => SectionCard(
        title: 'Depenses',
        subtitle: 'Charges de la periode',
        icon: Icons.receipt_rounded,
        height: 420,
        actions: <Widget>[
          IconAction(
            icon: Icons.add_rounded,
            tooltip: 'Ajouter une depense',
            onPressed: () => ExpenseForm.open(controller),
          ),
        ],
        child: controller.expenses.isEmpty
            ? const EmptyState(
                icon: Icons.savings_outlined,
                title: 'Aucune depense',
                message: 'Enregistrez vos charges pour suivre le resultat net.',
                compact: true,
              )
            : ListView.separated(
                padding: EdgeInsets.zero,
                itemCount: controller.expenses.length,
                separatorBuilder: (_, __) => Divider(
                  height: 12,
                  color: context.palette.border.withValues(alpha: .5),
                ),
                itemBuilder: (BuildContext context, int i) {
                  final Expense e = controller.expenses[i];
                  return Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(e.label, style: context.texts.titleSmall),
                            Text(
                              '${e.category} · ${Fmt.date(e.spentAt)}',
                              style: context.texts.bodySmall
                                  ?.copyWith(fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '- ${Fmt.money(e.amount)}',
                        style: context.texts.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.danger,
                        ),
                      ),
                      IconAction(
                        icon: Icons.edit_outlined,
                        tooltip: 'Modifier',
                        onPressed: () =>
                            ExpenseForm.open(controller, existing: e),
                        size: 15,
                      ),
                      IconAction(
                        icon: Icons.delete_outline_rounded,
                        tooltip: 'Supprimer',
                        color: AppColors.danger,
                        onPressed: () => controller.deleteExpense(e),
                        size: 15,
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }
}

/// Saisie d'une depense.
class ExpenseForm extends StatefulWidget {
  const ExpenseForm({super.key, required this.controller, this.existing});

  final FinanceController controller;
  final Expense? existing;

  static Future<void> open(FinanceController c, {Expense? existing}) =>
      Ui.form<void>(ExpenseForm(controller: c, existing: existing), width: 480);

  @override
  State<ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<ExpenseForm> {
  late final TextEditingController _label;
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late String _category;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final Expense? e = widget.existing;
    _label = TextEditingController(text: e?.label ?? '');
    _amount = TextEditingController(text: e?.amount.toStringAsFixed(2) ?? '');
    _note = TextEditingController(text: e?.note ?? '');
    _category = e?.category ?? AppConstants.expenseCategories.first;
    _date = e?.spentAt ?? DateTime.now();
  }

  @override
  void dispose() {
    _label.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_label.text.trim().isEmpty) {
      Ui.warn('Donnez un libelle a la depense.');
      return;
    }
    final double amount = V.toDouble(_amount.text);
    if (amount <= 0) {
      Ui.warn('Le montant doit etre superieur a zero.');
      return;
    }
    final Expense e = Expense(
      id: widget.existing?.id,
      label: _label.text.trim(),
      category: _category,
      amount: amount,
      note: _note.text.trim(),
      spentAt: _date,
    );
    if (widget.existing == null) {
      await widget.controller.addExpense(e);
    } else {
      await widget.controller.updateExpense(e);
    }
    if (mounted) Get.back<void>();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DialogHeader(
            title: widget.existing == null
                ? 'Nouvelle depense'
                : 'Modifier la depense',
            subtitle: 'Loyer, salaires, achats de stock, entretien...',
            icon: Icons.receipt_rounded,
          ),
          const SizedBox(height: 22),
          Field(
            label: 'LIBELLE',
            child: TextField(
              controller: _label,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'Loyer du local'),
            ),
          ),
          const SizedBox(height: 14),
          FieldRow(
            children: <Widget>[
              Field(
                label: 'MONTANT',
                child: TextField(
                  controller: _amount,
                  inputFormatters: decimalInput,
                  decoration: InputDecoration(suffixText: Fmt.currency),
                ),
              ),
              Field(
                label: 'CATEGORIE',
                child: DropdownButtonFormField<String>(
                  initialValue: _category,
                  isExpanded: true,
                  items: AppConstants.expenseCategories
                      .map(
                        (String c) => DropdownMenuItem<String>(
                          value: c,
                          child: Text(c, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (String? v) =>
                      setState(() => _category = v ?? _category),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Field(
            label: 'DATE',
            child: InkWell(
              onTap: () async {
                final DateTime? d = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                );
                if (d != null) setState(() => _date = d);
              },
              borderRadius: BorderRadius.circular(14),
              child: InputDecorator(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.event_rounded, size: 17),
                ),
                child: Text(Fmt.date(_date)),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Field(
            label: 'NOTE',
            child: TextField(
              controller: _note,
              decoration: const InputDecoration(hintText: 'facultatif'),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              OutlinedButton(
                onPressed: () => Get.back<void>(),
                child: const Text('Annuler'),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.check_rounded, size: 17),
                label: const Text('Enregistrer'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Encaissement libre (cours particulier, location, don...).
class ManualPaymentForm extends StatefulWidget {
  const ManualPaymentForm({super.key, required this.controller});

  final FinanceController controller;

  static Future<void> open(FinanceController c) =>
      Ui.form<void>(ManualPaymentForm(controller: c), width: 460);

  @override
  State<ManualPaymentForm> createState() => _ManualPaymentFormState();
}

class _ManualPaymentFormState extends State<ManualPaymentForm> {
  final TextEditingController _label = TextEditingController();
  final TextEditingController _amount = TextEditingController();
  PaymentMethod _method = PaymentMethod.cash;
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _label.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final double amount = V.toDouble(_amount.text);
    if (amount <= 0) {
      Ui.warn('Le montant doit etre superieur a zero.');
      return;
    }
    await widget.controller.addManualPayment(
      Payment(
        amount: amount,
        method: _method,
        kind: PaymentKind.other,
        label: _label.text.trim().isEmpty
            ? 'Encaissement divers'
            : _label.text.trim(),
        paidAt: _date,
      ),
    );
    if (mounted) Get.back<void>();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const DialogHeader(
            title: 'Encaissement manuel',
            subtitle: 'Cours particulier, location, evenement...',
            icon: Icons.attach_money_rounded,
          ),
          const SizedBox(height: 22),
          Field(
            label: 'LIBELLE',
            child: TextField(
              controller: _label,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Cours particulier de boxe',
              ),
            ),
          ),
          const SizedBox(height: 14),
          FieldRow(
            children: <Widget>[
              Field(
                label: 'MONTANT',
                child: TextField(
                  controller: _amount,
                  inputFormatters: decimalInput,
                  decoration: InputDecoration(suffixText: Fmt.currency),
                ),
              ),
              Field(
                label: 'MOYEN',
                child: DropdownButtonFormField<PaymentMethod>(
                  initialValue: _method,
                  items: PaymentMethod.values
                      .map(
                        (PaymentMethod m) => DropdownMenuItem<PaymentMethod>(
                          value: m,
                          child: Text(m.label),
                        ),
                      )
                      .toList(),
                  onChanged: (PaymentMethod? m) =>
                      setState(() => _method = m ?? PaymentMethod.cash),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Field(
            label: 'DATE',
            child: InkWell(
              onTap: () async {
                final DateTime? d = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                );
                if (d != null) setState(() => _date = d);
              },
              borderRadius: BorderRadius.circular(14),
              child: InputDecorator(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.event_rounded, size: 17),
                ),
                child: Text(Fmt.date(_date)),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              OutlinedButton(
                onPressed: () => Get.back<void>(),
                child: const Text('Annuler'),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.check_rounded, size: 17),
                label: const Text('Enregistrer'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
