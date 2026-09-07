import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/extensions.dart';

/// Commandes de fenetre integrees a l'application.
///
/// Sur un ecran de portable, la barre de titre de Windows peut se retrouver
/// hors champ ou masquee : ces trois boutons garantissent qu'on peut toujours
/// reduire, agrandir ou fermer IronCore depuis l'interface elle-meme.
class WindowButtons extends StatefulWidget {
  const WindowButtons({super.key});

  @override
  State<WindowButtons> createState() => _WindowButtonsState();
}

class _WindowButtonsState extends State<WindowButtons> with WindowListener {
  bool _maximized = false;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    _refresh();
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowMaximize() => setState(() => _maximized = true);

  @override
  void onWindowUnmaximize() => setState(() => _maximized = false);

  /// Le greffon window_manager n'existe pas dans les tests ni sur mobile :
  /// on absorbe son absence plutot que de casser le rendu de la barre.
  Future<void> _refresh() async {
    try {
      final bool m = await windowManager.isMaximized();
      if (mounted) setState(() => _maximized = m);
    } catch (_) {
      // Fenetre non geree sur cette plateforme.
    }
  }

  Future<void> _toggleMaximize() async {
    try {
      if (await windowManager.isMaximized()) {
        await windowManager.unmaximize();
      } else {
        await windowManager.maximize();
      }
    } catch (_) {
      // Rien a faire : la fenetre n'est pas pilotable ici.
    }
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // Plateforme sans gestion de fenetre.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _WindowButton(
          icon: Icons.remove_rounded,
          tooltip: 'Reduire',
          onPressed: () => _guard(windowManager.minimize),
        ),
        _WindowButton(
          icon: _maximized
              ? Icons.filter_none_rounded
              : Icons.crop_square_rounded,
          tooltip: _maximized ? 'Restaurer' : 'Agrandir',
          iconSize: _maximized ? 13 : 15,
          onPressed: _toggleMaximize,
        ),
        _WindowButton(
          icon: Icons.close_rounded,
          tooltip: 'Fermer',
          danger: true,
          onPressed: () => _guard(windowManager.close),
        ),
      ],
    );
  }
}

class _WindowButton extends StatelessWidget {
  const _WindowButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.danger = false,
    this.iconSize = 15,
  });

  final IconData icon;
  final String tooltip;
  final Future<void> Function() onPressed;
  final bool danger;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          hoverColor: danger
              ? AppColors.danger.withValues(alpha: .16)
              : p.cardAlt,
          child: SizedBox(
            width: 34,
            height: 30,
            child: Icon(icon, size: iconSize, color: p.textMuted),
          ),
        ),
      ),
    );
  }
}

/// Rend une barre d'en-tete deplacable comme une barre de titre native.
///
/// La barre de titre de Windows etant masquee, c'est cette zone qui permet de
/// deplacer la fenetre ; le double-clic bascule entre agrandi et restaure,
/// comme on l'attend d'une barre de titre.
class WindowDragArea extends StatelessWidget {
  const WindowDragArea({super.key, required this.child});

  final Widget child;

  Future<void> _toggleMaximize() async {
    try {
      if (await windowManager.isMaximized()) {
        await windowManager.unmaximize();
      } else {
        await windowManager.maximize();
      }
    } catch (_) {
      // Plateforme sans gestion de fenetre (tests, mobile).
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onDoubleTap: _toggleMaximize,
      onPanStart: (_) {
        try {
          windowManager.startDragging();
        } catch (_) {
          // Idem : sans gestionnaire de fenetre, on ignore le geste.
        }
      },
      child: child,
    );
  }
}
