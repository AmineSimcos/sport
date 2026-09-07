import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

import '../models/member.dart';
import '../repositories/member_repository.dart';
import 'settings_service.dart';

/// Moteur capable de transformer une photo en vecteur biometrique.
abstract class FaceEngine {
  String get name;
  Future<bool> ping();
  Future<List<double>?> embed(Uint8List imageBytes);
}

/// Moteur de production : delegue le calcul a un service local (sidecar
/// Python fourni dans tools/face_engine) expose en HTTP sur la machine.
///
/// Contrat attendu :
///   GET  /health           -> 200
///   POST /embed  {image}   -> { "ok": true, "embedding": [...], "faces": 1 }
class HttpFaceEngine implements FaceEngine {
  HttpFaceEngine(this.baseUrl);

  final String baseUrl;

  @override
  String get name => 'Moteur local (sidecar)';

  @override
  Future<bool> ping() async {
    try {
      final http.Response r = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 2));
      if (r.statusCode != 200) return false;
      // Le service peut tourner pour la seule webcam : dans ce cas il ne sait
      // pas calculer d'empreinte, et la borne doit l'annoncer clairement.
      final Map<String, dynamic> body =
          jsonDecode(r.body) as Map<String, dynamic>;
      return body['recognition'] != false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<double>?> embed(Uint8List imageBytes) async {
    try {
      final http.Response r = await http
          .post(
            Uri.parse('$baseUrl/embed'),
            headers: const <String, String>{
              'Content-Type': 'application/json',
            },
            body: jsonEncode(<String, String>{
              'image': base64Encode(imageBytes),
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return null;
      final Map<String, dynamic> body =
          jsonDecode(r.body) as Map<String, dynamic>;
      if (body['ok'] != true) return null;
      final List<dynamic>? emb = body['embedding'] as List<dynamic>?;
      if (emb == null || emb.isEmpty) return null;
      return FaceMath.normalize(
        emb.map((dynamic e) => (e as num).toDouble()).toList(),
      );
    } catch (_) {
      return null;
    }
  }
}

/// Moteur de repli, 100 % Dart, sans dependance externe.
///
/// Il construit une signature a partir de l'image (histogrammes de gradients
/// sur une grille) : suffisant pour demontrer le flux d'enrolement et de
/// pointage sur un poste sans sidecar, mais nettement moins discriminant
/// qu'un vrai reseau de reconnaissance faciale. A n'utiliser qu'en demo.
class BuiltInFaceEngine implements FaceEngine {
  @override
  String get name => 'Moteur integre (demo)';

  @override
  Future<bool> ping() async => true;

  @override
  Future<List<double>?> embed(Uint8List imageBytes) async {
    final img.Image? decoded = img.decodeImage(imageBytes);
    if (decoded == null) return null;

    // Recadrage central carre : le visage occupe le centre du cadre de la borne.
    final int side = math.min(decoded.width, decoded.height);
    final img.Image square = img.copyCrop(
      decoded,
      x: (decoded.width - side) ~/ 2,
      y: (decoded.height - side) ~/ 2,
      width: side,
      height: side,
    );
    final img.Image small = img.grayscale(
      img.copyResize(square, width: 64, height: 64),
    );

    const int cells = 8; // grille 8x8
    const int bins = 8; // 8 orientations de gradient
    final List<double> feat = List<double>.filled(cells * cells * bins, 0);
    final int cell = 64 ~/ cells;

    for (int y = 1; y < 63; y++) {
      for (int x = 1; x < 63; x++) {
        final double gx = small.getPixel(x + 1, y).luminanceNormalized
                .toDouble() -
            small.getPixel(x - 1, y).luminanceNormalized.toDouble();
        final double gy = small.getPixel(x, y + 1).luminanceNormalized
                .toDouble() -
            small.getPixel(x, y - 1).luminanceNormalized.toDouble();
        final double mag = math.sqrt(gx * gx + gy * gy);
        if (mag < 0.01) continue;
        double angle = math.atan2(gy, gx);
        if (angle < 0) angle += math.pi; // gradients non signes
        final int bin = ((angle / math.pi) * bins).floor().clamp(0, bins - 1);
        final int cx = (x ~/ cell).clamp(0, cells - 1);
        final int cy = (y ~/ cell).clamp(0, cells - 1);
        feat[(cy * cells + cx) * bins + bin] += mag;
      }
    }
    return FaceMath.normalize(feat);
  }
}

/// Resultat d'une identification.
class FaceMatch {
  const FaceMatch(this.member, this.score);
  final Member member;
  final double score;
}

/// Fonctions vectorielles partagees.
class FaceMath {
  FaceMath._();

  /// Normalise un vecteur (norme L2 = 1) pour que le cosinus se reduise
  /// a un simple produit scalaire.
  static List<double> normalize(List<double> v) {
    double norm = 0;
    for (final double x in v) {
      norm += x * x;
    }
    norm = math.sqrt(norm);
    if (norm == 0) return v;
    return v.map((double x) => x / norm).toList();
  }

  static double cosine(List<double> a, List<double> b) {
    final int n = math.min(a.length, b.length);
    double dot = 0;
    double na = 0;
    double nb = 0;
    for (int i = 0; i < n; i++) {
      dot += a[i] * b[i];
      na += a[i] * a[i];
      nb += b[i] * b[i];
    }
    if (na == 0 || nb == 0) return 0;
    return dot / (math.sqrt(na) * math.sqrt(nb));
  }
}

/// Enrolement et identification faciale.
class FaceService extends GetxService {
  static FaceService get to => Get.find<FaceService>();

  final MemberRepository _members = MemberRepository();

  /// Vrai si le sidecar de reconnaissance repond ; sinon on retombe sur le
  /// moteur integre et l'interface le signale a l'utilisateur.
  final RxBool sidecarAvailable = false.obs;
  final RxBool checking = false.obs;

  late FaceEngine _engine;
  FaceEngine get engine => _engine;

  /// Cache des gabarits, recharge apres chaque enrolement.
  List<Member> _gallery = <Member>[];
  int get enrolledCount => _gallery.length;

  Future<FaceService> init() async {
    _engine = BuiltInFaceEngine();
    await probeEngine();
    await reloadGallery();
    return this;
  }

  /// Teste la presence du sidecar et selectionne le moteur a utiliser.
  Future<bool> probeEngine() async {
    checking.value = true;
    try {
      final HttpFaceEngine http =
          HttpFaceEngine(SettingsService.to.faceEngineUrl);
      final bool ok = await http.ping();
      sidecarAvailable.value = ok;
      _engine = ok ? http : BuiltInFaceEngine();
      return ok;
    } finally {
      checking.value = false;
    }
  }

  Future<void> reloadGallery() async {
    _gallery = await _members.withFaceTemplates();
  }

  Future<List<double>?> embed(Uint8List bytes) => _engine.embed(bytes);

  /// Enregistre le gabarit d'un membre a partir d'une photo.
  Future<bool> enroll(int memberId, Uint8List bytes) async {
    final List<double>? emb = await _engine.embed(bytes);
    if (emb == null) return false;
    await _members.saveFace(memberId, emb);
    await reloadGallery();
    return true;
  }

  Future<void> removeTemplate(int memberId) async {
    await _members.saveFace(memberId, null);
    await reloadGallery();
  }

  /// Cherche le membre le plus proche du visage presente.
  ///
  /// Retourne `null` si aucun gabarit ne depasse le seuil configure.
  Future<FaceMatch?> identify(Uint8List bytes, {double? threshold}) async {
    if (_gallery.isEmpty) return null;
    final List<double>? probe = await _engine.embed(bytes);
    if (probe == null) return null;
    return identifyFromEmbedding(probe, threshold: threshold);
  }

  FaceMatch? identifyFromEmbedding(List<double> probe, {double? threshold}) {
    final double t = threshold ?? SettingsService.to.faceThreshold;
    Member? best;
    double bestScore = -1;
    for (final Member m in _gallery) {
      final List<double>? tpl = m.faceEmbedding;
      if (tpl == null || tpl.isEmpty) continue;
      final double s = FaceMath.cosine(probe, tpl);
      if (s > bestScore) {
        bestScore = s;
        best = m;
      }
    }
    if (best == null || bestScore < t) return null;
    return FaceMatch(best, bestScore);
  }
}
