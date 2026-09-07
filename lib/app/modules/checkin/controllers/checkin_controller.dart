import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../core/utils/extensions.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/attendance.dart';
import '../../../data/models/check_in_result.dart';
import '../../../data/models/member.dart';
import '../../../data/models/member_view.dart';
import '../../../data/repositories/attendance_repository.dart';
import '../../../data/repositories/member_repository.dart';
import '../../../data/services/camera_service.dart';
import '../../../data/services/face_service.dart';
import '../../../data/services/settings_service.dart';

/// Methode d'identification selectionnee sur l'ecran de pointage.
enum CheckInMode { face, card, manual }

/// Pilote l'accueil : reconnaissance faciale, lecture de carte QR et
/// recherche manuelle, avec le journal des entrees du jour.
class CheckInController extends GetxController {
  CheckInController(this._attendance, this._members, this._face, this._camera);

  final AttendanceRepository _attendance;
  final MemberRepository _members;
  final FaceService _face;
  final CameraService _camera;

  // ── Etat general ──────────────────────────────────────────────────────
  final Rx<CheckInMode> mode = CheckInMode.face.obs;
  final Rxn<CheckInResult> result = Rxn<CheckInResult>();
  final RxBool processing = false.obs;
  final RxList<Attendance> todayList = <Attendance>[].obs;

  // ── Camera ────────────────────────────────────────────────────────────
  //
  // La webcam appartient a CameraService : plusieurs ecrans peuvent la
  // demander sans que le greffon Windows refuse une seconde ouverture.
  final RxBool autoScan = true.obs;
  final RxDouble lastScore = 0.0.obs;

  RxBool get cameraReady => _camera.ready;
  RxString get cameraError => _camera.error;
  CameraController? get camera => _camera.controller;
  RxList<CameraOption> get cameraDevices => _camera.devices;
  RxString get activeCamera => _camera.activeDevice;

  /// Vrai quand l'image vient du service local plutot que du greffon.
  RxBool get viaSidecar => _camera.viaSidecar;

  /// Vrai quand la camera envoie une image entierement noire.
  RxBool get cameraBlack => _camera.blackFrame;
  Rxn<Uint8List> get cameraFrame => _camera.frame;

  /// Change de webcam depuis l'ecran de pointage (poste a plusieurs cameras).
  /// Impose une source video, ou revient au choix automatique si [id] est
  /// vide. Le choix est respecte meme s'il echoue : l'accueil doit savoir que
  /// c'est bien la camera demandee qui pose probleme.
  Future<void> selectCamera(String id) async {
    await _camera.selectDevice(id);
    if (_camera.isOpen) _startAutoScan();
  }

  Timer? _scanTimer;
  Timer? _resultTimer;

  /// Empeche deux analyses simultanees (une prise de vue dure ~300 ms).
  bool _busy = false;

  /// Vrai tant que ce controleur detient une reference sur la webcam.
  bool _holdsCamera = false;

  // ── Carte QR / douchette ──────────────────────────────────────────────
  final RxString scanBuffer = ''.obs;

  // ── Recherche manuelle ────────────────────────────────────────────────
  final RxString query = ''.obs;
  final RxList<MemberView> searchResults = <MemberView>[].obs;

  bool get sidecarOn => _face.sidecarAvailable.value;
  String get engineName => _face.engine.name;
  int get enrolledCount => _face.enrolledCount;

  @override
  void onInit() {
    super.onInit();
    loadToday();
    initCamera();
  }

  @override
  void onClose() {
    _scanTimer?.cancel();
    _resultTimer?.cancel();
    if (_holdsCamera) _camera.release();
    super.onClose();
  }

  Future<void> loadToday() async {
    todayList.value = await _attendance.today();
  }

  // ── Camera ────────────────────────────────────────────────────────────

  /// Reserve la webcam partagee et lance le balayage si elle repond.
  Future<void> initCamera() async {
    if (!_holdsCamera) {
      _holdsCamera = true;
      await _camera.acquire();
    } else {
      await _camera.retry();
    }
    if (_camera.isOpen) _startAutoScan();
  }

  void toggleAutoScan() {
    autoScan.toggle();
    if (autoScan.value) {
      _startAutoScan();
    } else {
      _scanTimer?.cancel();
    }
  }

  /// La plateforme Windows ne fournit pas de flux d'images continu : on
  /// echantillonne donc une photo toutes les 1,5 s tant que la borne est
  /// en mode Face ID.
  void _startAutoScan() {
    _scanTimer?.cancel();
    if (!autoScan.value) return;
    _scanTimer = Timer.periodic(
      const Duration(milliseconds: 1500),
      (_) => _tick(),
    );
  }

  Future<void> _tick() async {
    if (mode.value != CheckInMode.face) return;
    if (!cameraReady.value || _busy || processing.value) return;
    if (result.value != null) return; // un resultat est affiche
    await captureAndIdentify(silent: true);
  }

  /// Prend une photo et tente d'identifier le visage.
  ///
  /// En mode silencieux (balayage automatique), l'absence de correspondance
  /// n'affiche pas d'erreur : la borne continue simplement d'attendre.
  Future<void> captureAndIdentify({bool silent = false}) async {
    if (!cameraReady.value) return;
    _busy = true;
    try {
      final Uint8List? bytes = await _camera.capture();
      if (bytes == null) return;
      final FaceMatch? match = await _face.identify(bytes);

      if (match == null) {
        lastScore.value = 0;
        if (!silent) {
          _show(const CheckInResult.failure(CheckInOutcome.unknownFace));
        }
        return;
      }
      lastScore.value = match.score;
      await _register(
        match.member,
        method: CheckInMethod.face,
        confidence: match.score,
      );
    } catch (e) {
      if (!silent) Ui.error('Capture impossible : $e');
    } finally {
      _busy = false;
    }
  }

  // ── Carte QR ──────────────────────────────────────────────────────────

  /// Traite le contenu lu par la douchette USB ou saisi au clavier.
  Future<void> submitCode(String raw) async {
    final String code = raw.trim();
    scanBuffer.value = '';
    if (code.isEmpty) return;
    processing.value = true;
    try {
      final CheckInResult r = await _attendance.checkInByCode(
        code,
        cooldownMinutes: SettingsService.to.checkInCooldown,
      );
      _show(r);
    } finally {
      processing.value = false;
    }
  }

  // ── Recherche manuelle ────────────────────────────────────────────────

  Future<void> search(String q) async {
    query.value = q;
    if (q.trim().length < 2) {
      searchResults.clear();
      return;
    }
    final List<MemberView> found = await _members.views(query: q);
    searchResults.value = found.take(12).toList();
  }

  Future<void> checkInManually(Member m) async {
    await _register(m, method: CheckInMethod.manual);
    query.value = '';
    searchResults.clear();
  }

  /// Force l'entree malgre un refus (decision de l'accueil).
  Future<void> forceEntry() async {
    final Member? m = result.value?.member;
    if (m == null) return;
    processing.value = true;
    try {
      final CheckInResult r = await _attendance.checkIn(
        m,
        method: CheckInMethod.manual,
        force: true,
        cooldownMinutes: 0,
      );
      _show(r);
      await loadToday();
    } finally {
      processing.value = false;
    }
  }

  Future<void> _register(
    Member m, {
    required CheckInMethod method,
    double? confidence,
  }) async {
    processing.value = true;
    try {
      final CheckInResult r = await _attendance.checkIn(
        m,
        method: method,
        confidence: confidence,
        cooldownMinutes: SettingsService.to.checkInCooldown,
      );
      _show(r);
      if (r.outcome == CheckInOutcome.granted) await loadToday();
    } finally {
      processing.value = false;
    }
  }

  /// Affiche le resultat puis efface l'ecran apres quelques secondes pour
  /// laisser la place a l'adherent suivant.
  void _show(CheckInResult r) {
    result.value = r;
    _resultTimer?.cancel();
    _resultTimer = Timer(Duration(seconds: r.granted ? 5 : 8), clearResult);
  }

  void clearResult() {
    _resultTimer?.cancel();
    result.value = null;
  }

  void setMode(CheckInMode m) {
    mode.value = m;
    clearResult();
    if (m == CheckInMode.face) {
      _startAutoScan();
    } else {
      _scanTimer?.cancel();
    }
  }

  Future<void> retryEngine() async {
    await _face.probeEngine();
    await _face.reloadGallery();
    update();
  }

  /// Journal du jour regroupe par methode, pour la synthese laterale.
  Map<CheckInMethod, int> get todayByMethod {
    final Map<CheckInMethod, int> out = <CheckInMethod, int>{
      for (final CheckInMethod m in CheckInMethod.values) m: 0,
    };
    for (final Attendance a in todayList) {
      out[a.method] = (out[a.method] ?? 0) + 1;
    }
    return out;
  }

  int get distinctToday =>
      todayList.map((Attendance a) => a.memberId).toSet().length;

  /// Nombre d'entrees enregistrees dans l'heure ecoulee.
  int get lastHourCount {
    final DateTime since = DateTime.now().subtract(const Duration(hours: 1));
    return todayList.where((Attendance a) => a.checkInAt.isAfter(since)).length;
  }

  bool get isToday =>
      todayList.isNotEmpty &&
      todayList.first.checkInAt.isSameDay(DateTime.now());

  @visibleForTesting
  Future<void> debugIdentify(Uint8List bytes) async {
    final FaceMatch? m = await _face.identify(bytes);
    if (m != null) await _register(m.member, method: CheckInMethod.face);
  }
}
