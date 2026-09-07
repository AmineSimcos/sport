import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/extensions.dart';

/// Etat vide illustre.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(compact ? 16 : 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: compact ? 52 : 72,
              height: compact ? 52 : 72,
              decoration: BoxDecoration(
                color: context.palette.cardAlt,
                borderRadius: BorderRadius.circular(compact ? 16 : 22),
              ),
              child: Icon(
                icon,
                size: compact ? 24 : 32,
                color: context.palette.textMuted,
              ),
            ),
            SizedBox(height: compact ? 12 : 18),
            Text(title, style: context.texts.titleMedium),
            if (message != null) ...<Widget>[
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: context.texts.bodySmall,
                ),
              ),
            ],
            if (action != null) ...<Widget>[
              const SizedBox(height: 18),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Champ de recherche compact avec effacement rapide.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.onChanged,
    this.hint = 'Rechercher...',
    this.controller,
    this.width,
    this.autofocus = false,
  });

  final ValueChanged<String> onChanged;
  final String hint;
  final TextEditingController? controller;
  final double? width;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: TextField(
        controller: controller,
        autofocus: autofocus,
        onChanged: onChanged,
        style: context.texts.bodyMedium,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const Icon(Icons.search_rounded, size: 18),
          suffixIcon: controller == null
              ? null
              : ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller!,
                  builder: (_, TextEditingValue v, __) => v.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          icon: const Icon(Icons.close_rounded, size: 16),
                          onPressed: () {
                            controller!.clear();
                            onChanged('');
                          },
                        ),
                ),
        ),
      ),
    );
  }
}

/// En-tete de page : titre, sous-titre et actions alignees a droite.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const <Widget>[],
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(title, style: context.texts.headlineSmall),
              if (subtitle != null) ...<Widget>[
                const SizedBox(height: 3),
                Text(subtitle!, style: context.texts.bodySmall),
              ],
            ],
          ),
        ),
        ...actions.map(
          (Widget a) => Padding(
            padding: const EdgeInsets.only(left: 10),
            child: a,
          ),
        ),
      ],
    );
  }
}

/// Groupe de filtres exclusifs facon segmented control.
class SegmentedFilter<T> extends StatelessWidget {
  const SegmentedFilter({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
  });

  final Map<T, String> items;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.cardAlt,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: p.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: items.entries.map((MapEntry<T, String> e) {
          final bool selected = e.key == value;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: Material(
              color: selected ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(AppTheme.radiusSm + 2),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppTheme.radiusSm + 2),
                onTap: () => onChanged(e.key),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Text(
                    e.value,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : p.textMuted,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Bouton icone discret avec info-bulle.
class IconAction extends StatelessWidget {
  const IconAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
    this.size = 18,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, size: size),
        color: color ?? context.palette.textMuted,
        hoverColor: context.palette.cardAlt,
        constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
        // Le remplissage doit etre neutralise dans le style : sinon Material
        // conserve ses 8 px et chaque bouton occupe 48 px, ce qui fait
        // deborder les colonnes d'actions des tableaux.
        style: IconButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(34, 34),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          ),
        ),
      ),
    );
  }
}

/// Voile de chargement pose sur un contenu deja affiche.
class LoadingOverlay extends StatelessWidget {
  const LoadingOverlay({super.key, required this.loading, required this.child});

  final bool loading;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        child,
        if (loading)
          Positioned.fill(
            child: ColoredBox(
              color: context.palette.background.withValues(alpha: .55),
              child: const Center(
                child: SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Boite a outils pour les retours utilisateur (toasts et confirmations).
class Ui {
  Ui._();

  static void success(String message, {String title = 'Termine'}) =>
      _snack(title, message, AppColors.success, Icons.check_circle_rounded);

  static void error(String message, {String title = 'Erreur'}) =>
      _snack(title, message, AppColors.danger, Icons.error_rounded);

  static void warn(String message, {String title = 'Attention'}) =>
      _snack(title, message, AppColors.warning, Icons.warning_rounded);

  static void info(String message, {String title = 'Info'}) =>
      _snack(title, message, AppColors.info, Icons.info_rounded);

  static void _snack(String title, String message, Color color, IconData icon) {
    if (Get.isSnackbarOpen) Get.closeCurrentSnackbar();
    Get.rawSnackbar(
      titleText: Text(
        title,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 13.5,
        ),
      ),
      messageText: Text(
        message,
        style: TextStyle(
          color: Get.theme.extension<AppPalette>()?.text ?? Colors.white,
          fontSize: 12.5,
        ),
      ),
      icon: Icon(icon, color: color, size: 22),
      backgroundColor:
          Get.theme.extension<AppPalette>()?.cardAlt ?? AppColors.dCardAlt,
      borderColor: color.withValues(alpha: .4),
      borderWidth: 1,
      borderRadius: AppTheme.radiusMd,
      margin: const EdgeInsets.all(18),
      maxWidth: 420,
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 3),
      animationDuration: const Duration(milliseconds: 250),
    );
  }

  /// Boite de confirmation ; retourne vrai si l'utilisateur valide.
  static Future<bool> confirm({
    required String title,
    required String message,
    String confirmLabel = 'Confirmer',
    String cancelLabel = 'Annuler',
    bool danger = false,
    IconData icon = Icons.help_outline_rounded,
  }) async {
    final Color color = danger ? AppColors.danger : AppColors.primary;
    final bool? ok = await Get.dialog<bool>(
      Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: color, size: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(title, style: Get.textTheme.titleLarge),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(message, style: Get.textTheme.bodyMedium),
                const SizedBox(height: 26),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    OutlinedButton(
                      onPressed: () => Get.back<bool>(result: false),
                      child: Text(cancelLabel),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: color),
                      onPressed: () => Get.back<bool>(result: true),
                      child: Text(confirmLabel),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      barrierColor: Colors.black.withValues(alpha: .55),
    );
    return ok ?? false;
  }

  /// Ouvre un formulaire dans une boite de dialogue de largeur fixe.
  static Future<T?> form<T>(Widget child, {double width = 560}) {
    return Get.dialog<T>(
      Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width, maxHeight: 720),
          child: child,
        ),
      ),
      barrierColor: Colors.black.withValues(alpha: .55),
    );
  }
}

/// En-tete standard des formulaires en boite de dialogue.
class DialogHeader extends StatelessWidget {
  const DialogHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon = Icons.edit_rounded,
  });

  final String title;
  final String? subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(title, style: context.texts.titleLarge),
              if (subtitle != null)
                Text(subtitle!, style: context.texts.bodySmall),
            ],
          ),
        ),
        IconAction(
          icon: Icons.close_rounded,
          tooltip: 'Fermer',
          onPressed: () => Get.back<void>(),
        ),
      ],
    );
  }
}

/// Champ de formulaire homogene (libelle au-dessus, aide en dessous).
class Field extends StatelessWidget {
  const Field({
    super.key,
    required this.label,
    required this.child,
    this.hint,
    this.flex = 1,
  });

  final String label;
  final Widget child;
  final String? hint;
  final int flex;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(label, style: context.texts.labelSmall),
        const SizedBox(height: 6),
        child,
        if (hint != null) ...<Widget>[
          const SizedBox(height: 4),
          Text(hint!, style: context.texts.bodySmall?.copyWith(fontSize: 11)),
        ],
      ],
    );
  }
}

/// Ligne de champs repartis horizontalement avec un espacement constant.
class FieldRow extends StatelessWidget {
  const FieldRow({super.key, required this.children, this.spacing = 14});

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (int i = 0; i < children.length; i++) ...<Widget>[
          Expanded(child: children[i]),
          if (i != children.length - 1) SizedBox(width: spacing),
        ],
      ],
    );
  }
}

/// Formateur limitant la saisie aux nombres decimaux.
final List<TextInputFormatter> decimalInput = <TextInputFormatter>[
  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
];

final List<TextInputFormatter> integerInput = <TextInputFormatter>[
  FilteringTextInputFormatter.digitsOnly,
];
