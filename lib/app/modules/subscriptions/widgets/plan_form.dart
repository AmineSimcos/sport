import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/plan.dart';
import '../controllers/subscriptions_controller.dart';

/// Creation / modification d'une formule du catalogue.
class PlanForm extends StatefulWidget {
  const PlanForm({super.key, required this.controller, this.existing});

  final SubscriptionsController controller;
  final Plan? existing;

  static Future<void> open(SubscriptionsController c, {Plan? existing}) =>
      Ui.form<void>(PlanForm(controller: c, existing: existing), width: 560);

  @override
  State<PlanForm> createState() => _PlanFormState();
}

class _PlanFormState extends State<PlanForm> {
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _days;
  late final TextEditingController _sessions;
  late final TextEditingController _description;

  late PlanType _type;
  String? _discipline;
  late int _color;
  bool _saving = false;

  static const List<int> _palette = <int>[
    0xFFFF5A1F,
    0xFF4C8DFF,
    0xFF17C964,
    0xFF9B5CFF,
    0xFFF5A524,
    0xFF00C2B2,
    0xFFF3465B,
    0xFF8C9BAD,
  ];

  @override
  void initState() {
    super.initState();
    final Plan? p = widget.existing;
    _name = TextEditingController(text: p?.name ?? '');
    _price = TextEditingController(text: p?.price.toStringAsFixed(2) ?? '');
    _days = TextEditingController(text: '${p?.durationDays ?? 30}');
    _sessions = TextEditingController(text: '${p?.sessionsCount ?? 10}');
    _description = TextEditingController(text: p?.description ?? '');
    _type = p?.type ?? PlanType.duration;
    _discipline = p?.discipline;
    _color = p?.colorValue ?? _palette.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _days.dispose();
    _sessions.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_name.text.trim().isEmpty) {
      Ui.warn('Donnez un nom a la formule.');
      return;
    }
    if (V.toDouble(_price.text) <= 0) {
      Ui.warn('Le prix doit etre superieur a zero.');
      return;
    }
    setState(() => _saving = true);

    final Plan plan = (widget.existing ??
            Plan(name: '', type: _type, price: 0))
        .copyWith(
      name: _name.text.trim(),
      type: _type,
      price: V.toDouble(_price.text),
      durationDays: _type == PlanType.duration ? V.toInt(_days.text, 30) : 0,
      sessionsCount: _type == PlanType.sessions
          ? V.toInt(_sessions.text, 10)
          : (_type == PlanType.dayPass ? 1 : 0),
      discipline: _discipline,
      description: _description.text.trim(),
      colorValue: _color,
    );

    await widget.controller.savePlan(plan);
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
                ? 'Nouvelle formule'
                : 'Modifier la formule',
            subtitle: 'Definit ce que l\'adherent achete et pour combien de temps',
            icon: Icons.sell_rounded,
          ),
          const SizedBox(height: 22),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Field(
                    label: 'NOM',
                    child: TextField(
                      controller: _name,
                      decoration: const InputDecoration(
                        hintText: 'Mensuel Musculation',
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Field(
                    label: 'TYPE DE FORMULE',
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SegmentedFilter<PlanType>(
                        value: _type,
                        onChanged: (PlanType t) => setState(() => _type = t),
                        items: <PlanType, String>{
                          for (final PlanType t in PlanType.values)
                            t: switch (t) {
                              PlanType.duration => 'Duree',
                              PlanType.sessions => 'Carnet',
                              PlanType.dayPass => 'Seance',
                            },
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FieldRow(
                    children: <Widget>[
                      Field(
                        label: 'PRIX',
                        child: TextField(
                          controller: _price,
                          inputFormatters: decimalInput,
                          decoration: InputDecoration(
                            suffixText: Fmt.currency,
                          ),
                        ),
                      ),
                      if (_type == PlanType.duration)
                        Field(
                          label: 'DUREE (JOURS)',
                          hint: '30 = mensuel, 90 = trimestre, 365 = annuel',
                          child: TextField(
                            controller: _days,
                            inputFormatters: integerInput,
                          ),
                        ),
                      if (_type == PlanType.sessions)
                        Field(
                          label: 'NOMBRE DE SEANCES',
                          child: TextField(
                            controller: _sessions,
                            inputFormatters: integerInput,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Field(
                    label: 'DISCIPLINE (FACULTATIF)',
                    child: DropdownButtonFormField<String>(
                      initialValue: _discipline,
                      isExpanded: true,
                      hint: const Text('Toutes disciplines'),
                      items: <DropdownMenuItem<String>>[
                        const DropdownMenuItem<String>(
                          child: Text('Toutes disciplines'),
                        ),
                        ...AppConstants.disciplines.map(
                          (String d) => DropdownMenuItem<String>(
                            value: d,
                            child: Text(d, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                      ],
                      onChanged: (String? v) => setState(() => _discipline = v),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Field(
                    label: 'DESCRIPTION',
                    child: TextField(
                      controller: _description,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        hintText: 'Ce que comprend la formule',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('COULEUR', style: context.texts.labelSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    children: _palette
                        .map(
                          (int c) => InkWell(
                            onTap: () => setState(() => _color = c),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: Color(c),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _color == c
                                      ? context.palette.text
                                      : Colors.transparent,
                                  width: 2.4,
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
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
                label: const Text('Enregistrer'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Carte d'une formule dans le catalogue.
class PlanCard extends StatelessWidget {
  const PlanCard({
    super.key,
    required this.plan,
    required this.sales,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });

  final Plan plan;
  final int sales;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Color color = Color(plan.colorValue);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: plan.isActive ? color.withValues(alpha: .35) : p.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  switch (plan.type) {
                    PlanType.duration => Icons.calendar_month_rounded,
                    PlanType.sessions => Icons.confirmation_number_rounded,
                    PlanType.dayPass => Icons.today_rounded,
                  },
                  size: 17,
                  color: color,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  plan.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.titleMedium,
                ),
              ),
              if (!plan.isActive)
                Text('Inactive', style: context.texts.labelSmall),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Text(
                Fmt.money(plan.price),
                style: context.texts.headlineSmall?.copyWith(color: color),
              ),
              const SizedBox(width: 8),
              Text(plan.contentLabel, style: context.texts.bodySmall),
            ],
          ),
          if (plan.description?.isNotEmpty == true) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              plan.description!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.texts.bodySmall,
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Icon(Icons.groups_rounded, size: 14, color: p.textMuted),
              const SizedBox(width: 6),
              Text('$sales vendus', style: context.texts.bodySmall),
              const Spacer(),
              IconAction(
                icon: Icons.edit_outlined,
                tooltip: 'Modifier',
                onPressed: onEdit,
                size: 15,
              ),
              IconAction(
                icon: plan.isActive
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                tooltip: plan.isActive ? 'Desactiver' : 'Activer',
                onPressed: onToggle,
                size: 15,
              ),
              IconAction(
                icon: Icons.delete_outline_rounded,
                tooltip: 'Supprimer',
                color: AppColors.danger,
                onPressed: onDelete,
                size: 15,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
