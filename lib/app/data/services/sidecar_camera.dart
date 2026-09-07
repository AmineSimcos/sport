import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Une webcam servie par le service local (tools/face_engine).
class SidecarDevice {
  const SidecarDevice({
    required this.index,
    required this.name,
    required this.width,
    required this.height,
  });

  final int index;
  final String name;
  final int width;
  final int height;

  String get label => '$name · service local';
}

/// Une image recue du service, accompagnee de sa luminance maximale.
class SidecarFrame {
  const SidecarFrame(this.bytes, this.maxLuminance);

  final Uint8List bytes;

  /// Pixel le plus clair de l'image. Zero signifie une image entierement
  /// noire : la camera fournit un flux, mais son obturateur est ferme ou
  /// elle est coupee par sa touche materielle.
  final int maxLuminance;

  bool get isBlack => maxLuminance == 0;
}

/// Client HTTP de la webcam exposee par le service local.
///
/// Le greffon Flutter `camera_windows` echoue sur certaines webcams de
/// portable la ou OpenCV les ouvre sans peine. Quand le service tourne,
/// IronCore lui delegue l'apercu et les captures plutot que de renoncer au
/// Face ID.
class SidecarCamera {
  SidecarCamera(this.baseUrl);

  final String baseUrl;

  /// Webcams vues par le service ; liste vide s'il est injoignable.
  Future<List<SidecarDevice>> list() async {
    try {
      final http.Response r = await http
          .get(Uri.parse('$baseUrl/cameras'))
          .timeout(const Duration(seconds: 20));
      if (r.statusCode != 200) return const <SidecarDevice>[];
      final Map<String, dynamic> body =
          jsonDecode(r.body) as Map<String, dynamic>;
      if (body['ok'] != true) return const <SidecarDevice>[];
      return (body['cameras'] as List<dynamic>)
          .map((dynamic e) => e as Map<String, dynamic>)
          .map(
            (Map<String, dynamic> m) => SidecarDevice(
              index: (m['index'] as num).toInt(),
              name: m['name'] as String? ?? 'Webcam ${m['index']}',
              width: (m['width'] as num? ?? 0).toInt(),
              height: (m['height'] as num? ?? 0).toInt(),
            ),
          )
          .toList();
    } catch (_) {
      return const <SidecarDevice>[];
    }
  }

  /// Derniere image de la webcam, au format JPEG.
  ///
  /// La premiere demande peut prendre quelques secondes, le temps que la
  /// camera demarre ; les suivantes sont immediates.
  Future<SidecarFrame?> frame(int index, {Duration? timeout}) async {
    try {
      final http.Response r = await http
          .get(Uri.parse('$baseUrl/camera/frame?index=$index'))
          .timeout(timeout ?? const Duration(seconds: 12));
      if (r.statusCode != 200) return null;
      return SidecarFrame(
        r.bodyBytes,
        int.tryParse(r.headers['x-frame-max'] ?? '') ?? 255,
      );
    } catch (_) {
      return null;
    }
  }

  /// Demande au service de relacher la webcam.
  Future<void> close() async {
    try {
      await http
          .post(Uri.parse('$baseUrl/camera/close'))
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      // Le service est peut-etre deja arrete : rien a faire.
    }
  }
}
