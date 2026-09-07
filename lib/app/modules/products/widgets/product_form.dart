import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/product.dart';
import '../controllers/products_controller.dart';

/// Creation / modification d'un article de la boutique.
class ProductForm extends StatefulWidget {
  const ProductForm({super.key, required this.controller, this.existing});

  final ProductsController controller;
  final Product? existing;

  static Future<void> open(ProductsController c, {Product? existing}) =>
      Ui.form<void>(ProductForm(controller: c, existing: existing), width: 600);

  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _cost;
  late final TextEditingController _stock;
  late final TextEditingController _minStock;
  late final TextEditingController _unit;
  late final TextEditingController _barcode;

  late String _category;
  late bool _trackStock;
  late int _color;
  bool _saving = false;

  static const List<int> _palette = <int>[
    0xFF4C8DFF,
    0xFF17C964,
    0xFF9B5CFF,
    0xFFF5A524,
    0xFF00C2B2,
    0xFFF3465B,
    0xFFFF5A1F,
    0xFF8C9BAD,
  ];

  @override
  void initState() {
    super.initState();
    final Product? p = widget.existing;
    _name = TextEditingController(text: p?.name ?? '');
    _price = TextEditingController(text: p?.price.toStringAsFixed(2) ?? '');
    _cost = TextEditingController(text: p?.cost.toStringAsFixed(2) ?? '');
    _stock = TextEditingController(text: Fmt.number(p?.stock ?? 0));
    _minStock = TextEditingController(text: Fmt.number(p?.minStock ?? 5));
    _unit = TextEditingController(text: p?.unit ?? 'piece');
    _barcode = TextEditingController(text: p?.barcode ?? '');
    _category = p?.category ?? AppConstants.productCategories.first;
    _trackStock = p?.trackStock ?? true;
    _color = p?.colorValue ?? _palette.first;
  }

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _name,
      _price,
      _cost,
      _stock,
      _minStock,
      _unit,
      _barcode,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  double get _priceValue => V.toDouble(_price.text);
  double get _costValue => V.toDouble(_cost.text);

  Future<void> _submit() async {
    if (_name.text.trim().isEmpty) {
      Ui.warn('Donnez un nom a l\'article.');
      return;
    }
    if (_priceValue <= 0) {
      Ui.warn('Le prix de vente doit etre superieur a zero.');
      return;
    }
    setState(() => _saving = true);

    final Product product = (widget.existing ??
            Product(name: '', category: _category, price: 0))
        .copyWith(
      name: _name.text.trim(),
      category: _category,
      price: _priceValue,
      cost: _costValue,
      stock: V.toDouble(_stock.text),
      minStock: V.toDouble(_minStock.text),
      unit: _unit.text.trim().isEmpty ? 'piece' : _unit.text.trim(),
      barcode: _barcode.text.trim(),
      trackStock: _trackStock,
      colorValue: _color,
    );

    await widget.controller.save(product);
    if (mounted) Get.back<void>();
  }

  @override
  Widget build(BuildContext context) {
    final double margin = _priceValue - _costValue;
    final double marginRate = _priceValue == 0 ? 0 : margin / _priceValue * 100;

    return Padding(
      padding: const EdgeInsets.all(26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DialogHeader(
            title: widget.existing == null ? 'Nouvel article' : 'Modifier l\'article',
            subtitle: 'Boissons, complements, snacks, textile ou accessoires',
            icon: Icons.inventory_2_rounded,
          ),
          const SizedBox(height: 22),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  FieldRow(
                    children: <Widget>[
                      Field(
                        label: 'NOM',
                        child: TextField(
                          controller: _name,
                          decoration: const InputDecoration(
                            hintText: 'Dose de whey (30 g)',
                          ),
                        ),
                      ),
                      Field(
                        label: 'CATEGORIE',
                        child: DropdownButtonFormField<String>(
                          initialValue: _category,
                          isExpanded: true,
                          items: AppConstants.productCategories
                              .map(
                                (String c) => DropdownMenuItem<String>(
                                  value: c,
                                  child: Text(c),
                                ),
                              )
                              .toList(),
                          onChanged: (String? v) => setState(
                            () => _category = v ?? _category,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FieldRow(
                    children: <Widget>[
                      Field(
                        label: 'PRIX DE VENTE',
                        child: TextField(
                          controller: _price,
                          inputFormatters: decimalInput,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(suffixText: Fmt.currency),
                        ),
                      ),
                      Field(
                        label: 'PRIX D\'ACHAT',
                        hint: 'Sert au calcul de la marge.',
                        child: TextField(
                          controller: _cost,
                          inputFormatters: decimalInput,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(suffixText: Fmt.currency),
                        ),
                      ),
                      Field(
                        label: 'UNITE',
                        child: TextField(
                          controller: _unit,
                          decoration: const InputDecoration(
                            hintText: 'piece, dose, bouteille...',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: context.palette.cardAlt,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(Icons.calculate_outlined, size: 16),
                        const SizedBox(width: 10),
                        Text(
                          'Marge unitaire : ${Fmt.money(margin)} '
                          '(${marginRate.toStringAsFixed(0)} %)',
                          style: context.texts.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Switch(
                        value: _trackStock,
                        onChanged: (bool v) => setState(() => _trackStock = v),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Suivre le stock de cet article',
                          style: context.texts.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                  if (_trackStock) ...<Widget>[
                    const SizedBox(height: 12),
                    FieldRow(
                      children: <Widget>[
                        Field(
                          label: 'STOCK',
                          child: TextField(
                            controller: _stock,
                            inputFormatters: decimalInput,
                          ),
                        ),
                        Field(
                          label: 'SEUIL D\'ALERTE',
                          hint: 'Declenche l\'alerte de reapprovisionnement.',
                          child: TextField(
                            controller: _minStock,
                            inputFormatters: decimalInput,
                          ),
                        ),
                        Field(
                          label: 'CODE-BARRES',
                          child: TextField(
                            controller: _barcode,
                            decoration: const InputDecoration(
                              hintText: 'facultatif',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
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

/// Entree / sortie de stock manuelle.
class StockAdjustDialog extends StatefulWidget {
  const StockAdjustDialog({
    super.key,
    required this.controller,
    required this.product,
  });

  final ProductsController controller;
  final Product product;

  static Future<void> open(ProductsController c, Product p) => Ui.form<void>(
        StockAdjustDialog(controller: c, product: p),
        width: 460,
      );

  @override
  State<StockAdjustDialog> createState() => _StockAdjustDialogState();
}

class _StockAdjustDialogState extends State<StockAdjustDialog> {
  final TextEditingController _qty = TextEditingController(text: '1');
  final TextEditingController _reason = TextEditingController();
  bool _incoming = true;

  @override
  void dispose() {
    _qty.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final double q = V.toDouble(_qty.text);
    if (q <= 0) {
      Ui.warn('Saisissez une quantite superieure a zero.');
      return;
    }
    await widget.controller.adjustStock(
      widget.product,
      _incoming ? q : -q,
      _reason.text.trim().isEmpty
          ? (_incoming ? 'Reassort' : 'Sortie manuelle')
          : _reason.text.trim(),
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
          DialogHeader(
            title: 'Mouvement de stock',
            subtitle:
                '${widget.product.name} · stock actuel ${Fmt.number(widget.product.stock)} ${widget.product.unit}',
            icon: Icons.swap_vert_rounded,
          ),
          const SizedBox(height: 22),
          Align(
            alignment: Alignment.centerLeft,
            child: SegmentedFilter<bool>(
              value: _incoming,
              onChanged: (bool v) => setState(() => _incoming = v),
              items: const <bool, String>{
                true: 'Entree (reassort)',
                false: 'Sortie (perte, offert)',
              },
            ),
          ),
          const SizedBox(height: 16),
          Field(
            label: 'QUANTITE',
            child: TextField(
              controller: _qty,
              autofocus: true,
              inputFormatters: decimalInput,
              decoration: InputDecoration(suffixText: widget.product.unit),
            ),
          ),
          const SizedBox(height: 14),
          Field(
            label: 'MOTIF',
            child: TextField(
              controller: _reason,
              decoration: const InputDecoration(
                hintText: 'Livraison fournisseur, casse, offert...',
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
                label: const Text('Valider'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
