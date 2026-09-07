import 'package:flutter/material.dart';

/// Palette centrale de l'application « IronCore ».
///
/// Deux ambiances sont fournies : sombre (par défaut, adaptée aux écrans
/// d'accueil de salle) et claire (adaptée aux bureaux très éclairés).
class AppColors {
  AppColors._();

  // ── Accents (identiques dans les deux thèmes) ──────────────────────────
  static const Color primary = Color(0xFFFF5A1F); // orange énergie
  static const Color primaryDark = Color(0xFFD9430E);
  static const Color primarySoft = Color(0x22FF5A1F);

  static const Color success = Color(0xFF17C964);
  static const Color successSoft = Color(0x2217C964);
  static const Color warning = Color(0xFFF5A524);
  static const Color warningSoft = Color(0x22F5A524);
  static const Color danger = Color(0xFFF3465B);
  static const Color dangerSoft = Color(0x22F3465B);
  static const Color info = Color(0xFF4C8DFF);
  static const Color infoSoft = Color(0x224C8DFF);
  static const Color violet = Color(0xFF9B5CFF);
  static const Color teal = Color(0xFF00C2B2);

  // ── Thème sombre ──────────────────────────────────────────────────────
  static const Color dBackground = Color(0xFF0B0F14);
  static const Color dSurface = Color(0xFF121922);
  static const Color dCard = Color(0xFF18212C);
  static const Color dCardAlt = Color(0xFF1E2936);
  static const Color dBorder = Color(0xFF25313F);
  static const Color dText = Color(0xFFEDF2F7);
  static const Color dTextMuted = Color(0xFF8C9BAD);

  // ── Thème clair ───────────────────────────────────────────────────────
  static const Color lBackground = Color(0xFFF4F6FA);
  static const Color lSurface = Color(0xFFFFFFFF);
  static const Color lCard = Color(0xFFFFFFFF);
  static const Color lCardAlt = Color(0xFFF0F3F8);
  static const Color lBorder = Color(0xFFE2E7F0);
  static const Color lText = Color(0xFF141C26);
  static const Color lTextMuted = Color(0xFF6B7A8D);

  /// Palette categorielle des graphiques.
  ///
  /// L'ordre des teintes est le mecanisme de securite : il a ete valide pour
  /// la separation daltonienne des paires adjacentes et pour le contraste sur
  /// les deux fonds de l'application. Ne pas reordonner ni cycler au-dela de
  /// huit series (au-dela, regrouper dans « Autres »).
  static const List<Color> chartLight = <Color>[
    Color(0xFF2A78D6), // bleu
    Color(0xFFEB6834), // orange
    Color(0xFF1BAF7A), // aqua
    Color(0xFFEDA100), // jaune
    Color(0xFFE87BA4), // magenta
    Color(0xFF008300), // vert
    Color(0xFF4A3AA7), // violet
    Color(0xFFE34948), // rouge
  ];

  static const List<Color> chartDark = <Color>[
    Color(0xFF3987E5),
    Color(0xFFD95926),
    Color(0xFF199E70),
    Color(0xFFC98500),
    Color(0xFFD55181),
    Color(0xFF008300),
    Color(0xFF9085E9),
    Color(0xFFE66767),
  ];

  /// Serie [i] pour le theme courant, sans cycle au-dela de la 8e teinte.
  static Color series(int i, bool isDark) {
    final List<Color> src = isDark ? chartDark : chartLight;
    return src[i % src.length];
  }

  /// Alias historique utilise pour deriver des couleurs stables (avatars).
  static const List<Color> chart = chartDark;

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFFFF7A3D), Color(0xFFFF3D2E)],
  );

  static const LinearGradient successGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFF2BD97A), Color(0xFF00A86B)],
  );

  static const LinearGradient infoGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFF6FA8FF), Color(0xFF3A6DF0)],
  );

  static const LinearGradient violetGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFFB07BFF), Color(0xFF7A3DF0)],
  );
}

/// Jeu de tokens résolus pour le thème courant, exposé via
/// `Theme.of(context).extension<AppPalette>()!` ou l'extension `context.palette`.
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.card,
    required this.cardAlt,
    required this.border,
    required this.text,
    required this.textMuted,
    required this.isDark,
  });

  final Color background;
  final Color surface;
  final Color card;
  final Color cardAlt;
  final Color border;
  final Color text;
  final Color textMuted;
  final bool isDark;

  static const AppPalette dark = AppPalette(
    background: AppColors.dBackground,
    surface: AppColors.dSurface,
    card: AppColors.dCard,
    cardAlt: AppColors.dCardAlt,
    border: AppColors.dBorder,
    text: AppColors.dText,
    textMuted: AppColors.dTextMuted,
    isDark: true,
  );

  static const AppPalette light = AppPalette(
    background: AppColors.lBackground,
    surface: AppColors.lSurface,
    card: AppColors.lCard,
    cardAlt: AppColors.lCardAlt,
    border: AppColors.lBorder,
    text: AppColors.lText,
    textMuted: AppColors.lTextMuted,
    isDark: false,
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? card,
    Color? cardAlt,
    Color? border,
    Color? text,
    Color? textMuted,
    bool? isDark,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      card: card ?? this.card,
      cardAlt: cardAlt ?? this.cardAlt,
      border: border ?? this.border,
      text: text ?? this.text,
      textMuted: textMuted ?? this.textMuted,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardAlt: Color.lerp(cardAlt, other.cardAlt, t)!,
      border: Color.lerp(border, other.border, t)!,
      text: Color.lerp(text, other.text, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}
