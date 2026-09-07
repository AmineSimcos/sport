import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:window_manager/window_manager.dart';

import 'app/bindings/initial_binding.dart';
import 'app/core/theme/app_theme.dart';
import 'app/core/values/app_constants.dart';
import 'app/data/providers/database_provider.dart';
import 'app/data/services/auth_service.dart';
import 'app/data/services/camera_service.dart';
import 'app/data/services/face_service.dart';
import 'app/data/services/seed_service.dart';
import 'app/data/services/settings_service.dart';
import 'app/routes/app_pages.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Formats de dates francais (jours, mois, dates longues).
  await initializeDateFormatting('fr_FR');

  await _setupWindow();
  await _setupServices();

  runApp(const IronCoreApp());
}

/// Taille confortable souhaitee pour les tableaux de l'application.
const Size _preferredSize = Size(1480, 940);

/// Marge conservee entre la fenetre et les bords de la zone utilisable.
const double _screenMargin = 40;

Future<void> _setupWindow() async {
  await windowManager.ensureInitialized();

  final Size work = await _workArea();

  // La fenetre ne depasse jamais la zone utilisable : sur un ecran de
  // portable, une fenetre plus haute que l'ecran serait centree avec sa barre
  // de titre — donc les boutons reduire / agrandir / fermer — hors du cadre.
  // C'est exactement ce qui se produisait avec une taille fixe.
  final Size size = Size(
    math.max(640, math.min(_preferredSize.width, work.width - _screenMargin)),
    math.max(480, math.min(_preferredSize.height, work.height - _screenMargin)),
  );

  final WindowOptions options = WindowOptions(
    size: size,
    // La taille minimale ne doit jamais depasser l'ecran, sinon la fenetre
    // ne peut plus etre redimensionnee pour tenir dedans.
    minimumSize: Size(math.min(1024, size.width), math.min(640, size.height)),
    center: true,
    title: '${AppConstants.appName} — ${AppConstants.appTagline}',
    // Barre de titre native masquee : IronCore dessine la sienne, aux
    // couleurs de l'application. Les bords restent redimensionnables et la
    // barre de l'application sert de zone de deplacement.
    titleBarStyle: TitleBarStyle.hidden,
    backgroundColor: Colors.transparent,
  );

  await windowManager.waitUntilReadyToShow(options, () async {
    await windowManager.show();
    await windowManager.focus();
    await windowManager.center();
  });
}

/// Zone reellement utilisable de l'ecran principal, en pixels logiques
/// (barre des taches exclue).
Future<Size> _workArea() async {
  try {
    final Display display = await screenRetriever.getPrimaryDisplay();
    final Size? visible = display.visibleSize;
    if (visible != null && visible.width > 0 && visible.height > 0) {
      return visible;
    }
    if (display.size.width > 0) return display.size;
  } catch (_) {
    // Certains environnements Linux ne repondent pas : on retombe sur la vue.
  }
  final ui.FlutterView view = ui.PlatformDispatcher.instance.views.first;
  final double ratio = view.devicePixelRatio == 0 ? 1 : view.devicePixelRatio;
  return view.physicalSize / ratio;
}

/// Ordre d'initialisation : base -> reglages -> reconnaissance -> session.
Future<void> _setupServices() async {
  await Get.putAsync<DatabaseProvider>(
    () => DatabaseProvider().init(),
    permanent: true,
  );
  await SeedService().ensureSeeded();

  await Get.putAsync<SettingsService>(
    () => SettingsService().init(),
    permanent: true,
  );
  await Get.putAsync<FaceService>(() => FaceService().init(), permanent: true);
  Get.put<CameraService>(CameraService(), permanent: true);
  Get.put<AuthService>(AuthService(), permanent: true);
}

class IronCoreApp extends StatelessWidget {
  const IronCoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: SettingsService.to.themeMode.value,
      initialBinding: InitialBinding(),
      initialRoute: AppPages.initial,
      getPages: AppPages.pages,
      defaultTransition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 180),
    );
  }
}
