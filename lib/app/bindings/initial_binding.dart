import 'package:get/get.dart';

import '../data/repositories/attendance_repository.dart';
import '../data/repositories/finance_repository.dart';
import '../data/repositories/member_repository.dart';
import '../data/repositories/plan_repository.dart';
import '../data/repositories/product_repository.dart';
import '../data/repositories/sale_repository.dart';
import '../data/repositories/staff_repository.dart';
import '../data/repositories/stats_repository.dart';
import '../data/repositories/subscription_repository.dart';

/// Enregistre les depots partages par tous les modules.
///
/// Les services (base, reglages, authentification, Face ID) sont mis en place
/// avant le lancement de l'application dans main().
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get
      ..put<MemberRepository>(MemberRepository(), permanent: true)
      ..put<PlanRepository>(PlanRepository(), permanent: true)
      ..put<SubscriptionRepository>(SubscriptionRepository(), permanent: true)
      ..put<ProductRepository>(ProductRepository(), permanent: true)
      ..put<SaleRepository>(SaleRepository(), permanent: true)
      ..put<FinanceRepository>(FinanceRepository(), permanent: true)
      ..put<StaffRepository>(StaffRepository(), permanent: true);

    Get.put<AttendanceRepository>(
      AttendanceRepository(
        Get.find<MemberRepository>(),
        Get.find<SubscriptionRepository>(),
      ),
      permanent: true,
    );

    Get.put<StatsRepository>(
      StatsRepository(
        Get.find<AttendanceRepository>(),
        Get.find<FinanceRepository>(),
        Get.find<SaleRepository>(),
      ),
      permanent: true,
    );
  }
}
