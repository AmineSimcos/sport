import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/member_avatar.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../data/models/check_in_result.dart';
import '../../../data/models/subscription.dart';

/// Carte plein cadre affichee apres une tentative de pointage.
///
/// C'est l'element que l'adherent lit a l'entree : le reste doit disparaitre
/// derriere le verdict, le nom et le solde restant.
class CheckInResultCard extends StatelessWidget {
  const CheckInResultCard({
    super.key,
    required this.result,
    required this.onDismiss,
    this.onForce,
    this.onRenew,
  });

  final CheckInResult result;
  final VoidCallback onDismiss;
  final VoidCallback? onForce;
  final VoidCallback? onRenew;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool ok = result.granted;
    final Color color = switch (result.outcome) {
      CheckInOutcome.granted => AppColors.success,
      CheckInOutcome.alreadyCheckedIn => AppColors.info,
      CheckInOutcome.frozen => AppColors.info,
      _ => AppColors.danger,
    };

    final Subscription? sub = result.subscription;

    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      tween: Tween<double>(begin: .94, end: 1),
      builder: (BuildContext context, double v, Widget? child) =>
          Transform.scale(scale: v, child: child),
      child: Container(
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: color.withValues(alpha: .5), width: 1.5),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: color.withValues(alpha: .18),
              blurRadius: 44,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .14),
                shape: BoxShape.circle,
                border: Border.all(color: color.withValues(alpha: .4), width: 2),
              ),
              child: Icon(
                ok ? Icons.check_rounded : Icons.close_rounded,
                size: 44,
                color: color,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              result.outcome.title,
              textAlign: TextAlign.center,
              style: context.texts.displaySmall?.copyWith(color: color),
            ),
            const SizedBox(height: 8),
            Text(
              result.outcome.message,
              textAlign: TextAlign.center,
              style: context.texts.bodyMedium?.copyWith(color: p.textMuted),
            ),
            if (result.member != null) ...<Widget>[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.cardAlt,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        MemberAvatar(member: result.member!, size: 54),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                result.member!.fullName,
                                style: context.texts.titleLarge,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${result.member!.code} · '
                                '${result.member!.discipline ?? 'Discipline non precisee'}',
                                style: context.texts.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        if (result.confidence != null)
                          StatusPill(
                            label:
                                'Similarite ${(result.confidence! * 100).toStringAsFixed(0)} %',
                            color: AppColors.info,
                            icon: Icons.face_rounded,
                            dense: true,
                          ),
                      ],
                    ),
                    if (sub != null) ...<Widget>[
                      const SizedBox(height: 18),
                      _RemainingBlock(sub: sub, color: color),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (onRenew != null && !ok) ...<Widget>[
                  FilledButton.icon(
                    onPressed: onRenew,
                    icon: const Icon(Icons.card_membership_rounded, size: 16),
                    label: const Text('Renouveler'),
                  ),
                  const SizedBox(width: 10),
                ],
                if (onForce != null && !ok) ...<Widget>[
                  OutlinedButton.icon(
                    onPressed: onForce,
                    icon: const Icon(Icons.lock_open_rounded, size: 16),
                    label: const Text('Autoriser quand meme'),
                  ),
                  const SizedBox(width: 10),
                ],
                OutlinedButton(
                  onPressed: onDismiss,
                  child: const Text('Suivant'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Bloc « reste a consommer » : jours restants ou seances restantes.
class _RemainingBlock extends StatelessWidget {
  const _RemainingBlock({required this.sub, required this.color});

  final Subscription sub;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final bool bySessions = sub.planType == PlanType.sessions;
    final int value = bySessions ? sub.sessionsLeft : sub.daysLeft;
    final String unit = bySessions ? 'seance(s)' : 'jour(s)';

    return Column(
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text('Formule', style: context.texts.labelSmall),
                const SizedBox(height: 3),
                Text(sub.planName, style: context.texts.titleSmall),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text('Reste', style: context.texts.labelSmall),
                const SizedBox(height: 1),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: <Widget>[
                    Text(
                      '${value < 0 ? 0 : value}',
                      style: context.texts.displaySmall?.copyWith(
                        color: value <= 3 ? AppColors.warning : color,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(unit, style: context.texts.bodySmall),
                  ],
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        ThinProgress(
          value: 1 - sub.progress,
          color: value <= 3 ? AppColors.warning : color,
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              bySessions
                  ? '${sub.sessionsUsed} / ${sub.sessionsTotal} seances utilisees'
                  : 'Valide jusqu\'au ${Fmt.date(sub.endDate)}',
              style: context.texts.bodySmall,
            ),
            if (!sub.isFullyPaid)
              StatusPill(
                label: 'Solde ${Fmt.money(sub.balance)}',
                color: AppColors.warning,
                icon: Icons.payments_rounded,
                dense: true,
              ),
          ],
        ),
      ],
    );
  }
}
