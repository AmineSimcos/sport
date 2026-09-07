import 'dart:io';

import 'package:flutter/material.dart';

import '../../data/models/member.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';

/// Avatar d'adherent : photo si elle existe, initiales colorees sinon.
class MemberAvatar extends StatelessWidget {
  const MemberAvatar({
    super.key,
    required this.member,
    this.size = 40,
    this.showFaceBadge = false,
  });

  final Member member;
  final double size;

  /// Affiche une pastille lorsqu'un gabarit facial est enregistre.
  final bool showFaceBadge;

  @override
  Widget build(BuildContext context) {
    final Color color = _colorFor(member.code.isEmpty ? member.fullName : member.code);
    final String? path = member.photoPath;
    final bool hasPhoto = path != null && path.isNotEmpty && File(path).existsSync();

    final Widget avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .18),
        borderRadius: BorderRadius.circular(size * .32),
        border: Border.all(color: color.withValues(alpha: .35)),
        image: hasPhoto
            ? DecorationImage(image: FileImage(File(path)), fit: BoxFit.cover)
            : null,
      ),
      alignment: Alignment.center,
      child: hasPhoto
          ? null
          : Text(
              Fmt.initials(member.firstName, member.lastName),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: size * .36,
              ),
            ),
    );

    if (!showFaceBadge || !member.hasFace) return avatar;

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        avatar,
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: AppColors.success,
              shape: BoxShape.circle,
              border: Border.all(color: Theme.of(context).cardColor, width: 2),
            ),
            child: Icon(Icons.face_rounded, size: size * .22, color: Colors.white),
          ),
        ),
      ],
    );
  }

  /// Couleur stable derivee du code adherent, pour reconnaitre les fiches
  /// d'un coup d'oeil.
  static Color _colorFor(String seed) {
    int h = 0;
    for (final int c in seed.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return AppColors.chart[h % AppColors.chart.length];
  }
}
