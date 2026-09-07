import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../analytics/views/analytics_view.dart';
import '../../checkin/views/checkin_view.dart';
import '../../dashboard/views/dashboard_view.dart';
import '../../finance/views/finance_view.dart';
import '../../members/views/members_view.dart';
import '../../pos/views/pos_view.dart';
import '../../products/views/products_view.dart';
import '../../settings/views/settings_view.dart';
import '../../subscriptions/views/subscriptions_view.dart';
import '../controllers/home_controller.dart';
import '../widgets/side_nav.dart';
import '../widgets/window_buttons.dart';

/// Coquille de l'application : navigation laterale + contenu de l'onglet.
class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  static const List<Widget> _pages = <Widget>[
    DashboardView(),
    CheckInView(),
    MembersView(),
    SubscriptionsView(),
    PosView(),
    ProductsView(),
    FinanceView(),
    AnalyticsView(),
    SettingsView(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: <Widget>[
          const SideNav(),
          Expanded(
            child: Column(
              children: <Widget>[
                const _TopBar(),
                Expanded(
                  child: Obx(
                    () => IndexedStack(
                      index: controller.index.value,
                      children: <Widget>[
                        for (int i = 0; i < _pages.length; i++)
                          if (controller.visited.contains(i))
                            _pages[i]
                          else
                            const SizedBox.shrink(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bandeau superieur : titre de la section, horloge et acces borne.
class _TopBar extends StatefulWidget {
  const _TopBar();

  @override
  State<_TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<_TopBar> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(seconds: 20),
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
    final HomeController c = Get.find<HomeController>();
    final AppPalette p = context.palette;

    return WindowDragArea(
      child: Container(
        height: 62,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: p.surface,
          border: Border(bottom: BorderSide(color: p.border)),
        ),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints box) {
            // Sur une fenetre etroite, la date passe a la trappe avant le titre
            // et avant les actions.
            final bool showDate = box.maxWidth > 880;
            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(right: 116),
                  child: Row(
                    children: <Widget>[
                      Flexible(
                        child: Obx(
                          () => Text(
                            c.items[c.index.value].label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.texts.titleLarge,
                          ),
                        ),
                      ),
                      if (showDate) ...<Widget>[
                        const SizedBox(width: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: p.cardAlt,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: p.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.calendar_today_rounded,
                                size: 12,
                                color: p.textMuted,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                '${Fmt.fullDate(_now).capitalized} · ${Fmt.time(_now)}',
                                style: context.texts.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                      const Spacer(),
                      OutlinedButton.icon(
                        onPressed: c.openKiosk,
                        icon: const Icon(
                          Icons.desktop_windows_rounded,
                          size: 16,
                        ),
                        label: const Text('Mode borne'),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        onPressed: () => c.go(1),
                        icon: const Icon(
                          Icons.qr_code_scanner_rounded,
                          size: 16,
                        ),
                        label: const Text('Pointer une entree'),
                      ),
                    ],
                  ),
                ),
                const Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  child: Center(child: WindowButtons()),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
