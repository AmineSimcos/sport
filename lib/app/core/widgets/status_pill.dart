import 'package:flutter/material.dart';

import '../../data/models/member_view.dart';
import '../theme/app_colors.dart';
import '../utils/extensions.dart';

/// Pastille de statut coloree.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.dense = false,
    this.solid = false,
  });

  /// Variante prete a l'emploi pour l'etat d'un adherent.
  factory StatusPill.member(MemberStatus status, {bool dense = false}) {
    final (Color c, IconData i) = switch (status) {
      MemberStatus.active => (AppColors.success, Icons.check_circle_rounded),
      MemberStatus.expiringSoon => (AppColors.warning, Icons.schedule_rounded),
      MemberStatus.expired => (AppColors.danger, Icons.cancel_rounded),
      MemberStatus.frozen => (AppColors.info, Icons.ac_unit_rounded),
      MemberStatus.none => (AppColors.dTextMuted, Icons.remove_circle_outline),
      MemberStatus.inactive => (AppColors.dTextMuted, Icons.block_rounded),
    };
    return StatusPill(label: status.label, color: c, icon: i, dense: dense);
  }

  final String label;
  final Color color;
  final IconData? icon;
  final bool dense;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 8 : 10,
        vertical: dense ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: solid ? color : color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: solid ? 1 : .3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: dense ? 11 : 13, color: solid ? color.onTop : color),
            SizedBox(width: dense ? 4 : 6),
          ],
          // La pastille est souvent posee dans une colonne etroite : le
          // libelle doit pouvoir se tronquer plutot que deborder.
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              style: TextStyle(
                fontSize: dense ? 10.5 : 11.5,
                fontWeight: FontWeight.w700,
                color: solid ? color.onTop : color,
                letterSpacing: .1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Jauge horizontale fine (progression d'abonnement, niveau de stock...).
class ThinProgress extends StatelessWidget {
  const ThinProgress({
    super.key,
    required this.value,
    this.color = AppColors.primary,
    this.height = 6,
  });

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: value.clamp(0, 1),
        minHeight: height,
        backgroundColor: context.palette.cardAlt,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }
}
