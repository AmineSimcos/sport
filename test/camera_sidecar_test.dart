import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:ironcore_gym/app/data/providers/database_provider.dart';
import 'package:ironcore_gym/app/data/services/camera_service.dart';
import 'package:ironcore_gym/app/data/services/settings_service.dart';
import 'package:ironcore_gym/app/data/services/sidecar_camera.dart';

/// Verifie le repli sur le service local de vision.
///
/// Ce test ne s'execute que si le service tourne (tools/face_engine). Sur une
/// machine sans service il est simplement ignore, comme sur l'integration
/// continue : il documente et verifie le chemin de secours utilise quand le
/// greffon Flutter n'arrive pas a ouvrir la webcam du poste.
void main() {
  const String url = 'http://127.0.0.1:8777';
  late Directory tempDir;
  bool serviceUp = false;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // flutter_test installe un client HTTP factice qui refuse toute requete :
    // ce test a besoin du vrai reseau local pour joindre le service.
    HttpOverrides.global = null;
    try {
      final http.Response r = await http
          .get(Uri.parse('$url/health'))
          .timeout(const Duration(seconds: 2));
      serviceUp = r.statusCode == 200;
    } catch (_) {
      serviceUp = false;
    }
    if (!serviceUp) return;

    tempDir = await Directory.systemTemp.createTemp('ironcore_cam');
    await Get.putAsync<DatabaseProvider>(
      () => DatabaseProvider().init(dataDirOverride: tempDir.path),
      permanent: true,
    );
    await Get.putAsync<SettingsService>(
      () => SettingsService().init(),
      permanent: true,
    );
    Get.put<CameraService>(CameraService(), permanent: true);
  });

  tearDownAll(() async {
    if (!serviceUp) return;
    await CameraService.to.release();
    await DatabaseProvider.to.close();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  test('le service local expose des webcams nommees', () async {
    if (!serviceUp) {
      markTestSkipped('service de vision non lance');
      return;
    }
    final List<SidecarDevice> found = await SidecarCamera(url).list();
    expect(found, isNotEmpty, reason: 'aucune webcam vue par le service');
    expect(found.first.name, isNotEmpty);
  });

  test('la camera s\'ouvre et fournit des images', () async {
    if (!serviceUp) {
      markTestSkipped('service de vision non lance');
      return;
    }
    final CameraService cam = CameraService.to;

    final bool ouverte = await cam.acquire();
    expect(ouverte, isTrue, reason: cam.error.value);

    // Dans un test, le greffon Flutter n'existe pas : la seule source
    // possible est le service local.
    expect(cam.viaSidecar.value, isTrue);
    expect(cam.activeDevice.value, startsWith('sidecar:'));
    expect(cam.frame.value, isNotNull);

    final Uint8List? shot = await cam.capture();
    expect(shot, isNotNull);
    expect(shot!.length, greaterThan(1000), reason: 'image JPEG trop petite');
    // Signature JPEG : garantit qu'on recoit bien une image decodable.
    expect(shot.sublist(0, 2), <int>[0xFF, 0xD8]);
  });
}
