import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/member_avatar.dart';
import '../../../data/models/member_view.dart';
import '../../../data/models/product.dart';
import '../../../data/models/sale.dart';
import '../controllers/pos_controller.dart';

/// Point de vente : boissons, complements, textile et accessoires.
class PosView extends GetView<PosController> {
  const PosView({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(flex: 7, child: _Catalog()),
          const SizedBox(width: 16),
          SizedBox(width: 400, child: _Cart()),
        ],
      ),
    );
  }
}

class _Catalog extends GetView<PosController> {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PageHeader(
          title: 'Caisse',
          subtitle: 'Vente de complements, boissons et equipements',
          actions: <Widget>[
            OutlinedButton.icon(
              onPressed: controller.load,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Actualiser'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            SearchField(
              width: 300,
              hint: 'Rechercher un article...',
              onChanged: controller.setSearch,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Obx(
                () => SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: controller.categories.map((String c) {
                      final bool active = controller.category.value == c;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c),
                          selected: active,
                          onSelected: (_) => controller.setCategory(c),
                          showCheckmark: false,
                          selectedColor: AppColors.primarySoft,
                          side: BorderSide(
                            color: active
                                ? AppColors.primary.withValues(alpha: .5)
                                : context.palette.border,
                          ),
                          labelStyle: TextStyle(
                            fontSize: 12.5,
                            fontWeight:
                                active ? FontWeight.w700 : FontWeight.w500,
                            color: active
                                ? AppColors.primary
                                : context.palette.textMuted,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: Obx(() {
            final List<Product> items = controller.visibleProducts;
            if (items.isEmpty) {
              return const EmptyState(
                icon: Icons.inventory_2_outlined,
                title: 'Aucun article',
                message: 'Ajoutez des produits depuis l\'onglet Boutique & stock.',
              );
            }
            return LayoutBuilder(
              builder: (BuildContext context, BoxConstraints c) {
                final int columns = (c.maxWidth / 190).floor().clamp(2, 8);
                return GridView.builder(
                  padding: EdgeInsets.zero,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: 132,
                  ),
                  itemCount: items.length,
                  itemBuilder: (BuildContext context, int i) =>
                      _ProductTile(product: items[i]),
                );
              },
            );
          }),
        ),
      ],
    );
  }
}

class _ProductTile extends GetView<PosController> {
  const _ProductTile({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final Color color = Color(product.colorValue);
    final bool out = product.isOutOfStock;

    return AppCard(
      padding: const EdgeInsets.all(13),
      onTap: out ? null : () => controller.add(product),
      borderColor: out ? null : color.withValues(alpha: .25),
      child: Opacity(
        opacity: out ? .45 : 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    _iconFor(product.category),
                    size: 15,
                    color: color,
                  ),
                ),
                const Spacer(),
                if (product.trackStock)
                  Text(
                    out ? 'Rupture' : '${Fmt.number(product.stock)} ${product.unit}',
                    style: context.texts.labelSmall?.copyWith(
                      color: out
                          ? AppColors.danger
                          : product.isLowStock
                              ? AppColors.warning
                              : null,
                    ),
                  ),
              ],
            ),
            const Spacer(),
            Text(
              product.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.texts.titleSmall,
            ),
            const SizedBox(height: 6),
            Text(
              Fmt.money(product.price),
              style: context.texts.titleMedium?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }

  static IconData _iconFor(String category) => switch (category) {
        'Boissons' => Icons.local_drink_rounded,
        'Complements' => Icons.science_rounded,
        'Snacks' => Icons.cookie_rounded,
        'Vetements' => Icons.checkroom_rounded,
        'Accessoires' => Icons.sports_gymnastics_rounded,
        _ => Icons.category_rounded,
      };
}

class _Cart extends GetView<PosController> {
  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 12, 12),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Obx(
                    () => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text('Panier', style: context.texts.titleLarge),
                        Text(
                          '${controller.itemCount} article(s)',
                          style: context.texts.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
                IconAction(
                  icon: Icons.delete_sweep_outlined,
                  tooltip: 'Vider le panier',
                  onPressed: controller.clearCart,
                ),
              ],
            ),
          ),
          const _CustomerPicker(),
          Divider(color: p.border, height: 1),
          Expanded(
            child: Obx(() {
              if (controller.cart.isEmpty) {
                return const EmptyState(
                  icon: Icons.shopping_cart_outlined,
                  title: 'Panier vide',
                  message: 'Cliquez sur un article pour l\'ajouter.',
                  compact: true,
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                itemCount: controller.cart.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (BuildContext context, int i) {
                  final SaleItem item = controller.cart[i];
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: p.cardAlt.withValues(alpha: .5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.texts.titleSmall,
                              ),
                              Text(
                                Fmt.money(item.unitPrice),
                                style: context.texts.bodySmall
                                    ?.copyWith(fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                        _QtyStepper(index: i, item: item),
                        SizedBox(
                          width: 74,
                          child: Text(
                            Fmt.money(item.total),
                            textAlign: TextAlign.right,
                            style: context.texts.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconAction(
                          icon: Icons.close_rounded,
                          tooltip: 'Retirer',
                          onPressed: () => controller.removeAt(i),
                          size: 14,
                        ),
                      ],
                    ),
                  );
                },
              );
            }),
          ),
          const _CheckoutPanel(),
        ],
      ),
    );
  }
}

class _QtyStepper extends GetView<PosController> {
  const _QtyStepper({required this.index, required this.item});

  final int index;
  final SaleItem item;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        IconAction(
          icon: Icons.remove_rounded,
          tooltip: 'Retirer un',
          onPressed: () => controller.setQuantity(index, item.quantity - 1),
          size: 14,
        ),
        SizedBox(
          width: 26,
          child: Text(
            Fmt.number(item.quantity),
            textAlign: TextAlign.center,
            style: context.texts.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        IconAction(
          icon: Icons.add_rounded,
          tooltip: 'Ajouter un',
          onPressed: () => controller.setQuantity(index, item.quantity + 1),
          size: 14,
        ),
      ],
    );
  }
}

class _CustomerPicker extends StatefulWidget {
  const _CustomerPicker();

  @override
  State<_CustomerPicker> createState() => _CustomerPickerState();
}

class _CustomerPickerState extends State<_CustomerPicker> {
  final TextEditingController _field = TextEditingController();

  PosController get controller => Get.find<PosController>();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final AppPalette p = context.palette;
      if (controller.customer.value != null) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          child: Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: AppColors.infoSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.info.withValues(alpha: .3)),
            ),
            child: Row(
              children: <Widget>[
                MemberAvatar(member: controller.customer.value!, size: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    controller.customer.value!.fullName,
                    style: context.texts.titleSmall,
                  ),
                ),
                IconAction(
                  icon: Icons.close_rounded,
                  tooltip: 'Detacher',
                  onPressed: () {
                    controller.detachMember();
                    _field.clear();
                  },
                  size: 14,
                ),
              ],
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Column(
          children: <Widget>[
            TextField(
              controller: _field,
              onChanged: controller.searchMember,
              decoration: const InputDecoration(
                hintText: 'Associer un adherent (facultatif)',
                prefixIcon: Icon(Icons.person_search_rounded, size: 18),
              ),
            ),
            if (controller.memberResults.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 6),
                constraints: const BoxConstraints(maxHeight: 170),
                decoration: BoxDecoration(
                  color: p.cardAlt,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border),
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: controller.memberResults.length,
                  itemBuilder: (BuildContext context, int i) {
                    final MemberView v = controller.memberResults[i];
                    return ListTile(
                      dense: true,
                      leading: MemberAvatar(member: v.member, size: 28),
                      title: Text(
                        v.member.fullName,
                        style: context.texts.bodyMedium,
                      ),
                      subtitle: Text(
                        v.member.code,
                        style: context.texts.bodySmall,
                      ),
                      onTap: () {
                        controller.attachMember(v.member);
                        _field.text = v.member.fullName;
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      );
    });
  }
}

class _CheckoutPanel extends StatefulWidget {
  const _CheckoutPanel();

  @override
  State<_CheckoutPanel> createState() => _CheckoutPanelState();
}

class _CheckoutPanelState extends State<_CheckoutPanel> {
  final TextEditingController _discount = TextEditingController();
  final TextEditingController _received = TextEditingController();

  PosController get controller => Get.find<PosController>();

  @override
  void dispose() {
    _discount.dispose();
    _received.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.cardAlt.withValues(alpha: .45),
        border: Border(top: BorderSide(color: p.border)),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      child: Obx(
        () => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _discount,
                    inputFormatters: decimalInput,
                    onChanged: controller.setDiscount,
                    decoration: InputDecoration(
                      labelText: 'Remise',
                      suffixText: Fmt.currency,
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _received,
                    inputFormatters: decimalInput,
                    onChanged: controller.setReceived,
                    decoration: InputDecoration(
                      labelText: 'Recu',
                      suffixText: Fmt.currency,
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedFilter<PaymentMethod>(
              value: controller.method.value,
              onChanged: controller.setMethod,
              items: const <PaymentMethod, String>{
                PaymentMethod.cash: 'Especes',
                PaymentMethod.card: 'Carte',
                PaymentMethod.transfer: 'Virement',
              },
            ),
            const SizedBox(height: 14),
            _Line('Sous-total', Fmt.money(controller.subtotal)),
            if (controller.discount.value > 0)
              _Line('Remise', '- ${Fmt.money(controller.discount.value)}'),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text('TOTAL', style: context.texts.labelSmall),
                Text(
                  Fmt.money(controller.total),
                  style: context.texts.headlineSmall
                      ?.copyWith(color: AppColors.primary),
                ),
              ],
            ),
            if (controller.received.value > 0)
              _Line('A rendre', Fmt.money(controller.change)),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: controller.checkingOut.value
                        ? null
                        : () => controller.checkout(),
                    icon: const Icon(Icons.point_of_sale_rounded, size: 18),
                    label: const Text('Encaisser'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: controller.checkingOut.value
                        ? null
                        : () => controller.checkout(printReceipt: true),
                    icon: const Icon(Icons.print_rounded, size: 16),
                    label: const Text('Ticket'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(label, style: context.texts.bodySmall),
          Text(value, style: context.texts.bodyMedium),
        ],
      ),
    );
  }
}
