import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/member_avatar.dart';
import '../../../data/models/member.dart';
import '../../../data/models/member_view.dart';
import '../../../data/models/plan.dart';
import '../../../data/models/subscription.dart';
import '../controllers/subscriptions_controller.dart';

/// Vente d'une formule a un adherent.
class SubscriptionForm extends StatefulWidget {
  const SubscriptionForm({super.key, required this.controller, this.member});

  final SubscriptionsController controller;

  /// Adherent pre-selectionne (depuis sa fiche) ; sinon on le recherche.
  final Member? member;

  static Future<void> open(
    SubscriptionsController c, {
    Member? member,
  }) =>
      Ui.form<void>(
        SubscriptionForm(controller: c, member: member),
        width: 680,
      );

  @override
  State<SubscriptionForm> createState() => _SubscriptionFormState();
}

class _SubscriptionFormState extends State<SubscriptionForm> {
  final TextEditingController _search = TextEditingController();
  final TextEditingController _price = TextEditingController();
  final TextEditingController _paid = TextEditingController();
  final TextEditingController _note = TextEditingController();

  Member? _member;
  Plan? _plan;
  DateTime _start = DateTime.now();
  PaymentMethod _method = PaymentMethod.cash;
  bool _saving = false;
  List<MemberView> _results = const <MemberView>[];

  @override
  void initState() {
    super.initState();
    _member = widget.member;
  }

  @override
  void dispose() {
    _search.dispose();
    _price.dispose();
    _paid.dispose();
    _note.dispose();
    super.dispose();
  }

  void _selectPlan(Plan p) {
    setState(() {
      _plan = p;
      _price.text = p.price.toStringAsFixed(2);
      _paid.text = p.price.toStringAsFixed(2);
    });
  }

  double get _priceValue => V.toDouble(_price.text);
  double get _paidValue => V.toDouble(_paid.text);

  /// Date de fin calculee, affichee avant validation pour lever tout doute.
  DateTime? get _endDate {
    final Plan? p = _plan;
    if (p == null) return null;
    if (p.type == PlanType.duration) {
      return _start.startOfDay.add(Duration(days: p.durationDays));
    }
    if (p.type == PlanType.dayPass) return _start.endOfDay;
    return null;
  }

  Future<void> _pickStart() async {
    final DateTime? d = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'Date de debut',
    );
    if (d != null) setState(() => _start = d);
  }

  Future<void> _submit() async {
    if (_member == null) {
      Ui.warn('Selectionnez d\'abord un adherent.');
      return;
    }
    if (_plan == null) {
      Ui.warn('Choisissez une formule.');
      return;
    }
    if (_priceValue <= 0) {
      Ui.warn('Le prix doit etre superieur a zero.');
      return;
    }
    if (_paidValue > _priceValue) {
      Ui.warn('Le montant encaisse depasse le prix de la formule.');
      return;
    }

    setState(() => _saving = true);
    final bool ok = await widget.controller.sell(
      member: _member!,
      plan: _plan!,
      start: _start,
      price: _priceValue,
      paid: _paidValue,
      method: _method,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    );
    if (mounted) {
      setState(() => _saving = false);
      if (ok) Get.back<void>();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Padding(
      padding: const EdgeInsets.all(26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const DialogHeader(
            title: 'Vendre une formule',
            subtitle: 'Abonnement mensuel, carnet de seances ou entree unique',
            icon: Icons.card_membership_rounded,
          ),
          const SizedBox(height: 22),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _memberSection(p),
                  const SizedBox(height: 20),
                  Text('FORMULE', style: context.texts.labelSmall),
                  const SizedBox(height: 10),
                  _planGrid(),
                  const SizedBox(height: 20),
                  FieldRow(
                    children: <Widget>[
                      Field(
                        label: 'DEBUT',
                        child: InkWell(
                          onTap: _pickStart,
                          borderRadius: BorderRadius.circular(14),
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              prefixIcon:
                                  Icon(Icons.event_rounded, size: 17),
                            ),
                            child: Text(Fmt.date(_start)),
                          ),
                        ),
                      ),
                      Field(
                        label: 'PRIX',
                        hint: 'Modifiable pour appliquer une remise.',
                        child: TextField(
                          controller: _price,
                          inputFormatters: decimalInput,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            suffixText: Fmt.currency,
                            prefixIcon: const Icon(
                              Icons.sell_outlined,
                              size: 17,
                            ),
                          ),
                        ),
                      ),
                      Field(
                        label: 'ENCAISSE MAINTENANT',
                        child: TextField(
                          controller: _paid,
                          inputFormatters: decimalInput,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            suffixText: Fmt.currency,
                            prefixIcon: const Icon(
                              Icons.payments_outlined,
                              size: 17,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FieldRow(
                    children: <Widget>[
                      Field(
                        label: 'MOYEN DE PAIEMENT',
                        child: DropdownButtonFormField<PaymentMethod>(
                          initialValue: _method,
                          items: PaymentMethod.values
                              .map(
                                (PaymentMethod m) =>
                                    DropdownMenuItem<PaymentMethod>(
                                  value: m,
                                  child: Text(m.label),
                                ),
                              )
                              .toList(),
                          onChanged: (PaymentMethod? m) =>
                              setState(() => _method = m ?? PaymentMethod.cash),
                        ),
                      ),
                      Field(
                        label: 'NOTE',
                        child: TextField(
                          controller: _note,
                          decoration: const InputDecoration(
                            hintText: 'facultatif',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _summary(p),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              OutlinedButton(
                onPressed: () => Get.back<void>(),
                child: const Text('Annuler'),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: _saving ? null : _submit,
                icon: const Icon(Icons.check_rounded, size: 17),
                label: const Text('Valider la vente'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _memberSection(AppPalette p) {
    if (_member != null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.cardAlt,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.border),
        ),
        child: Row(
          children: <Widget>[
            MemberAvatar(member: _member!, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(_member!.fullName, style: context.texts.titleSmall),
                  Text(_member!.code, style: context.texts.bodySmall),
                ],
              ),
            ),
            if (widget.member == null)
              TextButton(
                onPressed: () => setState(() {
                  _member = null;
                  _results = const <MemberView>[];
                }),
                child: const Text('Changer'),
              ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Field(
          label: 'ADHERENT',
          child: TextField(
            controller: _search,
            autofocus: true,
            onChanged: (String q) => setState(
              () => _results = widget.controller.searchMembers(q),
            ),
            decoration: const InputDecoration(
              hintText: 'Nom, code ou telephone...',
              prefixIcon: Icon(Icons.search_rounded, size: 18),
            ),
          ),
        ),
        if (_results.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(maxHeight: 210),
            decoration: BoxDecoration(
              color: p.cardAlt,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _results.length,
              itemBuilder: (BuildContext context, int i) {
                final MemberView v = _results[i];
                return ListTile(
                  dense: true,
                  leading: MemberAvatar(member: v.member, size: 32),
                  title: Text(
                    v.member.fullName,
                    style: context.texts.bodyMedium,
                  ),
                  subtitle: Text(
                    '${v.member.code} · ${v.subscription?.remainingLabel ?? 'sans formule'}',
                    style: context.texts.bodySmall,
                  ),
                  onTap: () => setState(() {
                    _member = v.member;
                    _results = const <MemberView>[];
                  }),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _planGrid() {
    final List<Plan> plans = widget.controller.activePlans;
    if (plans.isEmpty) {
      return const EmptyState(
        icon: Icons.sell_outlined,
        title: 'Aucune formule active',
        message: 'Creez au moins une formule dans l\'onglet Formules.',
        compact: true,
      );
    }
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: plans.map((Plan p) {
        final bool selected = _plan?.id == p.id;
        return SizedBox(
          width: 195,
          child: Material(
            color: selected
                ? Color(p.colorValue).withValues(alpha: .16)
                : context.palette.cardAlt.withValues(alpha: .55),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _selectPlan(p),
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected
                        ? Color(p.colorValue)
                        : context.palette.border,
                    width: selected ? 1.6 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Color(p.colorValue),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.texts.titleSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(p.contentLabel, style: context.texts.bodySmall),
                    const SizedBox(height: 6),
                    Text(
                      Fmt.money(p.price),
                      style: context.texts.titleMedium?.copyWith(
                        color: Color(p.colorValue),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _summary(AppPalette p) {
    final double balance = (_priceValue - _paidValue).clamp(0, double.infinity);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.cardAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Column(
        children: <Widget>[
          _row('Formule', _plan?.name ?? '—'),
          _row('Contenu', _plan?.contentLabel ?? '—'),
          _row(
            'Periode',
            _plan == null
                ? '—'
                : _plan!.type == PlanType.sessions
                    ? 'Sans limite de date'
                    : 'Du ${Fmt.date(_start)} au ${Fmt.date(_endDate)}',
          ),
          Divider(color: p.border, height: 20),
          _row('Prix', Fmt.money(_priceValue), strong: true),
          _row('Encaisse', Fmt.money(_paidValue)),
          _row(
            'Solde restant',
            Fmt.money(balance),
            color: balance > 0 ? AppColors.warning : AppColors.success,
            strong: true,
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value,
      {bool strong = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(label, style: context.texts.bodySmall),
          Text(
            value,
            style: (strong
                    ? context.texts.titleSmall
                    : context.texts.bodyMedium)
                ?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

/// Encaissement d'un solde restant sur un abonnement.
class SubscriptionPaymentDialog extends StatefulWidget {
  const SubscriptionPaymentDialog({
    super.key,
    required this.controller,
    required this.subscription,
  });

  final SubscriptionsController controller;
  final Subscription subscription;

  static Future<void> open(SubscriptionsController c, Subscription s) =>
      Ui.form<void>(
        SubscriptionPaymentDialog(controller: c, subscription: s),
        width: 460,
      );

  @override
  State<SubscriptionPaymentDialog> createState() =>
      _SubscriptionPaymentDialogState();
}

class _SubscriptionPaymentDialogState extends State<SubscriptionPaymentDialog> {
  late final TextEditingController _amount = TextEditingController(
    text: widget.subscription.balance.toStringAsFixed(2),
  );
  PaymentMethod _method = PaymentMethod.cash;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final double v = V.toDouble(_amount.text);
    if (v <= 0) {
      Ui.warn('Saisissez un montant superieur a zero.');
      return;
    }
    if (v > widget.subscription.balance + 0.01) {
      Ui.warn('Le montant depasse le solde restant.');
      return;
    }
    setState(() => _saving = true);
    await widget.controller.collect(widget.subscription, v, _method);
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
            title: 'Encaisser un solde',
            subtitle:
                '${widget.subscription.planName} · reste ${Fmt.money(widget.subscription.balance)}',
            icon: Icons.payments_rounded,
          ),
          const SizedBox(height: 22),
          Field(
            label: 'MONTANT',
            child: TextField(
              controller: _amount,
              autofocus: true,
              inputFormatters: decimalInput,
              decoration: InputDecoration(suffixText: Fmt.currency),
            ),
          ),
          const SizedBox(height: 14),
          Field(
            label: 'MOYEN DE PAIEMENT',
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
                onPressed: _saving ? null : _submit,
                icon: const Icon(Icons.check_rounded, size: 17),
                label: const Text('Encaisser'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
