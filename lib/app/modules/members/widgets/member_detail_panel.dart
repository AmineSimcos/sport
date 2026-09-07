import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/member_avatar.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../data/models/attendance.dart';
import '../../../data/models/member_view.dart';
import '../../../data/models/subscription.dart';
import '../../subscriptions/controllers/subscriptions_controller.dart';
import '../../subscriptions/widgets/subscription_form.dart';
import '../controllers/members_controller.dart';
import 'face_enroll_dialog.dart';
import 'member_form.dart';

/// Panneau lateral affichant la fiche complete d'un adherent.
class MemberDetailPanel extends GetView<MembersController> {
  const MemberDetailPanel({super.key, required this.view});

  final MemberView view;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: DefaultTabController(
        length: 4,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _Header(view: view),
            TabBar(
              labelStyle: context.texts.titleSmall,
              unselectedLabelStyle: context.texts.bodySmall,
              labelColor: AppColors.primary,
              unselectedLabelColor: context.palette.textMuted,
              indicatorColor: AppColors.primary,
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: context.palette.border,
              tabs: const <Widget>[
                Tab(text: 'Fiche'),
                Tab(text: 'Formules'),
                Tab(text: 'Visites'),
                Tab(text: 'Carte'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: <Widget>[
                  _InfoTab(view: view),
                  _SubscriptionsTab(view: view),
                  _VisitsTab(view: view),
                  _CardTab(view: view),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends GetView<MembersController> {
  const _Header({required this.view});
  final MemberView view;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 12, 14),
      child: Column(
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              MemberAvatar(member: view.member, size: 58, showFaceBadge: true),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      view.member.fullName,
                      style: context.texts.titleLarge,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${view.member.code}'
                      '${view.member.age == null ? '' : ' · ${view.member.age} ans'}',
                      style: context.texts.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    StatusPill.member(view.status),
                  ],
                ),
              ),
              IconAction(
                icon: Icons.close_rounded,
                tooltip: 'Fermer la fiche',
                onPressed: controller.closeDetail,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _sell(context),
                  icon: const Icon(Icons.card_membership_rounded, size: 16),
                  label: const Text('Vendre une formule'),
                ),
              ),
              const SizedBox(width: 8),
              IconAction(
                icon: Icons.edit_outlined,
                tooltip: 'Modifier la fiche',
                onPressed: () =>
                    MemberForm.open(controller, existing: view.member),
              ),
              IconAction(
                icon: view.member.isActive
                    ? Icons.block_rounded
                    : Icons.check_circle_outline_rounded,
                tooltip: view.member.isActive ? 'Desactiver' : 'Reactiver',
                onPressed: () => controller.toggleActive(view),
              ),
              IconAction(
                icon: Icons.delete_outline_rounded,
                tooltip: 'Supprimer',
                color: AppColors.danger,
                onPressed: () => controller.delete(view),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Get.find resout la dependance declaree en lazyPut dans HomeBinding,
  /// meme si l'onglet Abonnements n'a jamais ete ouvert.
  Future<void> _sell(BuildContext context) async {
    await SubscriptionForm.open(
      Get.find<SubscriptionsController>(),
      member: view.member,
    );
    await controller.load();
  }
}

class _InfoTab extends GetView<MembersController> {
  const _InfoTab({required this.view});
  final MemberView view;

  @override
  Widget build(BuildContext context) {
    final Subscription? sub = view.subscription;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        if (sub != null) ...<Widget>[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.palette.cardAlt,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.palette.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(sub.planName, style: context.texts.titleSmall),
                    ),
                    StatusPill(
                      label: sub.status.label,
                      color: sub.isUsable ? AppColors.success : AppColors.danger,
                      dense: true,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ThinProgress(
                  value: 1 - sub.progress,
                  color: sub.isUsable ? AppColors.success : AppColors.danger,
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(sub.remainingLabel, style: context.texts.bodySmall),
                    Text(
                      sub.planType == PlanType.duration
                          ? 'Fin : ${Fmt.date(sub.endDate)}'
                          : '${sub.sessionsUsed}/${sub.sessionsTotal} utilisees',
                      style: context.texts.bodySmall,
                    ),
                  ],
                ),
                if (!sub.isFullyPaid) ...<Widget>[
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      const Icon(Icons.payments_rounded,
                          size: 15, color: AppColors.warning),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Solde a regler : ${Fmt.money(sub.balance)}',
                          style: context.texts.bodySmall
                              ?.copyWith(color: AppColors.warning),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _collect(sub),
                        child: const Text('Encaisser'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
        ],
        InfoRow(
          label: 'Telephone',
          value: view.member.phone ?? '—',
          icon: Icons.phone_rounded,
        ),
        InfoRow(
          label: 'Email',
          value: view.member.email?.isNotEmpty == true ? view.member.email! : '—',
          icon: Icons.mail_outline_rounded,
        ),
        InfoRow(
          label: 'Discipline',
          value: view.member.discipline ?? '—',
          icon: Icons.sports_martial_arts_rounded,
        ),
        InfoRow(
          label: 'Date de naissance',
          value: Fmt.date(view.member.birthDate),
          icon: Icons.cake_outlined,
        ),
        InfoRow(
          label: 'Adresse',
          value: view.member.address?.isNotEmpty == true
              ? view.member.address!
              : '—',
          icon: Icons.place_outlined,
        ),
        InfoRow(
          label: 'Contact d\'urgence',
          value: view.member.emergencyContact?.isNotEmpty == true
              ? view.member.emergencyContact!
              : '—',
          icon: Icons.emergency_outlined,
        ),
        InfoRow(
          label: 'Inscrit le',
          value: Fmt.date(view.member.createdAt),
          icon: Icons.event_available_outlined,
        ),
        const SizedBox(height: 12),
        Divider(color: context.palette.border),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: BigMetric(
                label: 'VISITES',
                value: '${view.totalCheckIns}',
                icon: Icons.login_rounded,
                color: AppColors.info,
              ),
            ),
            Expanded(
              child: BigMetric(
                label: 'TOTAL DEPENSE',
                value: Fmt.money(view.totalSpent),
                icon: Icons.payments_outlined,
                color: AppColors.success,
              ),
            ),
            Expanded(
              child: BigMetric(
                label: 'DERNIERE VENUE',
                value: view.lastCheckIn == null
                    ? '—'
                    : Fmt.dateShort(view.lastCheckIn),
                icon: Icons.schedule_rounded,
                color: AppColors.violet,
              ),
            ),
          ],
        ),
        if (view.member.notes?.isNotEmpty == true) ...<Widget>[
          const SizedBox(height: 20),
          Text('NOTES', style: context.texts.labelSmall),
          const SizedBox(height: 6),
          Text(view.member.notes!, style: context.texts.bodyMedium),
        ],
      ],
    );
  }

  Future<void> _collect(Subscription sub) async {
    await SubscriptionPaymentDialog.open(
      Get.find<SubscriptionsController>(),
      sub,
    );
    await Get.find<MembersController>().load();
  }
}

class _SubscriptionsTab extends GetView<MembersController> {
  const _SubscriptionsTab({required this.view});
  final MemberView view;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final List<Subscription> subs = controller.selectedSubs;
      if (subs.isEmpty) {
        return const EmptyState(
          icon: Icons.card_membership_outlined,
          title: 'Aucune formule',
          message: 'Vendez une formule pour activer l\'acces a la salle.',
          compact: true,
        );
      }
      return ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: subs.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (BuildContext context, int i) {
          final Subscription s = subs[i];
          final bool current = s.isUsable;
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.palette.cardAlt.withValues(alpha: .55),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: current
                    ? AppColors.success.withValues(alpha: .4)
                    : context.palette.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(s.planName, style: context.texts.titleSmall),
                    ),
                    StatusPill(
                      label: current ? 'En cours' : s.status.label,
                      color: current ? AppColors.success : AppColors.dTextMuted,
                      dense: true,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  s.planType == PlanType.duration
                      ? 'Du ${Fmt.date(s.startDate)} au ${Fmt.date(s.endDate)}'
                      : '${s.sessionsUsed} / ${s.sessionsTotal} seances · depuis le ${Fmt.date(s.startDate)}',
                  style: context.texts.bodySmall,
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Text(
                      Fmt.money(s.price),
                      style: context.texts.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 10),
                    if (!s.isFullyPaid)
                      StatusPill(
                        label: 'Reste ${Fmt.money(s.balance)}',
                        color: AppColors.warning,
                        dense: true,
                      ),
                    const Spacer(),
                    Text(s.remainingLabel, style: context.texts.bodySmall),
                  ],
                ),
              ],
            ),
          );
        },
      );
    });
  }
}

class _VisitsTab extends GetView<MembersController> {
  const _VisitsTab({required this.view});
  final MemberView view;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final List<Attendance> visits = controller.selectedVisits;
      if (visits.isEmpty) {
        return const EmptyState(
          icon: Icons.history_rounded,
          title: 'Aucune visite',
          message: 'Les pointages de cet adherent apparaitront ici.',
          compact: true,
        );
      }
      return ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: visits.length,
        separatorBuilder: (_, __) => Divider(
          height: 14,
          color: context.palette.border.withValues(alpha: .5),
        ),
        itemBuilder: (BuildContext context, int i) {
          final Attendance a = visits[i];
          return Row(
            children: <Widget>[
              Icon(
                switch (a.method) {
                  CheckInMethod.face => Icons.face_rounded,
                  CheckInMethod.qr => Icons.qr_code_2_rounded,
                  CheckInMethod.manual => Icons.keyboard_rounded,
                },
                size: 15,
                color: context.palette.textMuted,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  Fmt.fullDate(a.checkInAt).capitalized,
                  style: context.texts.bodyMedium,
                ),
              ),
              Text(
                Fmt.time(a.checkInAt),
                style: context.texts.bodySmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          );
        },
      );
    });
  }
}

class _CardTab extends GetView<MembersController> {
  const _CardTab({required this.view});
  final MemberView view;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        Center(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: QrImageView(
              data: 'IRONCORE:${view.member.code}',
              size: 180,
              backgroundColor: Colors.white,
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: Color(0xFF141C26),
              ),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: Color(0xFF141C26),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Text(
            view.member.code,
            style: context.texts.headlineSmall?.copyWith(letterSpacing: 3),
          ),
        ),
        const SizedBox(height: 6),
        Center(
          child: Text(
            'Ce code est celui lu par la douchette a l\'entree.',
            textAlign: TextAlign.center,
            style: context.texts.bodySmall,
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: () => controller.printCard(view),
          icon: const Icon(Icons.print_rounded, size: 17),
          label: const Text('Imprimer la carte adherent'),
        ),
        const SizedBox(height: 24),
        Divider(color: p.border),
        const SizedBox(height: 18),
        Row(
          children: <Widget>[
            Icon(
              view.member.hasFace
                  ? Icons.verified_user_rounded
                  : Icons.no_accounts_rounded,
              size: 18,
              color: view.member.hasFace
                  ? AppColors.success
                  : p.textMuted,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                view.member.hasFace
                    ? 'Face ID actif : cet adherent peut entrer sans carte.'
                    : 'Face ID non configure. La carte QR reste necessaire.',
                style: context.texts.bodySmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: <Widget>[
            Expanded(
              child: FilledButton.icon(
                onPressed: () =>
                    FaceEnrollDialog.open(controller, view.member),
                icon: const Icon(Icons.face_retouching_natural_rounded, size: 17),
                label: Text(
                  view.member.hasFace ? 'Reenroler' : 'Enroler le visage',
                ),
              ),
            ),
            if (view.member.hasFace) ...<Widget>[
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: () => controller.removeFace(view.member),
                icon: const Icon(Icons.delete_outline_rounded, size: 16),
                label: const Text('Retirer'),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
