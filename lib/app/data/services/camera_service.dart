import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../core/values/app_constants.dart';
import 'settings_service.dart';
import 'sidecar_camera.dart';

/// Une source video proposee a l'accueil.
///
/// Deux origines possibles : le greffon Flutter (natif) ou le service local
/// de vision. Les deux sont presentees de la meme facon dans l'interface.
class CameraOption {
  const CameraOption._({
    required this.id,
    required this.label,
    required this.viaSidecar,
    required this.sidecarIndex,
    this.description,
  });

  factory CameraOption.plugin(CameraDescription d) => CameraOption._(
    id: d.name,
    label: _shorten(d.name),
    viaSidecar: false,
    sidecarIndex: -1,
    description: d,
  );

  factory CameraOption.sidecar(SidecarDevice d) => CameraOption._(
    id: 'sidecar:${d.index}',
    label: d.label,
    viaSidecar: true,
    sidecarIndex: d.index,
  );

  final String id;
  final String label;
  final bool viaSidecar;
  final int sidecarIndex;
  final CameraDescription? description;

  /// Les noms Windows embarquent le chemin du peripherique : illisible dans
  /// un menu. On ne garde que la partie lisible.
  static String _shorten(String name) {
    final int cut = name.indexOf(' <');
    return cut > 0 ? name.substring(0, cut) : name;
  }
}

/// Proprietaire unique de la webcam du poste.
///
/// Trois problemes sont traites ici :
///
/// * Sous Windows, le greffon refuse d'ouvrir deux fois le meme peripherique.
///   La camera est donc partagee par comptage de references entre la borne de
///   pointage et la fenetre d'enrolement.
/// * Certaines webcams de portable ne s'ouvrent pas du tout via le greffon
///   (erreur MediaFoundation « l'objet specifie n'existe pas »). On bascule
///   alors sur le service local, qui les ouvre via OpenCV.
/// * Les machines exposent des peripheriques fantomes (camera infrarouge de
///   Windows Hello, webcams virtuelles de telephone). Les sources sont donc
///   essayees dans un ordre raisonne jusqu'a ce que l'une reponde.
class CameraService extends GetxService {
  static CameraService get to => Get.find<CameraService>();

  final RxBool ready = false.obs;
  final RxString error = ''.obs;

  /// Sources disponibles, greffon et service local confondus.
  final RxList<CameraOption> devices = <CameraOption>[].obs;
  final RxString activeDevice = ''.obs;

  /// Vrai lorsque l'image vient du service local et non du greffon.
  final RxBool viaSidecar = false.obs;

  /// Derniere image recue du service local (mode sidecar uniquement).
  final Rxn<Uint8List> frame = Rxn<Uint8List>();

  /// Vrai quand la camera fournit un flux entierement noir : obturateur
  /// ferme, ou camera coupee par sa touche materielle. C'est un cas courant
  /// sur les portables, et il ne doit pas passer pour une panne du logiciel.
  final RxBool blackFrame = false.obs;

  CameraController? _controller;
  int _users = 0;
  Future<bool>? _opening;

  Timer? _feed;
  bool _fetching = false;
  int _sidecarIndex = 0;

  SidecarCamera get _sidecar => SidecarCamera(SettingsService.to.faceEngineUrl);

  CameraController? get controller => _controller;

  bool get isOpen => viaSidecar.value
      ? frame.value != null
      : (_controller?.value.isInitialized ?? false);

  /// Resolutions suffisantes pour le pointage facial, de la plus confortable
  /// a la plus legere. Le preset max est evite : les webcams virtuelles
  /// Media Foundation echouent frequemment faute de ressources.
  ///
  /// Le greffon demande a MediaFoundation un format precis : si la camera ne
  /// le propose pas, l'ouverture echoue. On descend en resolution plutot que
  /// d'abandonner.
  static const List<ResolutionPreset> _presets = <ResolutionPreset>[
    ResolutionPreset.medium,
    ResolutionPreset.low,
  ];

  // ── Classement des sources ────────────────────────────────────────────

  /// Camera infrarouge (Windows Hello) : image inexploitable et peripherique
  /// souvent verrouille par le systeme.
  static bool _isInfrared(String name) {
    final String n = name.toLowerCase();
    return n.contains(' ir ') ||
        n.startsWith('ir ') ||
        n.endsWith(' ir') ||
        n.contains('infrared');
  }

  /// Camera virtuelle (telephone utilise comme webcam, OBS...). Windows les
  /// enumere meme quand le logiciel correspondant est ferme.
  static bool _isVirtual(String name) {
    final String n = name.toLowerCase();
    const List<String> marqueurs = <String>[
      'virtual',
      'virtuel',
      'obs',
      'iriun',
      'droidcam',
      'epoccam',
      'manycam',
      'splitcam',
    ];
    return marqueurs.any(n.contains);
  }

  /// Le classement se fait sur le libelle : l'identifiant d'une source du
  /// service local est un simple index, sans nom de peripherique.
  int _rank(CameraOption o) {
    if (_isInfrared(o.label)) return 4;
    if (_isVirtual(o.label)) return 3;
    return o.viaSidecar ? 1 : 0; // le greffon d'abord, il est plus direct
  }

  /// Ordre d'essai : la source retenue precedemment d'abord, puis les autres
  /// du plus fiable au moins fiable.
  List<CameraOption> _ordered(List<CameraOption> all) {
    final String saved = SettingsService.to.cameraDevice;
    final List<CameraOption> rest = <CameraOption>[
      for (final CameraOption o in all)
        if (o.id != saved) o,
    ]..sort((CameraOption a, CameraOption b) => _rank(a).compareTo(_rank(b)));

    final CameraOption? preferee = all.firstWhereOrNull(
      (CameraOption o) => o.id == saved,
    );
    return <CameraOption>[if (preferee != null) preferee, ...rest];
  }

  // ── Cycle de vie ──────────────────────────────────────────────────────

  /// Reserve la camera pour l'appelant.
  ///
  /// Chaque appel doit etre suivi d'un [release] lorsque l'ecran se ferme.
  Future<bool> acquire() async {
    _users++;
    return _ensureOpen();
  }

  /// Libere la reference ; la camera est fermee quand plus personne ne
  /// l'utilise.
  Future<void> release() async {
    _users = _users > 0 ? _users - 1 : 0;
    if (_users == 0) await _close();
  }

  /// Ferme puis rouvre : utilise par le bouton « Reessayer ».
  ///
  /// Le greffon natif n'est pas remis dans la boucle ici. Sur un poste ou il
  /// a deja tout rate, chaque tentative gele l'interface et fait remonter une
  /// erreur interne du greffon : la reessayer a chaque clic ne rend service a
  /// personne. Choisir explicitement une source du greffon lui redonne sa
  /// chance, tout comme [rescanPlugin].
  Future<bool> retry() async {
    await _close();
    return _ensureOpen();
  }

  /// Redonne sa chance au greffon Flutter, par exemple apres avoir branche
  /// une nouvelle webcam.
  Future<bool> rescanPlugin() async {
    await SettingsService.to.write(AppConstants.kCameraPluginBroken, '0');
    return retry();
  }

  /// Retient la source choisie ; elle est rouverte si un ecran s'en sert deja.
  Future<bool> selectDevice(String id) async {
    await SettingsService.to.write(AppConstants.kCameraDevice, id);
    // Demander explicitement une source du greffon vaut autorisation de le
    // reessayer, meme s'il avait ete mis de cote.
    if (id.isNotEmpty && !id.startsWith('sidecar:')) {
      await SettingsService.to.write(AppConstants.kCameraPluginBroken, '0');
    }
    if (_users > 0) return retry();
    await _close();
    activeDevice.value = id;
    return false;
  }

  /// Enumere les sources sans ouvrir de flux : la led reste eteinte.
  Future<List<CameraOption>> refreshDevices() async {
    final List<CameraOption> found = <CameraOption>[];
    try {
      found.addAll((await availableCameras()).map(CameraOption.plugin));
    } catch (e) {
      debugPrint('CameraService : enumeration du greffon impossible ($e)');
    }
    found.addAll((await _sidecar.list()).map(CameraOption.sidecar));
    devices.value = found;
    if (found.isEmpty) {
      error.value = 'Aucune webcam detectee sur ce poste.';
    }
    return found;
  }

  Future<bool> _ensureOpen() {
    if (isOpen) return Future<bool>.value(true);
    return _opening ??= _open().whenComplete(() => _opening = null);
  }

  Future<bool> _open() async {
    await _closeSources();
    error.value = '';

    final List<CameraOption> options = await refreshDevices();
    if (options.isEmpty) {
      ready.value = false;
      return false;
    }

    // Un choix explicite n'est jamais contourne : on n'essaie que celui-la.
    final String impose = SettingsService.to.cameraDevice;
    final CameraOption? choisie = impose.isEmpty
        ? null
        : options.firstWhereOrNull((CameraOption o) => o.id == impose);

    if (impose.isNotEmpty && choisie == null) {
      ready.value = false;
      error.value =
          'La camera choisie n\'est plus disponible. Selectionnez-en une '
          'autre, ou revenez au choix automatique.';
      return false;
    }

    final List<CameraOption> ordre;
    if (choisie != null) {
      ordre = <CameraOption>[choisie];
      activeDevice.value = choisie.id;
    } else {
      // Le greffon est mis de cote sur les postes ou il a deja tout rate :
      // ses tentatives figent l'interface plusieurs secondes pour rien.
      final bool ignorerGreffon = SettingsService.to.cameraPluginBroken;
      ordre = _ordered(
        options,
      ).where((CameraOption o) => o.viaSidecar || !ignorerGreffon).toList();
    }

    String? dernierEchec;
    bool greffonEssaye = false;
    for (final CameraOption option in ordre) {
      if (!option.viaSidecar) greffonEssaye = true;
      final String? echec = option.viaSidecar
          ? await _openSidecar(option)
          : await _openPlugin(
              option,
              presets: choisie != null ? _presets : _firstPassPresets(option),
            );
      if (echec == null) {
        // Memorise comme repli automatique, sans ecraser un choix explicite.
        await SettingsService.to.write(AppConstants.kCameraAuto, option.id);
        activeDevice.value = option.id;
        ready.value = true;
        return true;
      }
      dernierEchec = echec;
    }

    if (greffonEssaye && choisie == null) {
      await SettingsService.to.write(AppConstants.kCameraPluginBroken, '1');
    }
    ready.value = false;
    error.value = dernierEchec ?? 'Aucune webcam n\'a pu etre ouverte.';
    return false;
  }

  /// Seule la source deja retenue merite qu'on essaie plusieurs resolutions ;
  /// les autres ne sont sondees qu'en resolution moyenne.
  List<ResolutionPreset> _firstPassPresets(CameraOption option) {
    final bool preferee = option.id == SettingsService.to.cameraAuto;
    return preferee
        ? _presets
        : const <ResolutionPreset>[ResolutionPreset.medium];
  }

  /// Tente l'ouverture via le greffon ; retourne le message d'echec ou null.
  ///
  /// [presets] est volontairement court au premier passage : chaque essai
  /// gele brievement l'interface, et l'accueil ne doit pas rester bloque
  /// pendant qu'on epuise toutes les combinaisons.
  Future<String?> _openPlugin(
    CameraOption option, {
    List<ResolutionPreset> presets = _presets,
  }) async {
    final CameraDescription? d = option.description;
    if (d == null) return 'source invalide';

    String? dernier;
    for (final ResolutionPreset preset in presets) {
      final CameraController c = CameraController(
        d,
        preset,
        enableAudio: false,
      );
      // La reference est gardee des la construction : si initialize() echoue,
      // la camera native existe deja cote greffon et doit etre liberee, sinon
      // toute ouverture suivante repond « device id already exists ».
      _controller = c;
      try {
        await c.initialize();
        viaSidecar.value = false;
        debugPrint('CameraService : ${option.label} ouverte (${preset.name})');
        return null;
      } catch (e) {
        dernier = _readable(e);
        debugPrint(
          'CameraService : echec ${option.label} en ${preset.name} -> $e',
        );
        await _disposeController();
      }
    }
    return dernier;
  }

  /// Tente l'ouverture via le service local ; retourne le message d'echec.
  Future<String?> _openSidecar(CameraOption option) async {
    final SidecarFrame? first = await _sidecar.frame(
      option.sidecarIndex,
      timeout: const Duration(seconds: 15),
    );
    if (first == null) return 'Le service local ne rend pas d\'image.';

    _sidecarIndex = option.sidecarIndex;
    frame.value = first.bytes;
    blackFrame.value = first.isBlack;
    viaSidecar.value = true;
    _startFeed();
    debugPrint('CameraService : ${option.label} ouverte via le service local');
    return null;
  }

  /// Rafraichit l'apercu du service local a une cadence confortable.
  void _startFeed() {
    _feed?.cancel();
    _feed = Timer.periodic(const Duration(milliseconds: 70), (_) async {
      if (_fetching) return;
      _fetching = true;
      try {
        final SidecarFrame? shot = await _sidecar.frame(
          _sidecarIndex,
          timeout: const Duration(seconds: 5),
        );
        if (shot != null) {
          frame.value = shot.bytes;
          blackFrame.value = shot.isBlack;
        }
      } finally {
        _fetching = false;
      }
    });
  }

  // ── Capture ───────────────────────────────────────────────────────────

  /// Prend une photo, quelle que soit la source active.
  Future<Uint8List?> capture() async {
    if (viaSidecar.value) {
      final SidecarFrame? shot = await _sidecar.frame(_sidecarIndex);
      return shot?.bytes ?? frame.value;
    }
    final CameraController? c = _controller;
    if (c == null || !c.value.isInitialized) return null;
    final XFile shot = await c.takePicture();
    return shot.readAsBytes();
  }

  // ── Fermeture ─────────────────────────────────────────────────────────

  Future<void> _close() async {
    await _closeSources();
    ready.value = false;
    activeDevice.value = '';
  }

  Future<void> _closeSources() async {
    _feed?.cancel();
    _feed = null;
    if (viaSidecar.value) {
      await _sidecar.close();
      frame.value = null;
      viaSidecar.value = false;
    }
    blackFrame.value = false;
    await _disposeController();
  }

  Future<void> _disposeController() async {
    final CameraController? c = _controller;
    _controller = null;
    if (c == null) return;
    try {
      await c.dispose();
    } catch (_) {
      // Une camera deja fermee par le systeme n'est pas une erreur ici.
    }
    // Sous Windows, dispose() rend la main avant que le peripherique soit
    // reellement relache : recreer aussitot echouerait.
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }

  /// Traduit les erreurs du greffon en message comprehensible a l'accueil.
  String _readable(Object e) {
    if (e is! CameraException) return 'Camera indisponible : $e';
    final String code = e.code.toLowerCase();
    final String message = (e.description ?? '').toLowerCase();
    if (message.contains('already exists')) {
      return 'La webcam n\'a pas ete liberee correctement. '
          'Utilisez « Reessayer ».';
    }
    if (message.contains('in use') || message.contains('busy')) {
      return 'Cette webcam est utilisee par un autre logiciel '
          '(ou par Windows Hello).';
    }
    if (code.contains('access') || code.contains('permission')) {
      return 'Windows bloque l\'acces a la camera. Autorisez-le dans '
          'Parametres > Confidentialite > Camera.';
    }
    return 'Windows refuse d\'ouvrir cette webcam pour l\'application '
        '(${e.description ?? e.code}). Lancez le service local '
        'tools/face_engine : il sait l\'ouvrir malgre tout.';
  }

  @override
  void onClose() {
    _feed?.cancel();
    _disposeController();
    super.onClose();
  }
}
