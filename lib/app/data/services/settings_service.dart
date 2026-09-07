import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/utils/formatters.dart';
import '../../core/values/app_constants.dart';
import '../repositories/settings_repository.dart';

/// Reglages de l'application, charges une fois puis exposes en reactif.
class SettingsService extends GetxService {
  static SettingsService get to => Get.find<SettingsService>();

  final SettingsRepository _repo = SettingsRepository();

  final RxMap<String, String> values = <String, String>{}.obs;
  final Rx<ThemeMode> themeMode = ThemeMode.dark.obs;

  Future<SettingsService> init() async {
    values.value = await _repo.all();
    themeMode.value = read(AppConstants.kThemeMode) == 'light'
        ? ThemeMode.light
        : ThemeMode.dark;
    if (read(AppConstants.kCurrency) == 'DH') {
      await _repo.set(AppConstants.kCurrency, 'DA');
      values[AppConstants.kCurrency] = 'DA';
    }
    Fmt.currency = currency;
    return this;
  }

  String read(String key, [String fallback = '']) => values[key] ?? fallback;

  double readDouble(String key, double fallback) =>
      double.tryParse(read(key)) ?? fallback;

  int readInt(String key, int fallback) => int.tryParse(read(key)) ?? fallback;

  Future<void> write(String key, String value) async {
    await _repo.set(key, value);
    values[key] = value;
    if (key == AppConstants.kCurrency) Fmt.currency = value;
  }

  Future<void> writeAll(Map<String, String> map) async {
    await _repo.setAll(map);
    values.addAll(map);
    if (map.containsKey(AppConstants.kCurrency)) {
      Fmt.currency = map[AppConstants.kCurrency]!;
    }
  }

  Future<void> toggleTheme() async {
    final bool toLight = themeMode.value == ThemeMode.dark;
    themeMode.value = toLight ? ThemeMode.light : ThemeMode.dark;
    Get.changeThemeMode(themeMode.value);
    await write(AppConstants.kThemeMode, toLight ? 'light' : 'dark');
  }

  // ── Raccourcis typés vers les reglages les plus utilises ──────────────

  String get gymName => read(AppConstants.kGymName, AppConstants.appName);
  String get gymPhone => read(AppConstants.kGymPhone);
  String get gymAddress => read(AppConstants.kGymAddress);
  String get currency => read(AppConstants.kCurrency, 'DA');
  String get receiptFooter => read(AppConstants.kReceiptFooter);
  String get faceEngineUrl =>
      read(AppConstants.kFaceEngineUrl, 'http://127.0.0.1:8777');

  /// Seuil de similarite cosinus au-dela duquel un visage est reconnu.
  double get faceThreshold => readDouble(AppConstants.kFaceThreshold, 0.62);

  int get expiryAlertDays => readInt(AppConstants.kExpiryAlertDays, 7);

  /// Delai avant qu'un membre puisse pointer de nouveau (anti-doublon).
  int get checkInCooldown => readInt(AppConstants.kCheckInCooldown, 120);

  double get tvaRate => readDouble(AppConstants.kTvaRate, 0);

  /// Source video **imposee par l'utilisateur** ; vide = choix automatique.
  String get cameraDevice => read(AppConstants.kCameraDevice);

  /// Derniere source qui a fonctionne toute seule. Sert a repartir dessus au
  /// demarrage suivant, sans jamais contredire un choix explicite.
  String get cameraAuto => read(AppConstants.kCameraAuto);

  /// Vrai quand le greffon Flutter s'est deja montre incapable d'ouvrir la
  /// moindre webcam de ce poste : inutile de refaire perdre des secondes a
  /// l'accueil a chaque demarrage.
  bool get cameraPluginBroken => read(AppConstants.kCameraPluginBroken) == '1';
}
