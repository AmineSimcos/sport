import 'package:get/get.dart';

import '../../../core/values/app_constants.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/member.dart';
import '../../../data/models/member_view.dart';
import '../../../data/models/plan.dart';
import '../../../data/models/subscription.dart';
import '../../../data/repositories/member_repository.dart';
import '../../../data/repositories/plan_repository.dart';
import '../../../data/repositories/subscription_repository.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/settings_service.dart';

/// Onglets de l'ecran des abonnements.
enum SubsTab { expiring, unpaid, all, plans }

/// Vente et suivi des abonnements, gestion du catalogue de formules.
class SubscriptionsController extends GetxController {
  SubscriptionsController(this._subs, this._plans, this._members);

  final SubscriptionRepository _subs;
  final PlanRepository _plans;
  final MemberRepository _members;

  final Rx<SubsTab> tab = SubsTab.expiring.obs;
  final RxBool loading = false.obs;

  final RxList<Plan> plans = <Plan>[].obs;
  final RxMap<int, int> planSales = <int, int>{}.obs;
  final RxList<Map<String, Object?>> expiring = <Map<String, Object?>>[].obs;
  final RxList<Map<String, Object?>> expired = <Map<String, Object?>>[].obs;
  final RxList<Map<String, Object?>> unpaid = <Map<String, Object?>>[].obs;
  final RxList<Subscription> allSubs = <Subscription>[].obs;
  final RxList<MemberView> members = <MemberView>[].obs;

  final RxString query = ''.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    try {
      final int days = SettingsService.to.expiryAlertDays;
      plans.value = await _plans.all();
      planSales.value = await _plans.salesCount();
      expiring.value = await _subs.expiringSoon(days);
      expired.value = await _subs.expired();
      unpaid.value = await _subs.unpaid();
      allSubs.value = await _subs.all();
      members.value = await _members.views();
    } finally {
      loading.value = false;
    }
  }

  void setTab(SubsTab t) => tab.value = t;
  void setQuery(String q) => query.value = q;

  List<Plan> get activePlans =>
      plans.where((Plan p) => p.isActive).toList();

  /// Membres proposes a la vente, tries par nom.
  List<MemberView> searchMembers(String q) {
    if (q.trim().length < 2) return const <MemberView>[];
    final String needle = q.trim().toLowerCase();
    return members
        .where((MemberView v) =>
            v.member.fullName.toLowerCase().contains(needle) ||
            v.member.code.toLowerCase().contains(needle) ||
            (v.member.phone ?? '').contains(needle))
        .take(10)
        .toList();
  }

  // ── Vente ─────────────────────────────────────────────────────────────

  /// Enregistre une nouvelle souscription et son premier reglement.
  Future<bool> sell({
    required Member member,
    required Plan plan,
    required DateTime start,
    required double price,
    required double paid,
    required PaymentMethod method,
    String? note,
  }) async {
    try {
      final Subscription sub = SubscriptionRepository.build(
        memberId: member.id!,
        plan: plan,
        start: start,
        priceOverride: price,
      );
      await _subs.create(
        sub.copyWith(note: note),
        amountPaid: paid,
        method: method,
        staffId: AuthService.to.userId,
      );
      await load();
      Ui.success(
        '${plan.name} activee pour ${member.fullName}'
        '${paid < price ? ' · solde de ${(price - paid).toStringAsFixed(2)} restant' : ''}.',
      );
      return true;
    } catch (e) {
      Ui.error('Vente impossible : $e');
      return false;
    }
  }

  /// Encaisse un complement sur un abonnement partiellement regle.
  Future<void> collect(
    Subscription sub,
    double amount,
    PaymentMethod method,
  ) async {
    try {
      await _subs.addPayment(sub, amount,
          method: method, staffId: AuthService.to.userId);
      await load();
      Ui.success('Reglement de ${amount.toStringAsFixed(2)} enregistre.');
    } catch (e) {
      Ui.error('Encaissement impossible : $e');
    }
  }

  Future<void> freeze(Subscription s) async {
    await _subs.freeze(s);
    await load();
    Ui.info('Abonnement gele. Reactivez-le pour prolonger la date de fin.');
  }

  Future<void> unfreeze(Subscription s, int days) async {
    await _subs.unfreeze(s, days);
    await load();
    Ui.success('Abonnement reactive, prolonge de $days jour(s).');
  }

  Future<void> cancel(Subscription s) async {
    final bool ok = await Ui.confirm(
      title: 'Annuler l\'abonnement',
      message: 'L\'abonnement ${s.planName} sera marque comme annule. '
          'Les reglements deja enregistres sont conserves.',
      confirmLabel: 'Annuler l\'abonnement',
      danger: true,
    );
    if (!ok) return;
    await _subs.setStatus(s.id!, SubscriptionStatus.cancelled);
    await load();
  }

  // ── Catalogue de formules ─────────────────────────────────────────────

  Future<void> savePlan(Plan p) async {
    try {
      if (p.id == null) {
        await _plans.insert(p);
      } else {
        await _plans.update(p);
      }
      await load();
      Ui.success('Formule enregistree.');
    } catch (e) {
      Ui.error('Enregistrement impossible : $e');
    }
  }

  Future<void> togglePlan(Plan p) async {
    await _plans.update(p.copyWith(isActive: !p.isActive));
    await load();
  }

  Future<void> deletePlan(Plan p) async {
    final bool ok = await Ui.confirm(
      title: 'Supprimer « ${p.name} » ?',
      message:
          'Les abonnements deja vendus sont conserves : ils gardent le nom et '
          'le prix de la formule au moment de la vente.',
      confirmLabel: 'Supprimer',
      danger: true,
    );
    if (!ok) return;
    await _plans.delete(p.id!);
    await load();
  }

  /// Retrouve le membre correspondant a une ligne de resultat SQL.
  Member? memberOf(int id) => members
      .firstWhereOrNull((MemberView v) => v.member.id == id)
      ?.member;
}
