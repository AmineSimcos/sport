import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/member.dart';
import '../../../data/services/camera_service.dart';
import '../controllers/members_controller.dart';

/// Enrolement du visage d'un adherent depuis la webcam du poste.
///
/// La photo capturee sert a la fois de photo de profil et de gabarit
/// biometrique, ce qui evite a l'accueil de faire deux manipulations.
class FaceEnrollDialog extends StatefulWidget {
  const FaceEnrollDialog({
    super.key,
    required this.member,
    required this.controller,
  });

  final Member member;
  final MembersController controller;

  static Future<void> open(MembersController c, Member m) =>
      Ui.form<void>(FaceEnrollDialog(member: m, controller: c), width: 560);

  @override
  State<FaceEnrollDialog> createState() => _FaceEnrollDialogState();
}

class _FaceEnrollDialogState extends State<FaceEnrollDialog> {
  /// La webcam est partagee avec la borne de pointage : on l'emprunte le
  /// temps de la fenetre plutot que d'en ouvrir une seconde instance, que
  /// Windows refuserait.
  final CameraService _camera = CameraService.to;

  String _error = '';
  bool _busy = false;
  Uint8List? _shot;
  bool _alsoProfilePhoto = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _camera.release();
    super.dispose();
  }

  Future<void> _init() async {
    final bool ok = await _camera.acquire();
    if (!mounted) return;
    setState(() {
      _error = ok
          ? ''
          : (_camera.error.value.isEmpty
                ? 'Camera indisponible.'
                : _camera.error.value);
    });
  }

  Future<void> _retry() async {
    setState(() => _busy = true);
    final bool ok = await _camera.retry();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = ok ? '' : _camera.error.value;
    });
  }

  Future<void> _capture() async {
    setState(() => _busy = true);
    try {
      final Uint8List? bytes = await _camera.capture();
      if (bytes == null) {
        Ui.warn('Aucune image recue de la webcam.');
        return;
      }
      if (mounted) setState(() => _shot = bytes);
    } catch (e) {
      Ui.error('Capture impossible : $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm() async {
    final Uint8List? bytes = _shot;
    if (bytes == null) return;
    setState(() => _busy = true);
    try {
      final bool ok = await widget.controller.enrollFace(widget.member, bytes);
      if (ok && _alsoProfilePhoto) {
        await widget.controller.savePhotoBytes(widget.member, bytes);
      }
      if (ok && mounted) Get.back<void>();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importFromDisk() async {
    setState(() => _busy = true);
    try {
      final String? path = await widget.controller.pickPhoto(widget.member);
      if (path == null) return;
      Ui.info(
        'Photo importee. Pour le Face ID, capturez le visage depuis la webcam '
        'ou relancez l\'enrolement avec une photo de face.',
      );
      if (mounted) Get.back<void>();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Padding(
      padding: const EdgeInsets.all(26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DialogHeader(
            title: 'Enrolement Face ID',
            subtitle: widget.member.fullName,
            icon: Icons.face_retouching_natural_rounded,
          ),
          const SizedBox(height: 20),
          AspectRatio(
            aspectRatio: 4 / 3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: _preview(p),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Checkbox(
                value: _alsoProfilePhoto,
                onChanged: (bool? v) =>
                    setState(() => _alsoProfilePhoto = v ?? true),
              ),
              Expanded(
                child: Text(
                  'Utiliser aussi cette capture comme photo de profil',
                  style: context.texts.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: p.cardAlt,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.tips_and_updates_outlined,
                  size: 16,
                  color: AppColors.info,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Visage de face, sans casquette ni lunettes de soleil, '
                    'lumiere reguliere : c\'est ce qui rend la reconnaissance fiable.',
                    style: context.texts.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: <Widget>[
              TextButton.icon(
                onPressed: _busy ? null : _importFromDisk,
                icon: const Icon(Icons.upload_file_rounded, size: 16),
                label: const Text('Importer une photo'),
              ),
              const Spacer(),
              if (_shot != null) ...<Widget>[
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => setState(() => _shot = null),
                  icon: const Icon(Icons.replay_rounded, size: 16),
                  label: const Text('Reprendre'),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: _busy ? null : _confirm,
                  icon: const Icon(Icons.check_rounded, size: 17),
                  label: const Text('Enregistrer le visage'),
                ),
              ] else
                FilledButton.icon(
                  onPressed: _busy || !_camera.ready.value ? null : _capture,
                  icon: const Icon(Icons.camera_alt_rounded, size: 17),
                  label: const Text('Capturer'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Flux natif du greffon, ou images JPEG servies par le service local.
  Widget _livePreview() {
    return Obx(() {
      if (_camera.viaSidecar.value) {
        final Uint8List? bytes = _camera.frame.value;
        if (bytes == null) {
          return const CircularProgressIndicator(strokeWidth: 2.4);
        }
        return Image.memory(bytes, gaplessPlayback: true, fit: BoxFit.contain);
      }
      final CameraController? cam = _camera.controller;
      if (cam == null || !cam.value.isInitialized) {
        return const CircularProgressIndicator(strokeWidth: 2.4);
      }
      return AspectRatio(
        aspectRatio: cam.value.aspectRatio,
        child: CameraPreview(cam),
      );
    });
  }

  Widget _preview(AppPalette p) {
    if (_shot != null) {
      return Image.memory(_shot!, fit: BoxFit.cover);
    }
    if (_error.isNotEmpty) {
      return Container(
        color: p.cardAlt,
        child: EmptyState(
          icon: Icons.videocam_off_rounded,
          title: 'Webcam indisponible',
          message: _error,
          compact: true,
          action: OutlinedButton.icon(
            onPressed: _busy ? null : _retry,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Reessayer'),
          ),
        ),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        ColoredBox(
          color: Colors.black,
          child: Center(child: _livePreview()),
        ),
        Center(
          child: Container(
            width: 190,
            height: 240,
            decoration: BoxDecoration(
              border: Border.all(
                color: AppColors.primary.withValues(alpha: .8),
                width: 2.2,
              ),
              borderRadius: BorderRadius.circular(110),
            ),
          ),
        ),
      ],
    );
  }
}
