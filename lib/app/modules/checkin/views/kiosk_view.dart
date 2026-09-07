import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/services/settings_service.dart';
import '../../home/widgets/window_buttons.dart';
import '../controllers/checkin_controller.dart';
import 'checkin_view.dart';

/// Mode borne : l'ecran d'accueil en plein cadre, pense pour etre laisse
/// devant l'entree de la salle.
class KioskView extends GetView<CheckInController> {
  const KioskView({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Scaffold(
      backgroundColor: p.background,
      body: Column(
        children: <Widget>[
          WindowDragArea(
            child: Container(
              height: 76,
              padding: const EdgeInsets.symmetric(horizontal: 28),
              decoration: BoxDecoration(
                color: p.surface,
                border: Border(bottom: BorderSide(color: p.border)),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.fitness_center_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Text(
                          SettingsService.to.gymName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.titleLarge,
                        ),
                        Text(
                          'Presentez-vous devant la camera ou scannez votre carte',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  const _Clock(),
                  const SizedBox(width: 20),
                  OutlinedButton.icon(
                    onPressed: () => Get.back<void>(),
                    icon: const Icon(Icons.close_fullscreen_rounded, size: 16),
                    label: const Text('Quitter le mode borne'),
                  ),
                  const SizedBox(width: 14),
                  const WindowButtons(),
                ],
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: CheckInStation(compact: true),
                ),
              ),
            ),
          ),
          const _TodayStrip(),
        ],
      ),
    );
  }
}

class _Clock extends StatefulWidget {
  const _Clock();

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  late final Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => setState(() => _now = DateTime.now()),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Text(Fmt.time(_now), style: context.texts.headlineSmall),
        Text(
          Fmt.fullDate(_now).capitalized,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.texts.bodySmall,
        ),
      ],
    );
  }
}

/// Bandeau de bas d'ecran : dernieres entrees enregistrees.
class _TodayStrip extends GetView<CheckInController> {
  const _TodayStrip();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Container(
      height: 78,
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: Obx(() {
        if (controller.todayList.isEmpty) {
          return Center(
            child: Text(
              'Aucune entree enregistree aujourd\'hui.',
              style: context.texts.bodySmall,
            ),
          );
        }
        return Row(
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text('ENTREES DU JOUR', style: context.texts.labelSmall),
                Text(
                  '${controller.todayList.length}',
                  style: context.texts.headlineSmall?.copyWith(
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 24),
            Expanded(
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: controller.todayList.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (BuildContext context, int i) {
                  final dynamic a = controller.todayList[i];
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: p.cardAlt.withValues(alpha: .6),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          a.memberName as String? ?? '—',
                          style: context.texts.titleSmall,
                        ),
                        Text(
                          Fmt.time(a.checkInAt as DateTime),
                          style: context.texts.bodySmall?.copyWith(
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      }),
    );
  }
}
