import 'package:get/get.dart';

import '../../../data/models/attendance.dart';
import '../../../data/models/member_view.dart';
import '../../../data/models/product.dart';
import '../../../data/models/stats.dart';
import '../../../data/repositories/attendance_repository.dart';
import '../../../data/repositories/member_repository.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/repositories/stats_repository.dart';
import '../../../data/repositories/subscription_repository.dart';
import '../../../data/services/settings_service.dart';
import '../../home/controllers/home_controller.dart';

/// Alimente le tableau de bord : indicateurs, listes d'alerte et activite.
class DashboardController extends GetxController {
  DashboardController(
    this._stats,
    this._attendance,
    this._subs,
    this._members,
    this._products,
  );

  final StatsRepository _stats;
  final AttendanceRepository _attendance;
  final SubscriptionRepository _subs;
  final MemberRepository _members;
  final ProductRepository _products;

  final RxBool loading = true.obs;
  final Rx<DashboardStats> stats = const DashboardStats().obs;
  final RxList<Attendance> recentCheckIns = <Attendance>[].obs;
  final RxList<Map<String, Object?>> expiring = <Map<String, Object?>>[].obs;
  final RxList<Product> lowStock = <Product>[].obs;
  final RxList<MemberView> newMembers = <MemberView>[].obs;

  @override
  void onInit() {
    super.onInit();
    refreshAll();
  }

  Future<void> refreshAll() async {
    loading.value = true;
    try {
      final int alertDays = SettingsService.to.expiryAlertDays;
      stats.value = await _stats.dashboard(expiryAlertDays: alertDays);
      recentCheckIns.value = await _attendance.history(limit: 8);
      expiring.value = await _subs.expiringSoon(alertDays);
      lowStock.value = await _products.lowStock();

      final List<MemberView> all = await _members.views();
      all.sort((MemberView a, MemberView b) =>
          b.member.createdAt.compareTo(a.member.createdAt));
      newMembers.value = all.take(6).toList();

      // Les pastilles de la navigation suivent le tableau de bord.
      if (Get.isRegistered<HomeController>()) {
        final HomeController home = Get.find<HomeController>();
        home.expiringBadge.value = stats.value.expiringSoon;
        home.lowStockBadge.value = stats.value.lowStockCount;
      }
    } finally {
      loading.value = false;
    }
  }

  /// Serie compacte pour les mini-courbes des tuiles.
  List<double> get revenueSpark =>
      stats.value.revenue30d.map((TimePoint e) => e.value).toList();

  List<double> get attendanceSpark =>
      stats.value.attendanceWeek.map((TimePoint e) => e.value).toList();
}
