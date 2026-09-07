import 'package:get/get.dart';

import '../../../data/repositories/attendance_repository.dart';
import '../../../data/repositories/finance_repository.dart';
import '../../../data/repositories/member_repository.dart';
import '../../../data/repositories/plan_repository.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/repositories/sale_repository.dart';
import '../../../data/repositories/staff_repository.dart';
import '../../../data/repositories/stats_repository.dart';
import '../../../data/repositories/subscription_repository.dart';
import '../../../data/services/camera_service.dart';
import '../../../data/services/face_service.dart';
import '../../analytics/controllers/analytics_controller.dart';
import '../../checkin/controllers/checkin_controller.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../../finance/controllers/finance_controller.dart';
import '../../members/controllers/members_controller.dart';
import '../../pos/controllers/pos_controller.dart';
import '../../products/controllers/products_controller.dart';
import '../../settings/controllers/settings_controller.dart';
import '../../subscriptions/controllers/subscriptions_controller.dart';
import '../controllers/home_controller.dart';

/// Injecte la coquille et les controleurs de tous les onglets.
///
/// Les onglets vivent dans un IndexedStack : leurs controleurs sont crees a
/// la premiere consultation puis conserves, ce qui evite de relire la base a
/// chaque changement d'onglet.
class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<HomeController>(HomeController());

    Get.lazyPut<DashboardController>(
      () => DashboardController(
        Get.find<StatsRepository>(),
        Get.find<AttendanceRepository>(),
        Get.find<SubscriptionRepository>(),
        Get.find<MemberRepository>(),
        Get.find<ProductRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<CheckInController>(
      () => CheckInController(
        Get.find<AttendanceRepository>(),
        Get.find<MemberRepository>(),
        Get.find<FaceService>(),
        Get.find<CameraService>(),
      ),
      fenix: true,
    );

    Get.lazyPut<MembersController>(
      () => MembersController(
        Get.find<MemberRepository>(),
        Get.find<SubscriptionRepository>(),
        Get.find<AttendanceRepository>(),
        Get.find<FaceService>(),
      ),
      fenix: true,
    );

    Get.lazyPut<SubscriptionsController>(
      () => SubscriptionsController(
        Get.find<SubscriptionRepository>(),
        Get.find<PlanRepository>(),
        Get.find<MemberRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<PosController>(
      () => PosController(
        Get.find<ProductRepository>(),
        Get.find<SaleRepository>(),
        Get.find<MemberRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<ProductsController>(
      () => ProductsController(
        Get.find<ProductRepository>(),
        Get.find<SaleRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<FinanceController>(
      () => FinanceController(Get.find<FinanceRepository>()),
      fenix: true,
    );

    Get.lazyPut<AnalyticsController>(
      () => AnalyticsController(Get.find<StatsRepository>()),
      fenix: true,
    );

    Get.lazyPut<SettingsController>(
      () => SettingsController(
        Get.find<StaffRepository>(),
        Get.find<FaceService>(),
        Get.find<CameraService>(),
      ),
      fenix: true,
    );
  }
}
