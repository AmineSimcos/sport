import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/services/auth_service.dart';
import '../../../data/services/settings_service.dart';
import '../../../routes/app_routes.dart';

/// Une entree de la barre laterale.
class NavItem {
  const NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.badge,
    this.managerOnly = false,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;

  /// Compteur reactif affiche a droite de l'entree (ex. abonnements expirants).
  final RxInt? badge;
  final bool managerOnly;
}

/// Coquille principale : navigation laterale et etat partage des onglets.
class HomeController extends GetxController {
  final RxInt index = 0.obs;
  final RxBool railExpanded = true.obs;

  /// Onglets deja ouverts : un onglet jamais consulte n'est pas construit,
  /// pour ne pas interroger la base pour rien au demarrage.
  final RxSet<int> visited = <int>{0}.obs;

  /// Compteurs affiches en pastille dans la navigation.
  final RxInt expiringBadge = 0.obs;
  final RxInt lowStockBadge = 0.obs;

  late final List<NavItem> items = <NavItem>[
    const NavItem(
      label: 'Tableau de bord',
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
    ),
    const NavItem(
      label: 'Pointage',
      icon: Icons.sensor_occupied_outlined,
      activeIcon: Icons.sensor_occupied_rounded,
    ),
    const NavItem(
      label: 'Adherents',
      icon: Icons.people_outline_rounded,
      activeIcon: Icons.people_rounded,
    ),
    NavItem(
      label: 'Abonnements',
      icon: Icons.card_membership_outlined,
      activeIcon: Icons.card_membership_rounded,
      badge: expiringBadge,
    ),
    const NavItem(
      label: 'Caisse',
      icon: Icons.point_of_sale_outlined,
      activeIcon: Icons.point_of_sale_rounded,
    ),
    NavItem(
      label: 'Boutique & stock',
      icon: Icons.inventory_2_outlined,
      activeIcon: Icons.inventory_2_rounded,
      badge: lowStockBadge,
    ),
    const NavItem(
      label: 'Finances',
      icon: Icons.account_balance_wallet_outlined,
      activeIcon: Icons.account_balance_wallet_rounded,
      managerOnly: true,
    ),
    const NavItem(
      label: 'Statistiques',
      icon: Icons.insights_outlined,
      activeIcon: Icons.insights_rounded,
      managerOnly: true,
    ),
    const NavItem(
      label: 'Reglages',
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings_rounded,
      managerOnly: true,
    ),
  ];

  /// Entrees reellement accessibles au compte connecte.
  List<int> get visibleIndexes {
    final bool canManage = AuthService.to.canManage;
    return <int>[
      for (int i = 0; i < items.length; i++)
        if (canManage || !items[i].managerOnly) i,
    ];
  }

  void go(int i) {
    visited.add(i);
    if (i == index.value) return;
    index.value = i;
  }

  void toggleRail() => railExpanded.toggle();

  Future<void> toggleTheme() => SettingsService.to.toggleTheme();

  void openKiosk() => Get.toNamed<void>(Routes.kiosk);

  void logout() {
    AuthService.to.logout();
    Get.offAllNamed<void>(Routes.login);
  }
}
