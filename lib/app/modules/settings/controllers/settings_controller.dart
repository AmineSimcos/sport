import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;

import '../../../core/values/app_constants.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/staff.dart';
import '../../../data/providers/database_provider.dart';
import '../../../data/repositories/staff_repository.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/camera_service.dart';
import '../../../data/services/face_service.dart';
import '../../../data/services/seed_service.dart';
import '../../../data/services/settings_service.dart';

/// Onglets de l'ecran de reglages.
enum SettingsTab { gym, faceId, staff, data }

/// Parametrage de l'application et administration des comptes.
class SettingsController extends GetxController {
  SettingsController(this._staffRepo, this._face, this._camera);

  final StaffRepository _staffRepo;
  final FaceService _face;
  final CameraService _camera;
  final SeedService _seed = SeedService();

  SettingsService get settings => SettingsService.to;

  final Rx<SettingsTab> tab = SettingsTab.gym.obs;
  final RxList<Staff> staff = <Staff>[].obs;
  final RxBool saving = false.obs;
  final RxString dbSize = ''.obs;

  @override
  void onInit() {
    super.onInit();
    loadStaff();
    computeDbSize();
    probeCameras();
  }

  Future<void> loadStaff() async => staff.value = await _staffRepo.all();

  void setTab(SettingsTab t) => tab.value = t;

  Future<void> computeDbSize() async {
    try {
      final File f = File(DatabaseProvider.to.dbPath);
      if (!f.existsSync()) return;
      final int bytes = await f.length();
      dbSize.value = bytes < 1024 * 1024
          ? '${(bytes / 1024).toStringAsFixed(0)} Ko'
          : '${(bytes / 1024 / 1024).toStringAsFixed(1)} Mo';
    } catch (_) {
      dbSize.value = '—';
    }
  }

  // ── Reglages generaux ─────────────────────────────────────────────────

  Future<void> saveGym({
    required String name,
    required String phone,
    required String address,
    required String currency,
    required String receiptFooter,
    required int expiryAlertDays,
    required int cooldown,
  }) async {
    saving.value = true;
    try {
      await settings.writeAll(<String, String>{
        AppConstants.kGymName: name.trim(),
        AppConstants.kGymPhone: phone.trim(),
        AppConstants.kGymAddress: address.trim(),
        AppConstants.kCurrency: currency.trim().isEmpty
            ? 'DA'
            : currency.trim(),
        AppConstants.kReceiptFooter: receiptFooter.trim(),
        AppConstants.kExpiryAlertDays: '$expiryAlertDays',
        AppConstants.kCheckInCooldown: '$cooldown',
      });
      Ui.success('Reglages enregistres.');
    } finally {
      saving.value = false;
    }
  }

  // ── Face ID ───────────────────────────────────────────────────────────

  Future<void> saveFaceSettings({
    required String url,
    required double threshold,
  }) async {
    await settings.writeAll(<String, String>{
      AppConstants.kFaceEngineUrl: url.trim(),
      AppConstants.kFaceThreshold: threshold.toStringAsFixed(2),
    });
    await _face.probeEngine();
    Ui.success('Parametres de reconnaissance enregistres.');
  }

  Future<void> testEngine() async {
    final bool ok = await _face.probeEngine();
    if (ok) {
      Ui.success('Le service de reconnaissance repond correctement.');
    } else {
      Ui.warn(
        'Aucune reponse du service. Le moteur integre (mode demo) prend le relais.',
      );
    }
  }

  bool get engineOnline => _face.sidecarAvailable.value;
  int get enrolledFaces => _face.enrolledCount;

  // ── Webcam ────────────────────────────────────────────────────────────

  RxList<CameraOption> get cameraDevices => _camera.devices;
  RxString get activeCamera => _camera.activeDevice;
  RxString get cameraError => _camera.error;

  /// Remplit la liste des webcams sans allumer la camera.
  Future<void> probeCameras() => _camera.refreshDevices();

  /// Redonne sa chance au greffon Flutter apres qu'il a ete mis de cote.
  Future<void> rescanPlugin() async {
    final bool ok = await _camera.rescanPlugin();
    if (ok) {
      Ui.success('Webcam ouverte par le greffon Windows.');
    } else {
      Ui.warn(
        'Le greffon Windows ne parvient toujours pas a ouvrir de webcam. '
        'Le service local prend le relais.',
      );
    }
  }

  /// Retient la webcam choisie ; elle sera utilisee au prochain pointage.
  Future<void> selectCamera(String id) async {
    await _camera.selectDevice(id);
    if (id.isEmpty) {
      Ui.info('Retour au choix automatique de la webcam.');
      return;
    }
    final CameraOption? choisie = cameraDevices.firstWhereOrNull(
      (CameraOption o) => o.id == id,
    );
    Ui.success('Webcam « ${choisie?.label ?? id} » imposee pour ce poste.');
  }

  // ── Comptes ───────────────────────────────────────────────────────────

  Future<void> saveStaff(Staff s, {String? password}) async {
    if (await _staffRepo.usernameTaken(s.username, exceptId: s.id)) {
      Ui.error('Cet identifiant est deja utilise.');
      return;
    }
    if (s.id == null) {
      await _staffRepo.insert(
        s.copyWith(
          passwordHash: StaffRepository.hash(password ?? 'motdepasse'),
        ),
      );
    } else {
      await _staffRepo.update(
        password == null || password.isEmpty
            ? s
            : s.copyWith(passwordHash: StaffRepository.hash(password)),
      );
    }
    await loadStaff();
    await AuthService.to.refresh();
    Ui.success('Compte enregistre.');
  }

  Future<void> deleteStaff(Staff s) async {
    if (s.id == AuthService.to.userId) {
      Ui.warn('Vous ne pouvez pas supprimer le compte actuellement connecte.');
      return;
    }
    final bool ok = await Ui.confirm(
      title: 'Supprimer le compte de ${s.name} ?',
      message: 'L\'utilisateur ne pourra plus se connecter au logiciel.',
      confirmLabel: 'Supprimer',
      danger: true,
    );
    if (!ok) return;
    await _staffRepo.delete(s.id!);
    await loadStaff();
  }

  Future<void> toggleStaff(Staff s) async {
    await _staffRepo.update(s.copyWith(isActive: !s.isActive));
    await loadStaff();
  }

  // ── Donnees ───────────────────────────────────────────────────────────

  /// Copie le fichier de base vers un emplacement choisi par l'utilisateur.
  Future<void> backup() async {
    try {
      final String? dir = await FilePicker.platform.getDirectoryPath(
        dialogTitle: 'Dossier de sauvegarde',
      );
      if (dir == null) return;
      final String stamp = DateTime.now()
          .toIso8601String()
          .replaceAll(RegExp(r'[:.]'), '-')
          .substring(0, 19);
      final String dest = p.join(dir, 'ironcore_$stamp.db');
      await File(DatabaseProvider.to.dbPath).copy(dest);
      Ui.success('Sauvegarde creee : $dest');
    } catch (e) {
      Ui.error('Sauvegarde impossible : $e');
    }
  }

  /// Ouvre le dossier de donnees dans l'explorateur de fichiers.
  Future<void> openDataFolder() async {
    final String dir = DatabaseProvider.to.dataDir;
    try {
      if (Platform.isWindows) {
        await Process.run('explorer', <String>[dir]);
      } else if (Platform.isMacOS) {
        await Process.run('open', <String>[dir]);
      } else {
        await Process.run('xdg-open', <String>[dir]);
      }
    } catch (_) {
      Ui.info('Dossier des donnees : $dir');
    }
  }

  /// Recree un jeu de donnees de demonstration (efface l'existant).
  Future<void> regenerateDemoData() async {
    final bool ok = await Ui.confirm(
      title: 'Regenerer les donnees de demonstration',
      message:
          'Tous les adherents, abonnements, pointages, ventes et depenses '
          'seront effaces et remplaces par un jeu de donnees fictif. '
          'Le catalogue et les comptes utilisateurs sont conserves.',
      confirmLabel: 'Regenerer',
      danger: true,
    );
    if (!ok) return;
    saving.value = true;
    try {
      await _seed.wipeTransactionalData();
      await _seed.seedDemoData();
      await _face.reloadGallery();
      await computeDbSize();
      Ui.success('Donnees de demonstration regenerees. Actualisez les ecrans.');
    } catch (e) {
      Ui.error('Operation impossible : $e');
    } finally {
      saving.value = false;
    }
  }

  /// Efface toutes les donnees d'exploitation pour demarrer a vide.
  Future<void> wipeData() async {
    final bool ok = await Ui.confirm(
      title: 'Effacer toutes les donnees',
      message:
          'Adherents, abonnements, pointages, ventes, encaissements et depenses '
          'seront definitivement supprimes. Faites une sauvegarde avant.',
      confirmLabel: 'Tout effacer',
      danger: true,
    );
    if (!ok) return;
    await _seed.wipeTransactionalData();
    await _face.reloadGallery();
    await computeDbSize();
    Ui.success('Base remise a zero.');
  }
}
