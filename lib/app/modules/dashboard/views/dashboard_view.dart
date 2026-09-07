import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/charts.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../data/models/attendance.dart';
import '../../../data/models/member_view.dart';
import '../../../data/models/product.dart';
import '../../../data/models/stats.dart';
import '../../../data/services/auth_service.dart';
import '../../home/controllers/home_controller.dart';
import '../controllers/dashboard_controller.dart';

/// Vue d'ensemble de l'activite de la salle.
class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final DashboardStats s = controller.stats.value;
      final bool canSeeMoney = AuthService.to.canManage;

      return LoadingOverlay(
        loading: controller.loading.value,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: <Widget>[
            PageHeader(
              title: 'Bonjour ${AuthService.to.userName.split(' ').first} 👋',
              subtitle:
                  'Voici l\'activite de la salle au ${Fmt.date(DateTime.now())}',
              actions: <Widget>[
                OutlinedButton.icon(
                  onPressed: controller.refreshAll,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Actualiser'),
                ),
              ],
            ),
            const SizedBox(height: 22),
            _MetricsGrid(stats: s, canSeeMoney: canSeeMoney),
            const SizedBox(height: 16),
            _ChartsRow(stats: s, canSeeMoney: canSeeMoney),
            const SizedBox(height: 16),
            _ListsRow(canSeeMoney: canSeeMoney),
            const SizedBox(height: 16),
            _BottomRow(stats: s),
          ],
        ),
      );
    });
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({required this.stats, required this.canSeeMoney});

  final DashboardStats stats;
  final bool canSeeMoney;

  @override
  Widget build(BuildContext context) {
    final DashboardController c = Get.find<DashboardController>();
    final HomeController home = Get.find<HomeController>();

    final List<Widget> tiles = <Widget>[
      StatCard(
        label: 'Adherents actifs',
        value: Fmt.integer(stats.membersActive),
        icon: Icons.people_rounded,
        color: AppColors.info,
        footnote:
            '${Fmt.integer(stats.membersTotal)} au total · ${stats.retentionRate.toStringAsFixed(0)} % actifs',
        onTap: () => home.go(2),
      ),
      StatCard(
        label: 'Entrees aujourd\'hui',
        value: Fmt.integer(stats.checkInsToday),
        icon: Icons.login_rounded,
        color: AppColors.success,
        trend: stats.checkInTrend,
        spark: c.attendanceSpark,
        footnote: '${stats.presentNow} presents sur les 3 dernieres heures',
        onTap: () => home.go(1),
      ),
      if (canSeeMoney)
        StatCard(
          label: 'Recettes du mois',
          value: Fmt.money(stats.revenueMonth),
          icon: Icons.trending_up_rounded,
          color: AppColors.primary,
          trend: stats.revenueTrend,
          spark: c.revenueSpark,
          footnote: 'Aujourd\'hui : ${Fmt.money(stats.revenueToday)}',
          onTap: () => home.go(6),
        ),
      if (canSeeMoney)
        StatCard(
          label: 'Resultat net du mois',
          value: Fmt.money(stats.netMonth),
          icon: Icons.account_balance_rounded,
          color: stats.netMonth >= 0 ? AppColors.success : AppColors.danger,
          footnote: 'Depenses : ${Fmt.money(stats.expensesMonth)}',
          onTap: () => home.go(6),
        ),
      StatCard(
        label: 'Abonnements a renouveler',
        value: Fmt.integer(stats.expiringSoon),
        icon: Icons.schedule_rounded,
        color: AppColors.warning,
        footnote: '${stats.expired} deja expires',
        onTap: () => home.go(3),
      ),
      StatCard(
        label: 'Nouveaux ce mois-ci',
        value: Fmt.integer(stats.membersNewThisMonth),
        icon: Icons.person_add_rounded,
        color: AppColors.violet,
        footnote: 'Inscriptions depuis le 1er',
        onTap: () => home.go(2),
      ),
    ];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final int columns = c.maxWidth > 1420
            ? 6
            : c.maxWidth > 1080
                ? 3
                : 2;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: columns >= 6 ? 1.02 : 1.55,
          children: tiles,
        );
      },
    );
  }
}

class _ChartsRow extends StatelessWidget {
  const _ChartsRow({required this.stats, required this.canSeeMoney});

  final DashboardStats stats;
  final bool canSeeMoney;

  @override
  Widget build(BuildContext context) {
    final Widget attendance = SectionCard(
      title: 'Frequentation des 7 derniers jours',
      subtitle: 'Nombre d\'entrees enregistrees par jour',
      icon: Icons.stacked_line_chart_rounded,
      height: 300,
      child: TimeSeriesChart(
        points: stats.attendanceWeek,
        label: 'Entrees',
        format: ValueFormat.integer,
        colorIndex: 2,
        showDots: true,
      ),
    );

    final Widget revenue = SectionCard(
      title: 'Recettes et depenses (30 jours)',
      subtitle: 'Toutes sources confondues',
      icon: Icons.show_chart_rounded,
      height: 300,
      child: TimeSeriesChart(
        points: stats.revenue30d,
        label: 'Recettes',
        secondaryLabel: 'Depenses',
        showSecondary: true,
        format: ValueFormat.money,
        colorIndex: 0,
        secondaryColorIndex: 7,
      ),
    );

    if (!canSeeMoney) return attendance;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        if (c.maxWidth < 1080) {
          return Column(
            children: <Widget>[
              attendance,
              const SizedBox(height: 16),
              revenue,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(flex: 5, child: attendance),
            const SizedBox(width: 16),
            Expanded(flex: 6, child: revenue),
          ],
        );
      },
    );
  }
}

class _ListsRow extends StatelessWidget {
  const _ListsRow({required this.canSeeMoney});

  final bool canSeeMoney;

  @override
  Widget build(BuildContext context) {
    final DashboardController c = Get.find<DashboardController>();
    final HomeController home = Get.find<HomeController>();

    final Widget recent = SectionCard(
      title: 'Dernieres entrees',
      subtitle: 'Pointages les plus recents',
      icon: Icons.sensor_occupied_rounded,
      height: 340,
      actions: <Widget>[
        TextButton(onPressed: () => home.go(1), child: const Text('Tout voir')),
      ],
      child: Obx(() {
        if (c.recentCheckIns.isEmpty) {
          return const EmptyState(
            icon: Icons.door_front_door_outlined,
            title: 'Aucune entree aujourd\'hui',
            compact: true,
          );
        }
        return ListView.separated(
          padding: EdgeInsets.zero,
          itemCount: c.recentCheckIns.length,
          separatorBuilder: (_, __) => const SizedBox(height: 4),
          itemBuilder: (BuildContext context, int i) {
            final Attendance a = c.recentCheckIns[i];
            return _MiniRow(
              leading: Icon(
                switch (a.method) {
                  CheckInMethod.face => Icons.face_rounded,
                  CheckInMethod.qr => Icons.qr_code_2_rounded,
                  CheckInMethod.manual => Icons.keyboard_rounded,
                },
                size: 16,
                color: AppColors.success,
              ),
              title: a.memberName ?? '—',
              subtitle: '${a.memberCode ?? ''} · ${a.method.label}',
              trailing: Fmt.time(a.checkInAt),
            );
          },
        );
      }),
    );

    final Widget expiring = SectionCard(
      title: 'A relancer',
      subtitle: 'Abonnements qui arrivent a echeance',
      icon: Icons.notifications_active_rounded,
      height: 340,
      actions: <Widget>[
        TextButton(onPressed: () => home.go(3), child: const Text('Gerer')),
      ],
      child: Obx(() {
        if (c.expiring.isEmpty) {
          return const EmptyState(
            icon: Icons.verified_rounded,
            title: 'Rien a relancer',
            message: 'Aucun abonnement n\'expire dans les prochains jours.',
            compact: true,
          );
        }
        return ListView.separated(
          padding: EdgeInsets.zero,
          itemCount: c.expiring.length,
          separatorBuilder: (_, __) => const SizedBox(height: 4),
          itemBuilder: (BuildContext context, int i) {
            final Map<String, Object?> r = c.expiring[i];
            final DateTime? end =
                DateTime.tryParse(r['end_date'] as String? ?? '');
            final int days = end?.daysFromToday ?? 0;
            return _MiniRow(
              leading: Icon(
                Icons.schedule_rounded,
                size: 16,
                color: days <= 2 ? AppColors.danger : AppColors.warning,
              ),
              title: '${r['first_name']} ${r['last_name']}',
              subtitle: '${r['plan_name']} · ${r['phone'] ?? 'sans telephone'}',
              trailing: Fmt.daysLeft(days),
              trailingColor:
                  days <= 2 ? AppColors.danger : AppColors.warning,
            );
          },
        );
      }),
    );

    final Widget newcomers = SectionCard(
      title: 'Derniers inscrits',
      subtitle: 'Nouvelles fiches adherents',
      icon: Icons.person_add_alt_rounded,
      height: 340,
      child: Obx(() {
        if (c.newMembers.isEmpty) {
          return const EmptyState(
            icon: Icons.person_outline_rounded,
            title: 'Aucun adherent',
            compact: true,
          );
        }
        return ListView.separated(
          padding: EdgeInsets.zero,
          itemCount: c.newMembers.length,
          separatorBuilder: (_, __) => const SizedBox(height: 4),
          itemBuilder: (BuildContext context, int i) {
            final MemberView v = c.newMembers[i];
            return _MiniRow(
              leading: const Icon(
                Icons.person_rounded,
                size: 16,
                color: AppColors.violet,
              ),
              title: v.member.fullName,
              subtitle:
                  '${v.member.code} · ${v.member.discipline ?? 'discipline non precisee'}',
              trailing: Fmt.relative(v.member.createdAt),
            );
          },
        );
      }),
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        if (box.maxWidth < 1080) {
          return Column(
            children: <Widget>[
              recent,
              const SizedBox(height: 16),
              expiring,
              const SizedBox(height: 16),
              newcomers,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(child: recent),
            const SizedBox(width: 16),
            Expanded(child: expiring),
            const SizedBox(width: 16),
            Expanded(child: newcomers),
          ],
        );
      },
    );
  }
}

class _BottomRow extends StatelessWidget {
  const _BottomRow({required this.stats});

  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final DashboardController c = Get.find<DashboardController>();
    final HomeController home = Get.find<HomeController>();

    final Widget hourly = SectionCard(
      title: 'Affluence par heure (aujourd\'hui)',
      subtitle: 'Reperer les creneaux de pointe',
      icon: Icons.access_time_rounded,
      height: 280,
      child: BarsChart(
        values: <NamedValue>[
          for (final TimePoint t in stats.hourlyToday)
            if (t.date.hour >= 6)
              NamedValue('${t.date.hour.toString().padLeft(2, '0')}h', t.value),
        ],
        format: ValueFormat.integer,
        colorIndex: 1,
        labelEvery: 3,
      ),
    );

    final Widget stock = SectionCard(
      title: 'Stock a reapprovisionner',
      subtitle: 'Articles sous le seuil d\'alerte',
      icon: Icons.inventory_2_rounded,
      height: 280,
      actions: <Widget>[
        TextButton(onPressed: () => home.go(5), child: const Text('Boutique')),
      ],
      child: Obx(() {
        if (c.lowStock.isEmpty) {
          return const EmptyState(
            icon: Icons.check_circle_outline_rounded,
            title: 'Stock au vert',
            message: 'Aucun article sous son seuil d\'alerte.',
            compact: true,
          );
        }
        return ListView.separated(
          padding: EdgeInsets.zero,
          itemCount: c.lowStock.length,
          separatorBuilder: (_, __) => const SizedBox(height: 4),
          itemBuilder: (BuildContext context, int i) {
            final Product prod = c.lowStock[i];
            return _MiniRow(
              leading: Icon(
                prod.isOutOfStock
                    ? Icons.remove_shopping_cart_rounded
                    : Icons.warning_amber_rounded,
                size: 16,
                color: prod.isOutOfStock ? AppColors.danger : AppColors.warning,
              ),
              title: prod.name,
              subtitle: '${prod.category} · seuil ${Fmt.number(prod.minStock)}',
              trailing: '${Fmt.number(prod.stock)} ${prod.unit}',
              trailingColor:
                  prod.isOutOfStock ? AppColors.danger : AppColors.warning,
            );
          },
        );
      }),
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        if (box.maxWidth < 1080) {
          return Column(
            children: <Widget>[hourly, const SizedBox(height: 16), stock],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(flex: 6, child: hourly),
            const SizedBox(width: 16),
            Expanded(flex: 5, child: stock),
          ],
        );
      },
    );
  }
}

/// Ligne compacte reutilisee par les listes du tableau de bord.
class _MiniRow extends StatelessWidget {
  const _MiniRow({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.trailingColor,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final String trailing;
  final Color? trailingColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: context.palette.cardAlt.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: <Widget>[
          leading,
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.titleSmall,
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.bodySmall?.copyWith(fontSize: 11.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            trailing,
            style: context.texts.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: trailingColor,
            ),
          ),
        ],
      ),
    );
  }
}
