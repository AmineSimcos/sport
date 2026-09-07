import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/common.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/settings_service.dart';
import '../controllers/home_controller.dart';

/// Barre de navigation laterale, repliable en mode icones.
class SideNav extends GetView<HomeController> {
  const SideNav({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Obx(() {
      final bool expanded = controller.railExpanded.value;
      return AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: expanded ? 244 : 76,
        decoration: BoxDecoration(
          color: p.surface,
          border: Border(right: BorderSide(color: p.border)),
        ),
        child: Column(
          children: <Widget>[
            _Brand(expanded: expanded),
            const SizedBox(height: 6),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: <Widget>[
                  for (final int i in controller.visibleIndexes)
                    _NavTile(index: i, expanded: expanded),
                ],
              ),
            ),
            Divider(color: p.border, height: 1),
            _Footer(expanded: expanded),
          ],
        ),
      );
    });
  }
}

class _Brand extends StatelessWidget {
  const _Brand({required this.expanded});
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final HomeController c = Get.find<HomeController>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 12, 16),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(12),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: .35),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.fitness_center_rounded,
              color: Colors.white,
              size: 21,
            ),
          ),
          if (expanded) ...<Widget>[
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    SettingsService.to.gymName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.titleMedium?.copyWith(
                      letterSpacing: -.2,
                    ),
                  ),
                  Text(AppConstants.appName, style: context.texts.labelSmall),
                ],
              ),
            ),
          ],
          IconAction(
            icon: expanded
                ? Icons.keyboard_double_arrow_left_rounded
                : Icons.keyboard_double_arrow_right_rounded,
            tooltip: expanded ? 'Replier le menu' : 'Deplier le menu',
            onPressed: c.toggleRail,
            size: 16,
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({required this.index, required this.expanded});

  final int index;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final HomeController c = Get.find<HomeController>();
    final NavItem item = c.items[index];
    final AppPalette p = context.palette;

    return Obx(() {
      final bool active = c.index.value == index;
      final Widget tile = Container(
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          color: active ? AppColors.primarySoft : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: active
                ? AppColors.primary.withValues(alpha: .35)
                : Colors.transparent,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            hoverColor: p.cardAlt,
            onTap: () => c.go(index),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: expanded ? 12 : 0,
                vertical: 11,
              ),
              child: Row(
                mainAxisAlignment: expanded
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    active ? item.activeIcon : item.icon,
                    size: 19,
                    color: active ? AppColors.primary : p.textMuted,
                  ),
                  if (expanded) ...<Widget>[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: active
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: active ? p.text : p.textMuted,
                        ),
                      ),
                    ),
                    if (item.badge != null)
                      Obx(() {
                        final int n = item.badge!.value;
                        if (n <= 0) return const SizedBox.shrink();
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: .18),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$n',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.warning,
                            ),
                          ),
                        );
                      }),
                  ],
                ],
              ),
            ),
          ),
        ),
      );

      return expanded
          ? tile
          : Tooltip(message: item.label, preferBelow: false, child: tile);
    });
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.expanded});
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final HomeController c = Get.find<HomeController>();
    final AppPalette p = context.palette;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        expanded ? 14 : 8,
        12,
        expanded ? 12 : 8,
        14,
      ),
      child: Column(
        children: <Widget>[
          Row(
            mainAxisAlignment: expanded
                ? MainAxisAlignment.spaceBetween
                : MainAxisAlignment.center,
            children: <Widget>[
              if (expanded)
                Expanded(
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.info.withValues(alpha: .16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.person_rounded,
                          size: 16,
                          color: AppColors.info,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              AuthService.to.userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.texts.titleSmall,
                            ),
                            Text(
                              AuthService.to.role.label,
                              style: context.texts.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              IconAction(
                icon: p.isDark
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
                tooltip: 'Changer de theme',
                onPressed: c.toggleTheme,
                size: 16,
              ),
              IconAction(
                icon: Icons.logout_rounded,
                tooltip: 'Se deconnecter',
                onPressed: () async {
                  final bool ok = await Ui.confirm(
                    title: 'Se deconnecter',
                    message: 'Fermer la session en cours ?',
                    confirmLabel: 'Deconnexion',
                    icon: Icons.logout_rounded,
                  );
                  if (ok) c.logout();
                },
                size: 16,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
