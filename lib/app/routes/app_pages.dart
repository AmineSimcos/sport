import 'package:get/get.dart';

import '../modules/auth/controllers/login_controller.dart';
import '../modules/auth/views/login_view.dart';
import '../modules/checkin/views/kiosk_view.dart';
import '../modules/home/bindings/home_binding.dart';
import '../modules/home/views/home_view.dart';
import 'app_routes.dart';

/// Table de routage de l'application.
class AppPages {
  AppPages._();

  static const String initial = Routes.login;

  static final List<GetPage<dynamic>> pages = <GetPage<dynamic>>[
    GetPage<void>(
      name: Routes.login,
      page: () => const LoginView(),
      binding: BindingsBuilder<LoginController>(
        () => Get.put<LoginController>(LoginController()),
      ),
      transition: Transition.fadeIn,
    ),
    GetPage<void>(
      name: Routes.home,
      page: () => const HomeView(),
      binding: HomeBinding(),
      transition: Transition.fadeIn,
    ),
    GetPage<void>(
      name: Routes.kiosk,
      page: () => const KioskView(),
      transition: Transition.downToUp,
      fullscreenDialog: true,
    ),
  ];
}
