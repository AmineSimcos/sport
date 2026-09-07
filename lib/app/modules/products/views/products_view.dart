import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../data/models/product.dart';
import '../../../data/models/sale.dart';
import '../../pos/controllers/pos_controller.dart';
import '../controllers/products_controller.dart';
import '../widgets/product_form.dart';

/// Catalogue boutique, stock et historique des ventes.
class ProductsView extends GetView<ProductsController> {
  const ProductsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          PageHeader(
            title: 'Boutique & stock',
            subtitle: 'Complements, boissons, textile et accessoires',
            actions: <Widget>[
              OutlinedButton.icon(
                onPressed: controller.load,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Actualiser'),
              ),
              FilledButton.icon(
                onPressed: () => ProductForm.open(controller),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Nouvel article'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _StockSummary(),
          const SizedBox(height: 16),
          Obx(
            // Une barre d'outils qui passe a la ligne : au-dessus de 1400 px
            // tout tient sur une ligne, en dessous les filtres descendent.
            () => Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                SegmentedFilter<ShopTab>(
                  value: controller.tab.value,
                  onChanged: controller.setTab,
                  items: const <ShopTab, String>{
                    ShopTab.catalog: 'Catalogue',
                    ShopTab.moves: 'Mouvements',
                    ShopTab.sales: 'Ventes',
                  },
                ),
                if (controller.tab.value == ShopTab.catalog) ...<Widget>[
                  SearchField(
                    width: 260,
                    hint: 'Rechercher un article...',
                    onChanged: controller.setQuery,
                  ),
                  _CategoryDropdown(),
                  OutlinedButton.icon(
                    onPressed: controller.toggleLowStock,
                    style: OutlinedButton.styleFrom(
                      foregroundColor:
                          controller.onlyLowStock.value ? AppColors.warning : null,
                      side: BorderSide(
                        color: controller.onlyLowStock.value
                            ? AppColors.warning
                            : context.palette.border,
                      ),
                    ),
                    icon: const Icon(Icons.warning_amber_rounded, size: 16),
                    label: Text('Sous seuil (${controller.lowStockCount})'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: Obx(
              () => LoadingOverlay(
                loading: controller.loading.value,
                child: switch (controller.tab.value) {
                  ShopTab.catalog => const _CatalogTab(),
                  ShopTab.moves => const _MovesTab(),
                  ShopTab.sales => const _SalesTab(),
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryDropdown extends GetView<ProductsController> {
  @override
  Widget build(BuildContext context) {
    return Obx(
      () => SizedBox(
        width: 180,
        child: DropdownButtonFormField<String>(
          initialValue: controller.category.value,
          isExpanded: true,
          items: controller.categories
              .map(
                (String c) => DropdownMenuItem<String>(
                  value: c,
                  child: Text(c, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (String? v) => controller.setCategory(v ?? 'Toutes'),
        ),
      ),
    );
  }
}

class _StockSummary extends GetView<ProductsController> {
  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Row(
        children: <Widget>[
          Expanded(
            child: StatCard(
              label: 'Articles au catalogue',
              value: '${controller.products.length}',
              icon: Icons.category_rounded,
              color: AppColors.info,
              footnote: '${controller.categories.length - 1} categories',
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: StatCard(
              label: 'Valeur du stock (achat)',
              value: Fmt.money(controller.stockCost.value),
              icon: Icons.warehouse_rounded,
              color: AppColors.violet,
              footnote:
                  'Valorise a la vente : ${Fmt.money(controller.stockRetail.value)}',
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: StatCard(
              label: 'Marge moyenne',
              value: '${controller.averageMargin.toStringAsFixed(0)} %',
              icon: Icons.percent_rounded,
              color: AppColors.success,
              footnote: 'Ponderee par le stock disponible',
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: StatCard(
              label: 'A reapprovisionner',
              value: '${controller.lowStockCount}',
              icon: Icons.warning_amber_rounded,
              color: AppColors.warning,
              footnote: '${controller.outOfStockCount} en rupture totale',
            ),
          ),
        ],
      ),
    );
  }
}

class _CatalogTab extends GetView<ProductsController> {
  const _CatalogTab();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final List<Product> items = controller.visible;
      if (items.isEmpty) {
        return EmptyState(
          icon: Icons.inventory_2_outlined,
          title: 'Aucun article',
          message: 'Ajoutez vos produits pour pouvoir les vendre a la caisse.',
          action: FilledButton.icon(
            onPressed: () => ProductForm.open(controller),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Nouvel article'),
          ),
        );
      }

      return AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: context.palette.border),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(flex: 4, child: Text('Article', style: context.texts.labelSmall)),
                  Expanded(flex: 2, child: Text('Categorie', style: context.texts.labelSmall)),
                  Expanded(flex: 2, child: Text('Achat', style: context.texts.labelSmall)),
                  Expanded(flex: 2, child: Text('Vente', style: context.texts.labelSmall)),
                  Expanded(flex: 2, child: Text('Marge', style: context.texts.labelSmall)),
                  Expanded(flex: 3, child: Text('Stock', style: context.texts.labelSmall)),
                  const SizedBox(width: 156),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, __) => Divider(
                  height: 1,
                  color: context.palette.border.withValues(alpha: .5),
                ),
                itemBuilder: (BuildContext context, int i) =>
                    _ProductRow(product: items[i]),
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _ProductRow extends GetView<ProductsController> {
  const _ProductRow({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final Color color = Color(product.colorValue);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      child: Opacity(
        opacity: product.isActive ? 1 : .5,
        child: Row(
          children: <Widget>[
            Expanded(
              flex: 4,
              child: Row(
                children: <Widget>[
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(product.category, style: context.texts.bodySmall),
            ),
            Expanded(
              flex: 2,
              child: Text(Fmt.money(product.cost), style: context.texts.bodySmall),
            ),
            Expanded(
              flex: 2,
              child: Text(
                Fmt.money(product.price),
                style: context.texts.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                '${product.marginRate.toStringAsFixed(0)} %',
                style: context.texts.bodySmall?.copyWith(
                  color: product.marginRate >= 30
                      ? AppColors.success
                      : AppColors.warning,
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: product.trackStock
                  ? Row(
                      children: <Widget>[
                        Text(
                          '${Fmt.number(product.stock)} ${product.unit}',
                          style: context.texts.bodyMedium,
                        ),
                        const SizedBox(width: 8),
                        if (product.isOutOfStock)
                          const StatusPill(
                            label: 'Rupture',
                            color: AppColors.danger,
                            dense: true,
                          )
                        else if (product.isLowStock)
                          const StatusPill(
                            label: 'Bas',
                            color: AppColors.warning,
                            dense: true,
                          ),
                      ],
                    )
                  : Text('Non suivi', style: context.texts.bodySmall),
            ),
            SizedBox(
              width: 156,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  IconAction(
                    icon: Icons.swap_vert_rounded,
                    tooltip: 'Mouvement de stock',
                    onPressed: () => StockAdjustDialog.open(controller, product),
                    size: 16,
                  ),
                  IconAction(
                    icon: Icons.edit_outlined,
                    tooltip: 'Modifier',
                    onPressed: () =>
                        ProductForm.open(controller, existing: product),
                    size: 16,
                  ),
                  IconAction(
                    icon: product.isActive
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    tooltip: product.isActive ? 'Masquer' : 'Afficher',
                    onPressed: () => controller.toggleActive(product),
                    size: 16,
                  ),
                  IconAction(
                    icon: Icons.delete_outline_rounded,
                    tooltip: 'Supprimer',
                    color: AppColors.danger,
                    onPressed: () => controller.delete(product),
                    size: 16,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MovesTab extends GetView<ProductsController> {
  const _MovesTab();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final List<StockMove> moves = controller.moves;
      if (moves.isEmpty) {
        return const EmptyState(
          icon: Icons.swap_vert_rounded,
          title: 'Aucun mouvement',
          message: 'Les entrees, sorties et ventes apparaitront ici.',
        );
      }
      return AppCard(
        padding: EdgeInsets.zero,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: moves.length,
          separatorBuilder: (_, __) => Divider(
            height: 1,
            color: context.palette.border.withValues(alpha: .5),
          ),
          itemBuilder: (BuildContext context, int i) {
            final StockMove m = moves[i];
            final bool incoming = m.quantity >= 0;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: (incoming ? AppColors.success : AppColors.danger)
                          .withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      incoming
                          ? Icons.arrow_downward_rounded
                          : Icons.arrow_upward_rounded,
                      size: 15,
                      color: incoming ? AppColors.success : AppColors.danger,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 4,
                    child: Text(
                      m.productName ?? 'Article supprime',
                      style: context.texts.bodyMedium,
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(m.reason, style: context.texts.bodySmall),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      '${incoming ? '+' : ''}${Fmt.number(m.quantity)}',
                      style: context.texts.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color:
                            incoming ? AppColors.success : AppColors.danger,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      Fmt.dateTime(m.createdAt),
                      textAlign: TextAlign.right,
                      style: context.texts.bodySmall,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    });
  }
}

class _SalesTab extends GetView<ProductsController> {
  const _SalesTab();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final List<Sale> sales = controller.sales;
      if (sales.isEmpty) {
        return const EmptyState(
          icon: Icons.receipt_long_rounded,
          title: 'Aucune vente',
          message: 'Les tickets encaisses a la caisse apparaitront ici.',
        );
      }
      return AppCard(
        padding: EdgeInsets.zero,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: sales.length,
          separatorBuilder: (_, __) => Divider(
            height: 1,
            color: context.palette.border.withValues(alpha: .5),
          ),
          itemBuilder: (BuildContext context, int i) {
            final Sale s = sales[i];
            return ExpansionTile(
              shape: const Border(),
              collapsedShape: const Border(),
              tilePadding: const EdgeInsets.symmetric(horizontal: 18),
              title: Row(
                children: <Widget>[
                  Expanded(
                    flex: 2,
                    child: Text(s.code, style: context.texts.titleSmall),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      s.memberName ?? 'Client de passage',
                      style: context.texts.bodySmall,
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      '${s.items.length} article(s)',
                      style: context.texts.bodySmall,
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(s.method.label, style: context.texts.bodySmall),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      Fmt.dateTime(s.createdAt),
                      style: context.texts.bodySmall,
                    ),
                  ),
                  Text(
                    Fmt.money(s.total),
                    style: context.texts.titleSmall
                        ?.copyWith(color: AppColors.primary),
                  ),
                ],
              ),
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(50, 0, 18, 14),
                  child: Column(
                    children: <Widget>[
                      ...s.items.map(
                        (SaleItem it) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  '${Fmt.number(it.quantity)} x ${it.name}',
                                  style: context.texts.bodySmall,
                                ),
                              ),
                              Text(
                                Fmt.money(it.total),
                                style: context.texts.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: <Widget>[
                          OutlinedButton.icon(
                            onPressed: () =>
                                Get.find<PosController>().printReceipt(s),
                            icon: const Icon(Icons.print_rounded, size: 15),
                            label: const Text('Reimprimer'),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: () async {
                              await Get.find<PosController>().refund(s);
                              await controller.load();
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.danger,
                            ),
                            icon: const Icon(Icons.undo_rounded, size: 15),
                            label: const Text('Annuler le ticket'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      );
    });
  }
}
