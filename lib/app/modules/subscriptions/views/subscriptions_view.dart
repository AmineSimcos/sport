import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../data/models/member.dart';
import '../../../data/models/plan.dart';
import '../../../data/models/subscription.dart';
import '../controllers/subscriptions_controller.dart';
import '../widgets/plan_form.dart';
import '../widgets/subscription_form.dart';

/// Suivi des abonnements et catalogue des formules.
class SubscriptionsView extends GetView<SubscriptionsController> {
  const SubscriptionsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          PageHeader(
            title: 'Abonnements',
            subtitle: 'Relances, soldes impayes et catalogue des formules',
            actions: <Widget>[
              OutlinedButton.icon(
                onPressed: () => PlanForm.open(controller),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Nouvelle formule'),
              ),
              FilledButton.icon(
                onPressed: () => SubscriptionForm.open(controller),
                icon: const Icon(Icons.card_membership_rounded, size: 16),
                label: const Text('Vendre une formule'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Obx(
            () => Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                SegmentedFilter<SubsTab>(
                  value: controller.tab.value,
                  onChanged: controller.setTab,
                  items: <SubsTab, String>{
                    SubsTab.expiring:
                        'A relancer (${controller.expiring.length + controller.expired.length})',
                    SubsTab.unpaid: 'Impayes (${controller.unpaid.length})',
                    SubsTab.all: 'Historique',
                    SubsTab.plans: 'Formules (${controller.plans.length})',
                  },
                ),
                if (controller.tab.value == SubsTab.all)
                  SearchField(
                    width: 300,
                    hint: 'Rechercher une formule vendue...',
                    onChanged: controller.setQuery,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Obx(
              () => LoadingOverlay(
                loading: controller.loading.value,
                child: switch (controller.tab.value as SubsTab) {
                  SubsTab.expiring => const _ExpiringTab(),
                  SubsTab.unpaid => const _UnpaidTab(),
                  SubsTab.all => const _HistoryTab(),
                  SubsTab.plans => const _PlansTab(),
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── A relancer ──────────────────────────────────────────────────────────

class _ExpiringTab extends GetView<SubscriptionsController> {
  const _ExpiringTab();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final List<Map<String, Object?>> soon = controller.expiring;
      final List<Map<String, Object?>> gone = controller.expired;

      if (soon.isEmpty && gone.isEmpty) {
        return const EmptyState(
          icon: Icons.verified_rounded,
          title: 'Aucune relance en attente',
          message:
              'Tous les abonnements a duree sont valides au-dela du delai d\'alerte.',
        );
      }

      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: SectionCard(
              title: 'Expirent bientot',
              subtitle: '${soon.length} abonnement(s) dans le delai d\'alerte',
              icon: Icons.schedule_rounded,
              height: double.infinity,
              child: soon.isEmpty
                  ? const EmptyState(
                      icon: Icons.check_circle_outline_rounded,
                      title: 'Rien a signaler',
                      compact: true,
                    )
                  : _RenewalList(rows: soon),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: SectionCard(
              title: 'Deja expires',
              subtitle: '${gone.length} abonnement(s) a renouveler',
              icon: Icons.event_busy_rounded,
              height: double.infinity,
              child: gone.isEmpty
                  ? const EmptyState(
                      icon: Icons.check_circle_outline_rounded,
                      title: 'Aucun expire',
                      compact: true,
                    )
                  : _RenewalList(rows: gone, expired: true),
            ),
          ),
        ],
      );
    });
  }
}

class _RenewalList extends GetView<SubscriptionsController> {
  const _RenewalList({required this.rows, this.expired = false});

  final List<Map<String, Object?>> rows;
  final bool expired;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: EdgeInsets.zero,
      itemCount: rows.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (BuildContext context, int i) {
        final Map<String, Object?> r = rows[i];
        final DateTime? end = DateTime.tryParse(r['end_date'] as String? ?? '');
        final int days = end?.daysFromToday ?? 0;
        final Color color = expired
            ? AppColors.danger
            : days <= 2
                ? AppColors.danger
                : AppColors.warning;

        return Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: context.palette.cardAlt.withValues(alpha: .5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.palette.border),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  expired ? Icons.event_busy_rounded : Icons.schedule_rounded,
                  size: 17,
                  color: color,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      '${r['first_name']} ${r['last_name']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${r['plan_name']} · fin le ${Fmt.date(end)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.bodySmall,
                    ),
                  ],
                ),
              ),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    StatusPill(
                      label: Fmt.daysLeft(days),
                      color: color,
                      dense: true,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      (r['phone'] as String?) ?? 'sans telephone',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.bodySmall?.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: () {
                  final int id = r['member_id'] as int;
                  final Member? member = controller.memberOf(id);
                  if (member == null) return;
                  SubscriptionForm.open(controller, member: member);
                },
                child: const Text('Renouveler'),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Impayes ─────────────────────────────────────────────────────────────

class _UnpaidTab extends GetView<SubscriptionsController> {
  const _UnpaidTab();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final List<Map<String, Object?>> rows = controller.unpaid;
      if (rows.isEmpty) {
        return const EmptyState(
          icon: Icons.price_check_rounded,
          title: 'Aucun impaye',
          message: 'Tous les abonnements vendus sont integralement regles.',
        );
      }

      final double total = rows.fold<double>(
        0,
        (double a, Map<String, Object?> r) =>
            a +
            ((r['price'] as num? ?? 0).toDouble() -
                (r['amount_paid'] as num? ?? 0).toDouble()),
      );

      return SectionCard(
        title: 'Soldes a encaisser',
        subtitle: '${rows.length} abonnement(s) · ${Fmt.money(total)} au total',
        icon: Icons.request_quote_rounded,
        height: double.infinity,
        child: ListView.separated(
          padding: EdgeInsets.zero,
          itemCount: rows.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (BuildContext context, int i) {
            final Subscription s = Subscription.fromMap(rows[i]);
            return Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: context.palette.cardAlt.withValues(alpha: .5),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.palette.border),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          '${rows[i]['first_name']} ${rows[i]['last_name']}',
                          style: context.texts.titleSmall,
                        ),
                        Text(
                          '${s.planName} · vendu le ${Fmt.date(s.createdAt)}',
                          style: context.texts.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Prix ${Fmt.money(s.price)}',
                      style: context.texts.bodySmall,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Regle ${Fmt.money(s.amountPaid)}',
                      style: context.texts.bodySmall,
                    ),
                  ),
                  StatusPill(
                    label: 'Reste ${Fmt.money(s.balance)}',
                    color: AppColors.warning,
                    icon: Icons.payments_rounded,
                    dense: true,
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: () =>
                        SubscriptionPaymentDialog.open(controller, s),
                    child: const Text('Encaisser'),
                  ),
                ],
              ),
            );
          },
        ),
      );
    });
  }
}

// ── Historique ──────────────────────────────────────────────────────────

class _HistoryTab extends GetView<SubscriptionsController> {
  const _HistoryTab();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final String q = controller.query.value.trim().searchable;
      final List<Subscription> rows = controller.allSubs
          .where((Subscription s) =>
              q.isEmpty || s.planName.searchable.contains(q))
          .toList();

      if (rows.isEmpty) {
        return const EmptyState(
          icon: Icons.receipt_long_rounded,
          title: 'Aucun abonnement',
          message: 'Les formules vendues apparaitront dans cet historique.',
        );
      }

      return AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: context.palette.border),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(flex: 3, child: Text('Formule', style: context.texts.labelSmall)),
                  Expanded(flex: 2, child: Text('Debut', style: context.texts.labelSmall)),
                  Expanded(flex: 2, child: Text('Fin', style: context.texts.labelSmall)),
                  Expanded(flex: 2, child: Text('Prix', style: context.texts.labelSmall)),
                  Expanded(flex: 2, child: Text('Regle', style: context.texts.labelSmall)),
                  Expanded(flex: 2, child: Text('Statut', style: context.texts.labelSmall)),
                  const SizedBox(width: 84),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                itemCount: rows.length,
                separatorBuilder: (_, __) => Divider(
                  height: 1,
                  color: context.palette.border.withValues(alpha: .5),
                ),
                itemBuilder: (BuildContext context, int i) {
                  final Subscription s = rows[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          flex: 3,
                          child: Text(s.planName, style: context.texts.bodyMedium),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(Fmt.date(s.startDate),
                              style: context.texts.bodySmall),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            s.planType == PlanType.sessions
                                ? '${s.sessionsUsed}/${s.sessionsTotal}'
                                : Fmt.date(s.endDate),
                            style: context.texts.bodySmall,
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(Fmt.money(s.price),
                              style: context.texts.bodyMedium),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            Fmt.money(s.amountPaid),
                            style: context.texts.bodyMedium?.copyWith(
                              color: s.isFullyPaid ? null : AppColors.warning,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: StatusPill(
                              label: s.isUsable ? 'En cours' : s.status.label,
                              color: s.isUsable
                                  ? AppColors.success
                                  : AppColors.dTextMuted,
                              dense: true,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 84,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: <Widget>[
                              if (s.status == SubscriptionStatus.frozen)
                                IconAction(
                                  icon: Icons.play_arrow_rounded,
                                  tooltip: 'Reactiver',
                                  onPressed: () => controller.unfreeze(s, 0),
                                  size: 16,
                                )
                              else if (s.isUsable)
                                IconAction(
                                  icon: Icons.ac_unit_rounded,
                                  tooltip: 'Geler',
                                  onPressed: () => controller.freeze(s),
                                  size: 16,
                                ),
                              IconAction(
                                icon: Icons.cancel_outlined,
                                tooltip: 'Annuler',
                                color: AppColors.danger,
                                onPressed: () => controller.cancel(s),
                                size: 16,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    });
  }
}

// ── Formules ────────────────────────────────────────────────────────────

class _PlansTab extends GetView<SubscriptionsController> {
  const _PlansTab();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final List<Plan> plans = controller.plans;
      if (plans.isEmpty) {
        return EmptyState(
          icon: Icons.sell_outlined,
          title: 'Aucune formule',
          message: 'Definissez vos tarifs pour pouvoir vendre des abonnements.',
          action: FilledButton.icon(
            onPressed: () => PlanForm.open(controller),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Creer une formule'),
          ),
        );
      }

      return LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) {
          final int columns = c.maxWidth > 1500
              ? 4
              : c.maxWidth > 1100
                  ? 3
                  : 2;
          return GridView.builder(
            padding: EdgeInsets.zero,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              mainAxisExtent: 210,
            ),
            itemCount: plans.length,
            itemBuilder: (BuildContext context, int i) {
              final Plan p = plans[i];
              return PlanCard(
                plan: p,
                sales: controller.planSales[p.id] ?? 0,
                onEdit: () => PlanForm.open(controller, existing: p),
                onToggle: () => controller.togglePlan(p),
                onDelete: () => controller.deletePlan(p),
              );
            },
          );
        },
      );
    });
  }
}
