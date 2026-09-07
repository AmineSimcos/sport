import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/member_avatar.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../data/models/member_view.dart';
import '../controllers/members_controller.dart';
import '../widgets/member_detail_panel.dart';
import '../widgets/member_form.dart';

/// Fichier des adherents : liste filtrable et fiche detaillee.
class MembersView extends GetView<MembersController> {
  const MembersView({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          PageHeader(
            title: 'Adherents',
            subtitle: 'Fiches, abonnements et enrolement Face ID',
            actions: <Widget>[
              OutlinedButton.icon(
                onPressed: controller.load,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Actualiser'),
              ),
              FilledButton.icon(
                onPressed: () => MemberForm.open(controller),
                icon: const Icon(Icons.person_add_rounded, size: 16),
                label: const Text('Nouvel adherent'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _Toolbar(),
          const SizedBox(height: 14),
          Expanded(
            child: Obx(() {
              final MemberView? sel = controller.selected.value;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(child: _MembersTable()),
                  if (sel != null) ...<Widget>[
                    const SizedBox(width: 16),
                    SizedBox(
                      width: 420,
                      child: MemberDetailPanel(view: sel),
                    ),
                  ],
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _Toolbar extends GetView<MembersController> {
  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final Map<MemberFilter, int> counts = controller.counts;
      return Row(
        children: <Widget>[
          SearchField(
            width: 340,
            hint: 'Nom, telephone ou code adherent...',
            onChanged: controller.setQuery,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: MemberFilter.values.map((MemberFilter f) {
                  final bool active = controller.filter.value == f;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _FilterChip(
                      label: f.label,
                      count: counts[f] ?? 0,
                      active: active,
                      onTap: () => controller.setFilter(f),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.active,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Material(
      color: active ? AppColors.primarySoft : p.card,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active ? AppColors.primary.withValues(alpha: .5) : p.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? AppColors.primary : p.textMuted,
                ),
              ),
              const SizedBox(width: 7),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                decoration: BoxDecoration(
                  color: (active ? AppColors.primary : p.textMuted)
                      .withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: active ? AppColors.primary : p.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MembersTable extends GetView<MembersController> {
  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return AppCard(
      padding: EdgeInsets.zero,
      child: Obx(() {
        final List<MemberView> rows = controller.visible;

        return Column(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: p.border)),
              ),
              child: Row(
                children: <Widget>[
                  const SizedBox(width: 46),
                  Expanded(flex: 26, child: _Th('Adherent')),
                  Expanded(flex: 16, child: _Th('Contact')),
                  Expanded(flex: 20, child: _Th('Formule en cours')),
                  Expanded(flex: 16, child: _Th('Reste')),
                  Expanded(flex: 14, child: _Th('Statut')),
                  Expanded(flex: 12, child: _Th('Visites')),
                  const SizedBox(width: 100),
                ],
              ),
            ),
            Expanded(
              child: LoadingOverlay(
                loading: controller.loading.value,
                child: rows.isEmpty
                    ? EmptyState(
                        icon: Icons.people_outline_rounded,
                        title: 'Aucun adherent',
                        message: controller.query.value.isEmpty
                            ? 'Commencez par creer une premiere fiche adherent.'
                            : 'Aucun resultat pour cette recherche.',
                        action: FilledButton.icon(
                          onPressed: () => MemberForm.open(controller),
                          icon: const Icon(Icons.person_add_rounded, size: 16),
                          label: const Text('Nouvel adherent'),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        itemCount: rows.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          color: p.border.withValues(alpha: .5),
                          indent: 18,
                          endIndent: 18,
                        ),
                        itemBuilder: (BuildContext context, int i) =>
                            _MemberRow(view: rows[i]),
                      ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _Th extends StatelessWidget {
  const _Th(this.label);
  final String label;

  @override
  Widget build(BuildContext context) =>
      Text(label, style: context.texts.labelSmall);
}

class _MemberRow extends GetView<MembersController> {
  const _MemberRow({required this.view});

  final MemberView view;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    return Obx(() {
      final bool selected =
          controller.selected.value?.member.id == view.member.id;

      return Material(
        color: selected ? AppColors.primarySoft : Colors.transparent,
        child: InkWell(
          onTap: () => controller.select(view.member.id!),
          hoverColor: p.cardAlt.withValues(alpha: .6),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Row(
              children: <Widget>[
                MemberAvatar(
                  member: view.member,
                  size: 38,
                  showFaceBadge: true,
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 26,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        view.member.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.titleSmall,
                      ),
                      Text(
                        '${view.member.code} · ${view.member.discipline ?? 'sans discipline'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.bodySmall?.copyWith(fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 16,
                  child: Text(
                    view.member.phone ?? '—',
                    style: context.texts.bodyMedium,
                  ),
                ),
                Expanded(
                  flex: 20,
                  child: Text(
                    view.subscription?.planName ?? 'Aucune formule',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.bodyMedium,
                  ),
                ),
                Expanded(
                  flex: 16,
                  child: Text(
                    view.subscription?.remainingLabel ?? '—',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: view.status == MemberStatus.expired
                          ? AppColors.danger
                          : view.status == MemberStatus.expiringSoon
                              ? AppColors.warning
                              : null,
                    ),
                  ),
                ),
                Expanded(
                  flex: 14,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: StatusPill.member(view.status, dense: true),
                  ),
                ),
                Expanded(
                  flex: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        '${view.totalCheckIns}',
                        style: context.texts.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        view.lastCheckIn == null
                            ? 'jamais venu'
                            : Fmt.relative(view.lastCheckIn!),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.bodySmall?.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 100,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      IconAction(
                        icon: Icons.badge_outlined,
                        tooltip: 'Imprimer la carte',
                        onPressed: () => controller.printCard(view),
                        size: 16,
                      ),
                      IconAction(
                        icon: Icons.edit_outlined,
                        tooltip: 'Modifier',
                        onPressed: () =>
                            MemberForm.open(controller, existing: view.member),
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
