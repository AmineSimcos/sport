import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:ironcore_gym/app/bindings/initial_binding.dart';
import 'package:ironcore_gym/app/core/theme/app_theme.dart';
import 'package:ironcore_gym/app/data/providers/database_provider.dart';
import 'package:ironcore_gym/app/data/services/auth_service.dart';
import 'package:ironcore_gym/app/data/services/camera_service.dart';
import 'package:ironcore_gym/app/data/services/face_service.dart';
import 'package:ironcore_gym/app/data/services/seed_service.dart';
import 'package:ironcore_gym/app/data/services/settings_service.dart';
import 'package:ironcore_gym/app/modules/home/bindings/home_binding.dart';
import 'package:ironcore_gym/app/modules/home/controllers/home_controller.dart';
import 'package:ironcore_gym/app/modules/auth/controllers/login_controller.dart';
import 'package:ironcore_gym/app/modules/auth/views/login_view.dart';
import 'package:ironcore_gym/app/modules/checkin/views/kiosk_view.dart';
import 'package:ironcore_gym/app/modules/home/views/home_view.dart';

/// Laisse l'ecran se construire entierement.
///
/// pumpAndSettle ne convient pas ici : les indicateurs de chargement et les
/// animations des graphiques tournent en boucle. Et comme les tests widget
/// utilisent un temps simule, les requetes SQLite ne progressent que dans un
/// bloc runAsync : on alterne donc temps reel et rendu.
Future<void> _settle(WidgetTester tester, {int rounds = 8}) async {
  for (int i = 0; i < rounds; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
  }
  await tester.pump(const Duration(milliseconds: 100));
}

/// Ouvre chaque onglet de l'application sur une base jetable et verifie
/// qu'aucun ecran ne leve d'exception (erreurs de rendu et debordements de
/// mise en page compris).
void main() {
  late Directory tempDir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('fr_FR');

    tempDir = await Directory.systemTemp.createTemp('ironcore_test');
    await Get.putAsync<DatabaseProvider>(
      () => DatabaseProvider().init(dataDirOverride: tempDir.path),
      permanent: true,
    );

    final SeedService seed = SeedService();
    await seed.seedPlans();
    await seed.seedProducts();
    await seed.seedDemoData(memberCount: 20);

    await Get.putAsync<SettingsService>(
      () => SettingsService().init(),
      permanent: true,
    );
    await Get.putAsync<FaceService>(() => FaceService().init(), permanent: true);
    Get.put<CameraService>(CameraService(), permanent: true);
    Get.put<AuthService>(AuthService(), permanent: true);
    await AuthService.to.login('admin', 'admin');

    InitialBinding().dependencies();
    HomeBinding().dependencies();
  });

  tearDownAll(() async {
    await DatabaseProvider.to.close();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  // La fenetre ne peut pas descendre sous 1120x720 (minimumSize dans main),
  // on verifie donc les deux extremes utiles.
  for (final Size size in <Size>[const Size(1600, 1000), const Size(1120, 720)]) {
    testWidgets(
        'chaque onglet se rend sans erreur en ${size.width.toInt()}x${size.height.toInt()}',
        (WidgetTester tester) async {
    // Journalise l'emplacement exact des erreurs de rendu.
    final void Function(FlutterErrorDetails)? previous = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      debugPrint('--- ERREUR DE RENDU ---');
      debugPrint(details.toString());
      previous?.call(details);
    };
    addTearDown(() => FlutterError.onError = previous);

    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.dark(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        home: const HomeView(),
      ),
    );
    await _settle(tester);
    expect(tester.takeException(), isNull, reason: 'tableau de bord');

    final HomeController home = Get.find<HomeController>();
    for (int i = 1; i < home.items.length; i++) {
      home.go(i);
      await _settle(tester);
      expect(
        tester.takeException(),
        isNull,
        reason: 'onglet « ${home.items[i].label} »',
      );
    }

    // Demonte l'arbre pour que les horloges de l'interface soient annulees.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    });
  }

  testWidgets('la connexion et le mode borne se rendent',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    Get.put<LoginController>(LoginController());
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        home: const LoginView(),
      ),
    );
    await _settle(tester, rounds: 4);
    expect(tester.takeException(), isNull, reason: 'connexion');

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        home: const KioskView(),
      ),
    );
    await _settle(tester, rounds: 4);
    expect(tester.takeException(), isNull, reason: 'mode borne');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    Get.delete<LoginController>();
  });
}
