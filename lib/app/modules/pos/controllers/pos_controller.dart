import 'dart:typed_data';

import 'package:get/get.dart';

import '../../../core/utils/extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/member.dart';
import '../../../data/models/member_view.dart';
import '../../../data/models/product.dart';
import '../../../data/models/sale.dart';
import '../../../data/repositories/member_repository.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/repositories/sale_repository.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/print_service.dart';

/// Caisse de la boutique : panier, encaissement et derniers tickets.
class PosController extends GetxController {
  PosController(this._products, this._sales, this._members);

  final ProductRepository _products;
  final SaleRepository _sales;
  final MemberRepository _members;
  final PrintService _print = PrintService();

  final RxBool loading = false.obs;
  final RxList<Product> catalog = <Product>[].obs;
  final RxList<SaleItem> cart = <SaleItem>[].obs;
  final RxList<Sale> recentSales = <Sale>[].obs;

  final RxString category = 'Tous'.obs;
  final RxString search = ''.obs;

  final Rxn<Member> customer = Rxn<Member>();
  final RxList<MemberView> memberResults = <MemberView>[].obs;

  final RxDouble discount = 0.0.obs;
  final Rx<PaymentMethod> method = PaymentMethod.cash.obs;
  final RxDouble received = 0.0.obs;
  final RxBool checkingOut = false.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    try {
      catalog.value = await _products.all(onlyActive: true);
      recentSales.value = await _sales.history(limit: 12);
    } finally {
      loading.value = false;
    }
  }

  List<String> get categories => <String>[
        'Tous',
        ...<String>{for (final Product p in catalog) p.category},
      ];

  /// Catalogue filtre par categorie et par recherche.
  List<Product> get visibleProducts {
    final String q = search.value.trim().searchable;
    return catalog.where((Product p) {
      if (category.value != 'Tous' && p.category != category.value) return false;
      if (q.isNotEmpty && !p.searchIndex.contains(q)) return false;
      return true;
    }).toList();
  }

  void setCategory(String c) => category.value = c;
  void setSearch(String s) => search.value = s;

  // ── Panier ────────────────────────────────────────────────────────────

  void add(Product p, {double qty = 1}) {
    if (p.trackStock && p.stock <= 0) {
      Ui.warn('${p.name} est en rupture de stock.');
      return;
    }
    final int i = cart.indexWhere((SaleItem it) => it.productId == p.id);
    if (i >= 0) {
      final SaleItem existing = cart[i];
      if (p.trackStock && existing.quantity + qty > p.stock) {
        Ui.warn('Stock insuffisant : ${Fmt.number(p.stock)} restant(s).');
        return;
      }
      cart[i] = existing.copyWith(quantity: existing.quantity + qty);
    } else {
      cart.add(
        SaleItem(
          productId: p.id!,
          name: p.name,
          quantity: qty,
          unitPrice: p.price,
          unitCost: p.cost,
        ),
      );
    }
    cart.refresh();
  }

  void setQuantity(int index, double qty) {
    if (qty <= 0) {
      cart.removeAt(index);
    } else {
      cart[index] = cart[index].copyWith(quantity: qty);
    }
    cart.refresh();
  }

  void removeAt(int index) {
    cart.removeAt(index);
    cart.refresh();
  }

  void clearCart() {
    cart.clear();
    discount.value = 0;
    received.value = 0;
    customer.value = null;
  }

  double get subtotal =>
      cart.fold<double>(0, (double a, SaleItem b) => a + b.total);

  double get total => (subtotal - discount.value).clamp(0, double.infinity);

  double get change => (received.value - total).clamp(0, double.infinity);

  int get itemCount =>
      cart.fold<int>(0, (int a, SaleItem b) => a + b.quantity.round());

  void setDiscount(String raw) =>
      discount.value = V.toDouble(raw).clamp(0, subtotal);

  void setReceived(String raw) => received.value = V.toDouble(raw);

  void setMethod(PaymentMethod m) => method.value = m;

  // ── Client ────────────────────────────────────────────────────────────

  Future<void> searchMember(String q) async {
    if (q.trim().length < 2) {
      memberResults.clear();
      return;
    }
    memberResults.value = (await _members.views(query: q)).take(8).toList();
  }

  void attachMember(Member m) {
    customer.value = m;
    memberResults.clear();
  }

  void detachMember() => customer.value = null;

  // ── Encaissement ──────────────────────────────────────────────────────

  Future<void> checkout({bool printReceipt = false}) async {
    if (cart.isEmpty) {
      Ui.warn('Le panier est vide.');
      return;
    }
    if (method.value == PaymentMethod.cash &&
        received.value > 0 &&
        received.value < total) {
      Ui.warn('Le montant recu est inferieur au total.');
      return;
    }

    checkingOut.value = true;
    try {
      final Sale sale = Sale(
        code: await _sales.nextCode(),
        memberId: customer.value?.id,
        memberName: customer.value?.fullName,
        subtotal: subtotal,
        discount: discount.value,
        total: total,
        paid: received.value > 0 ? received.value : total,
        method: method.value,
        staffId: AuthService.to.userId,
        staffName: AuthService.to.userName,
        items: List<SaleItem>.from(cart),
      );

      final int id = await _sales.checkout(sale);
      final Sale saved = sale.copyWith(id: id);

      clearCart();
      await load();
      Ui.success('Ticket ${saved.code} encaisse : ${Fmt.money(saved.total)}.');

      if (printReceipt) await this.printReceipt(saved);
    } catch (e) {
      Ui.error('Encaissement impossible : $e');
    } finally {
      checkingOut.value = false;
    }
  }

  Future<void> printReceipt(Sale sale) async {
    try {
      final Uint8List pdf = await _print.receipt(sale);
      await _print.preview(pdf, name: 'ticket_${sale.code}');
    } catch (e) {
      Ui.error('Impression impossible : $e');
    }
  }

  Future<void> refund(Sale sale) async {
    final bool ok = await Ui.confirm(
      title: 'Annuler le ticket ${sale.code} ?',
      message:
          'Les articles sont remis en stock et la recette correspondante est '
          'supprimee des statistiques.',
      confirmLabel: 'Annuler le ticket',
      danger: true,
    );
    if (!ok) return;
    await _sales.refund(sale);
    await load();
    Ui.success('Ticket annule.');
  }
}
