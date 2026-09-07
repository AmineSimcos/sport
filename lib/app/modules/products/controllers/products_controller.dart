import 'package:get/get.dart';

import '../../../core/utils/extensions.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/product.dart';
import '../../../data/models/sale.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/repositories/sale_repository.dart';

/// Onglets de l'ecran boutique.
enum ShopTab { catalog, moves, sales }

/// Catalogue, stock et historique des ventes.
class ProductsController extends GetxController {
  ProductsController(this._repo, this._sales);

  final ProductRepository _repo;
  final SaleRepository _sales;

  final Rx<ShopTab> tab = ShopTab.catalog.obs;
  final RxBool loading = false.obs;

  final RxList<Product> products = <Product>[].obs;
  final RxList<StockMove> moves = <StockMove>[].obs;
  final RxList<Sale> sales = <Sale>[].obs;

  final RxString query = ''.obs;
  final RxString category = 'Toutes'.obs;
  final RxBool onlyLowStock = false.obs;

  final RxDouble stockCost = 0.0.obs;
  final RxDouble stockRetail = 0.0.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    try {
      products.value = await _repo.all();
      moves.value = await _repo.moves();
      sales.value = await _sales.history(limit: 80);
      final (double cost, double retail) = await _repo.stockValue();
      stockCost.value = cost;
      stockRetail.value = retail;
    } finally {
      loading.value = false;
    }
  }

  void setTab(ShopTab t) => tab.value = t;
  void setQuery(String q) => query.value = q;
  void setCategory(String c) => category.value = c;
  void toggleLowStock() => onlyLowStock.toggle();

  List<String> get categories => <String>[
        'Toutes',
        ...<String>{for (final Product p in products) p.category},
      ];

  List<Product> get visible {
    final String q = query.value.trim().searchable;
    return products.where((Product p) {
      if (category.value != 'Toutes' && p.category != category.value) {
        return false;
      }
      if (onlyLowStock.value && !p.isLowStock) return false;
      if (q.isNotEmpty && !p.searchIndex.contains(q)) return false;
      return true;
    }).toList();
  }

  int get lowStockCount => products.where((Product p) => p.isLowStock).length;
  int get outOfStockCount =>
      products.where((Product p) => p.isOutOfStock).length;

  /// Marge moyenne du catalogue, ponderee par le stock disponible.
  double get averageMargin {
    final List<Product> tracked =
        products.where((Product p) => p.trackStock && p.stock > 0).toList();
    if (tracked.isEmpty) return 0;
    final double stock = tracked.sumBy((Product p) => p.stock);
    if (stock == 0) return 0;
    return tracked.sumBy((Product p) => p.marginRate * p.stock) / stock;
  }

  Future<void> save(Product p) async {
    try {
      if (p.id == null) {
        final int id = await _repo.insert(p);
        if (p.stock > 0) {
          await _repo.adjustStock(id, 0, reason: 'Stock initial');
        }
      } else {
        await _repo.update(p);
      }
      await load();
      Ui.success('Article enregistre.');
    } catch (e) {
      Ui.error('Enregistrement impossible : $e');
    }
  }

  Future<void> adjustStock(Product p, double delta, String reason) async {
    if (delta == 0) return;
    await _repo.adjustStock(p.id!, delta, reason: reason);
    await load();
    Ui.success(
      delta > 0
          ? 'Entree de ${delta.abs()} ${p.unit} enregistree.'
          : 'Sortie de ${delta.abs()} ${p.unit} enregistree.',
    );
  }

  Future<void> toggleActive(Product p) async {
    await _repo.update(p.copyWith(isActive: !p.isActive));
    await load();
  }

  Future<void> delete(Product p) async {
    final bool ok = await Ui.confirm(
      title: 'Supprimer « ${p.name} » ?',
      message:
          'L\'article disparait du catalogue. Les ventes deja enregistrees '
          'conservent son nom et son prix.',
      confirmLabel: 'Supprimer',
      danger: true,
    );
    if (!ok) return;
    await _repo.delete(p.id!);
    await load();
  }
}
