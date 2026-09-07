import 'dart:typed_data';

import 'package:camera/camera.dart';

import '../../../data/services/camera_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/member_avatar.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../data/models/attendance.dart';
import '../../../data/models/member_view.dart';
import '../../home/controllers/home_controller.dart';
import '../controllers/checkin_controller.dart';
import '../widgets/result_card.dart';

/// Poste d'accueil : Face ID, carte QR et recherche manuelle.
class CheckInView extends GetView<CheckInController> {
  const CheckInView({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) {
          // Sous 980 px, le journal lateral prendrait la place de la zone
          // d'identification : on le retire, il reste consultable ailleurs.
          final bool showJournal = box.maxWidth > 980;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Expanded(flex: 7, child: CheckInStation()),
              if (showJournal) ...<Widget>[
                const SizedBox(width: 16),
                SizedBox(width: 360, child: _TodayPanel()),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Bloc central d'identification, reutilise par le mode borne plein ecran.
class CheckInStation extends GetView<CheckInController> {
  const CheckInStation({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Obx(
          () => Row(
            children: <Widget>[
              SegmentedFilter<CheckInMode>(
                value: controller.mode.value,
                onChanged: controller.setMode,
                items: const <CheckInMode, String>{
                  CheckInMode.face: 'Face ID',
                  CheckInMode.card: 'Carte QR',
                  CheckInMode.manual: 'Recherche',
                },
              ),
              const SizedBox(width: 12),
              Flexible(child: _EngineBadge()),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: Obx(() {
            final Widget panel = switch (controller.mode.value) {
              CheckInMode.face => const _FacePanel(),
              CheckInMode.card => const _CardPanel(),
              CheckInMode.manual => const _ManualPanel(),
            };

            return Stack(
              children: <Widget>[
                Positioned.fill(child: panel),
                if (controller.result.value != null)
                  Positioned.fill(
                    child: ColoredBox(
                      color: context.palette.background.withValues(alpha: .82),
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(12),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: CheckInResultCard(
                              result: controller.result.value!,
                              onDismiss: controller.clearResult,
                              onForce: controller.result.value!.member == null
                                  ? null
                                  : controller.forceEntry,
                              onRenew: controller.result.value!.member == null
                                  ? null
                                  : () {
                                      controller.clearResult();
                                      Get.find<HomeController>().go(3);
                                    },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          }),
        ),
      ],
    );
  }
}

/// Indique quel moteur de reconnaissance est actif.
class _EngineBadge extends GetView<CheckInController> {
  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final bool on = controller.sidecarOn;
      return Tooltip(
        message: on
            ? 'Le service de reconnaissance faciale repond.'
            : 'Sidecar injoignable : moteur integre (demo) utilise. '
                  'Lancez tools/face_engine pour une reconnaissance fiable.',
        child: InkWell(
          onTap: controller.retryEngine,
          borderRadius: BorderRadius.circular(999),
          child: StatusPill(
            label: on
                ? 'Moteur facial connecte · ${controller.enrolledCount} profils'
                : 'Moteur demo · ${controller.enrolledCount} profils',
            color: on ? AppColors.success : AppColors.warning,
            icon: on ? Icons.verified_rounded : Icons.warning_amber_rounded,
            dense: true,
          ),
        ),
      );
    });
  }
}

// ── Face ID ─────────────────────────────────────────────────────────────

class _FacePanel extends GetView<CheckInController> {
  const _FacePanel();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Obx(() {
        if (!controller.cameraReady.value) {
          return EmptyState(
            icon: Icons.videocam_off_rounded,
            title: 'Webcam indisponible',
            message: controller.cameraError.value.isEmpty
                ? 'Initialisation de la camera...'
                : controller.cameraError.value,
            action: Column(
              children: <Widget>[
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: <Widget>[
                    FilledButton.icon(
                      onPressed: controller.initCamera,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Reessayer'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => controller.setMode(CheckInMode.card),
                      icon: const Icon(Icons.qr_code_2_rounded, size: 16),
                      label: const Text('Passer a la carte QR'),
                    ),
                  ],
                ),
                if (controller.cameraDevices.length > 1) ...<Widget>[
                  const SizedBox(height: 18),
                  const CameraPicker(),
                ],
              ],
            ),
          );
        }

        return Column(
          children: <Widget>[
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    ColoredBox(
                      color: Colors.black,
                      child: Center(child: _Preview()),
                    ),
                    const _FaceFrame(),
                    const _BlackFrameNotice(),
                    if (controller.processing.value)
                      Positioned.fill(
                        child: ColoredBox(
                          color: Colors.black54,
                          child: const Center(
                            child: SizedBox(
                              width: 32,
                              height: 32,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      left: 14,
                      top: 14,
                      child: StatusPill(
                        label: controller.autoScan.value
                            ? 'Balayage automatique'
                            : 'Balayage en pause',
                        color: controller.autoScan.value
                            ? AppColors.success
                            : AppColors.warning,
                        icon: controller.autoScan.value
                            ? Icons.radar_rounded
                            : Icons.pause_rounded,
                        dense: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Placez votre visage dans le cadre',
              style: context.texts.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'L\'identification se declenche toute seule. Vous pouvez aussi '
              'appuyer sur le bouton pour lancer une reconnaissance immediate.',
              textAlign: TextAlign.center,
              style: context.texts.bodySmall?.copyWith(color: p.textMuted),
            ),
            if (controller.cameraDevices.length > 1) ...<Widget>[
              const SizedBox(height: 14),
              const CameraPicker(),
            ],
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                FilledButton.icon(
                  onPressed: controller.processing.value
                      ? null
                      : () => controller.captureAndIdentify(),
                  icon: const Icon(Icons.center_focus_strong_rounded, size: 18),
                  label: const Text('Identifier maintenant'),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: controller.toggleAutoScan,
                  icon: Icon(
                    controller.autoScan.value
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    size: 16,
                  ),
                  label: Text(
                    controller.autoScan.value ? 'Pause' : 'Reprendre',
                  ),
                ),
              ],
            ),
          ],
        );
      }),
    );
  }
}

/// Reticule pose sur l'apercu camera.
class _FaceFrame extends StatefulWidget {
  const _FaceFrame();

  @override
  State<_FaceFrame> createState() => _FaceFrameState();
}

class _FaceFrameState extends State<_FaceFrame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedBuilder(
        animation: _c,
        builder: (BuildContext context, Widget? child) {
          return Container(
            width: 260,
            height: 320,
            decoration: BoxDecoration(
              border: Border.all(
                color: AppColors.primary.withValues(alpha: .4 + _c.value * .5),
                width: 2.4,
              ),
              borderRadius: BorderRadius.circular(140),
            ),
          );
        },
      ),
    );
  }
}

// ── Carte QR ────────────────────────────────────────────────────────────

class _CardPanel extends StatefulWidget {
  const _CardPanel();

  @override
  State<_CardPanel> createState() => _CardPanelState();
}

class _CardPanelState extends State<_CardPanel> {
  final TextEditingController field = TextEditingController();
  final FocusNode focus = FocusNode();

  CheckInController get controller => Get.find<CheckInController>();

  @override
  void dispose() {
    field.dispose();
    focus.dispose();
    super.dispose();
  }

  /// Une douchette USB se comporte comme un clavier : le champ garde le focus
  /// et valide sur Entree, ce qui rend le scan totalement transparent.
  void _submit() {
    controller.submitCode(field.text);
    field.clear();
    focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return AppCard(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: const Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 46,
                  color: AppColors.info,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Scannez la carte adherent',
                style: context.texts.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Presentez le QR code de la carte devant la douchette, ou '
                'saisissez le code adherent (format IC-000123) puis validez.',
                textAlign: TextAlign.center,
                style: context.texts.bodySmall?.copyWith(color: p.textMuted),
              ),
              const SizedBox(height: 26),
              TextField(
                controller: field,
                focusNode: focus,
                autofocus: true,
                textAlign: TextAlign.center,
                style: context.texts.headlineSmall?.copyWith(
                  letterSpacing: 2,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
                decoration: const InputDecoration(
                  hintText: 'IC-000123',
                  prefixIcon: Icon(Icons.badge_rounded),
                ),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.login_rounded, size: 18),
                label: const Text('Valider l\'entree'),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.cardAlt,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: p.textMuted,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Aucune webcam necessaire : ce mode fonctionne avec une '
                        'douchette QR/code-barres USB, qui saisit le code a votre place.',
                        style: context.texts.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Recherche manuelle ──────────────────────────────────────────────────

class _ManualPanel extends GetView<CheckInController> {
  const _ManualPanel();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SearchField(
            hint: 'Nom, prenom, telephone ou code adherent...',
            autofocus: true,
            onChanged: controller.search,
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Obx(() {
              if (controller.query.value.trim().length < 2) {
                return const EmptyState(
                  icon: Icons.search_rounded,
                  title: 'Recherchez un adherent',
                  message:
                      'Tapez au moins deux lettres pour afficher les fiches correspondantes.',
                );
              }
              if (controller.searchResults.isEmpty) {
                return const EmptyState(
                  icon: Icons.person_search_rounded,
                  title: 'Aucun resultat',
                  message:
                      'Verifiez l\'orthographe ou creez une nouvelle fiche.',
                );
              }
              return ListView.separated(
                itemCount: controller.searchResults.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (BuildContext context, int i) {
                  final MemberView v = controller.searchResults[i];
                  return _SearchRow(view: v);
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _SearchRow extends GetView<CheckInController> {
  const _SearchRow({required this.view});

  final MemberView view;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.cardAlt.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: <Widget>[
          MemberAvatar(member: view.member, size: 42, showFaceBadge: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(view.member.fullName, style: context.texts.titleSmall),
                const SizedBox(height: 2),
                Text(
                  '${view.member.code} · ${view.subscription?.planName ?? 'sans abonnement'}',
                  style: context.texts.bodySmall,
                ),
              ],
            ),
          ),
          StatusPill.member(view.status, dense: true),
          const SizedBox(width: 12),
          Text(
            view.subscription?.remainingLabel ?? '—',
            style: context.texts.bodySmall,
          ),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: () => controller.checkInManually(view.member),
            child: const Text('Pointer'),
          ),
        ],
      ),
    );
  }
}

// ── Journal du jour ─────────────────────────────────────────────────────

class _TodayPanel extends GetView<CheckInController> {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Obx(
          () => Row(
            children: <Widget>[
              Expanded(
                child: _MiniStat(
                  label: 'Entrees du jour',
                  value: '${controller.todayList.length}',
                  icon: Icons.login_rounded,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MiniStat(
                  label: 'Derniere heure',
                  value: '${controller.lastHourCount}',
                  icon: Icons.access_time_rounded,
                  color: AppColors.info,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: SectionCard(
            title: 'Journal des entrees',
            subtitle: 'Aujourd\'hui, du plus recent au plus ancien',
            icon: Icons.history_rounded,
            height: double.infinity,
            actions: <Widget>[
              IconAction(
                icon: Icons.refresh_rounded,
                tooltip: 'Actualiser',
                onPressed: controller.loadToday,
              ),
            ],
            child: Obx(() {
              if (controller.todayList.isEmpty) {
                return const EmptyState(
                  icon: Icons.door_front_door_outlined,
                  title: 'Aucune entree',
                  message: 'Les pointages du jour s\'afficheront ici.',
                  compact: true,
                );
              }
              return ListView.separated(
                padding: EdgeInsets.zero,
                itemCount: controller.todayList.length,
                separatorBuilder: (_, __) => const SizedBox(height: 6),
                itemBuilder: (BuildContext context, int i) {
                  final Attendance a = controller.todayList[i];
                  final (IconData icon, Color color) = switch (a.method) {
                    CheckInMethod.face => (
                      Icons.face_rounded,
                      AppColors.violet,
                    ),
                    CheckInMethod.qr => (
                      Icons.qr_code_2_rounded,
                      AppColors.info,
                    ),
                    CheckInMethod.manual => (
                      Icons.keyboard_rounded,
                      AppColors.dTextMuted,
                    ),
                  };
                  return Row(
                    children: <Widget>[
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: .14),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(icon, size: 15, color: color),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              a.memberName ?? '—',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.texts.titleSmall,
                            ),
                            Text(
                              a.memberCode ?? '',
                              style: context.texts.bodySmall?.copyWith(
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        Fmt.time(a.checkInAt),
                        style: context.texts.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  );
                },
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(label, style: context.texts.labelSmall),
                const SizedBox(height: 1),
                Text(value, style: context.texts.titleLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Selecteur de webcam, visible quand le poste en compte plusieurs.
///
/// Les portables exposent souvent une camera infrarouge Windows Hello a cote
/// de la vraie webcam : ce menu permet de corriger le choix automatique.
class CameraPicker extends GetView<CheckInController> {
  const CameraPicker({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final List<CameraOption> devices = controller.cameraDevices;
      if (devices.length < 2) return const SizedBox.shrink();
      final String active = controller.activeCamera.value;

      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(
            Icons.videocam_rounded,
            size: 15,
            color: context.palette.textMuted,
          ),
          const SizedBox(width: 8),
          Text('Webcam :', style: context.texts.bodySmall),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: DropdownButtonFormField<String>(
              // La valeur vide correspond a « choix automatique » : elle doit
              // rester selectionnable pour revenir en arriere.
              initialValue: devices.any((CameraOption d) => d.id == active)
                  ? active
                  : '',
              isExpanded: true,
              isDense: true,
              items: <DropdownMenuItem<String>>[
                const DropdownMenuItem<String>(
                  value: '',
                  child: Text('Choix automatique'),
                ),
                ...devices.map(
                  (CameraOption d) => DropdownMenuItem<String>(
                    value: d.id,
                    child: Text(d.label, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: (String? id) {
                if (id != null) controller.selectCamera(id);
              },
            ),
          ),
        ],
      );
    });
  }
}

/// Apercu de la webcam, quelle que soit sa provenance.
///
/// Le greffon Flutter fournit un flux natif ; le service local, lui, envoie
/// des images JPEG que l'on affiche les unes apres les autres.
class _Preview extends GetView<CheckInController> {
  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.viaSidecar.value) {
        final Uint8List? bytes = controller.cameraFrame.value;
        if (bytes == null) {
          return const CircularProgressIndicator(strokeWidth: 2.4);
        }
        return Image.memory(
          bytes,
          // Sans cela, chaque nouvelle image ferait clignoter l'apercu.
          gaplessPlayback: true,
          fit: BoxFit.contain,
        );
      }
      final CameraController? cam = controller.camera;
      if (cam == null || !cam.value.isInitialized) {
        return const CircularProgressIndicator(strokeWidth: 2.4);
      }
      return AspectRatio(
        aspectRatio: cam.value.aspectRatio,
        child: CameraPreview(cam),
      );
    });
  }
}

/// Avertissement pose sur l'apercu quand la camera ne renvoie que du noir.
///
/// Sur un portable, c'est presque toujours l'obturateur physique ou la touche
/// « camera » qui est en cause : sans ce message, l'accueil croit a une panne
/// du logiciel.
class _BlackFrameNotice extends GetView<CheckInController> {
  const _BlackFrameNotice();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!controller.cameraBlack.value) return const SizedBox.shrink();
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: .78),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.warning.withValues(alpha: .5)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.no_photography_rounded,
                size: 30,
                color: AppColors.warning,
              ),
              const SizedBox(height: 12),
              Text(
                'La camera est allumee, mais l\'image est noire',
                style: context.texts.titleMedium?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Text(
                  'Ouvrez l\'obturateur situe au-dessus de l\'ecran, ou appuyez '
                  'sur la touche « camera » du clavier (souvent F8 a F10) pour '
                  'la reactiver.',
                  textAlign: TextAlign.center,
                  style: context.texts.bodySmall?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
