import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/common.dart';
import '../../home/widgets/window_buttons.dart';
import '../controllers/login_controller.dart';

/// Page de connexion, plein ecran, avec un panneau de marque a gauche.
class LoginView extends GetView<LoginController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: <Widget>[
          const _LoginTitleBar(),
          Expanded(
            child: Row(
              children: <Widget>[
                if (context.screenWidth > 900)
                  const Expanded(flex: 5, child: _Brand()),
                Expanded(
                  flex: 4,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(40),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 400),
                        child: const _LoginForm(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Barre de titre de l'ecran de connexion : la fenetre n'a pas de cadre
/// natif, il faut donc pouvoir la deplacer et la fermer d'ici.
class _LoginTitleBar extends StatelessWidget {
  const _LoginTitleBar();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return WindowDragArea(
      child: Container(
        height: 44,
        padding: const EdgeInsets.only(left: 18, right: 10),
        decoration: BoxDecoration(
          color: p.surface,
          border: Border(bottom: BorderSide(color: p.border)),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(
                Icons.fitness_center_rounded,
                color: Colors.white,
                size: 12,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '${AppConstants.appName} — ${AppConstants.appTagline}',
              style: context.texts.bodySmall,
            ),
            const Spacer(),
            const WindowButtons(),
          ],
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF141C26), Color(0xFF2A1410)],
        ),
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            right: -120,
            top: -80,
            child: Container(
              width: 420,
              height: 420,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: .12),
              ),
            ),
          ),
          Positioned(
            left: -90,
            bottom: -110,
            child: Container(
              width: 330,
              height: 330,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.info.withValues(alpha: .10),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(56),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: .4),
                        blurRadius: 30,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.fitness_center_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 30),
                const Text(
                  AppConstants.appName,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 46,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.5,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  AppConstants.appTagline,
                  style: TextStyle(
                    color: Color(0xFF8C9BAD),
                    fontSize: 15,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 40),
                const _Bullet(
                  icon: Icons.face_retouching_natural_rounded,
                  title: 'Pointage par reconnaissance faciale',
                  text:
                      'Le membre entre, la salle sait qui il est et ce qu\'il lui reste.',
                ),
                const _Bullet(
                  icon: Icons.qr_code_2_rounded,
                  title: 'Carte QR pour les postes sans webcam',
                  text:
                      'Une douchette USB suffit : le code adherent fait le reste.',
                ),
                const _Bullet(
                  icon: Icons.storefront_rounded,
                  title: 'Boutique integree',
                  text:
                      'Eau, whey, doses, snacks, textile et accessoires au comptoir.',
                ),
                const _Bullet(
                  icon: Icons.insights_rounded,
                  title: 'Statistiques completes',
                  text:
                      'Frequentation, recettes, marges et fidelisation en un coup d\'oeil.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .07),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: Colors.white.withValues(alpha: .1)),
            ),
            child: Icon(icon, size: 17, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: const TextStyle(
                    color: Color(0xFF8C9BAD),
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginForm extends GetView<LoginController> {
  const _LoginForm();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(32),
      elevated: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text('Connexion', style: context.texts.headlineMedium),
          const SizedBox(height: 6),
          Text(
            'Identifiez-vous pour ouvrir la caisse et l\'accueil.',
            style: context.texts.bodySmall,
          ),
          const SizedBox(height: 28),
          Field(
            label: 'IDENTIFIANT',
            child: TextField(
              controller: controller.username,
              autofocus: true,
              onSubmitted: (_) => controller.submit(),
              decoration: const InputDecoration(
                hintText: 'admin',
                prefixIcon: Icon(Icons.person_outline_rounded, size: 18),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Obx(
            () => Field(
              label: 'MOT DE PASSE',
              child: TextField(
                controller: controller.password,
                obscureText: controller.obscure.value,
                onSubmitted: (_) => controller.submit(),
                decoration: InputDecoration(
                  hintText: '••••••',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
                  suffixIcon: IconButton(
                    icon: Icon(
                      controller.obscure.value
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 17,
                    ),
                    onPressed: controller.toggleObscure,
                  ),
                ),
              ),
            ),
          ),
          Obx(
            () => controller.error.value.isEmpty
                ? const SizedBox(height: 20)
                : Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.dangerSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.danger.withValues(alpha: .35),
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          const Icon(
                            Icons.error_outline_rounded,
                            size: 16,
                            color: AppColors.danger,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              controller.error.value,
                              style: context.texts.bodySmall?.copyWith(
                                color: AppColors.danger,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
          Obx(
            () => FilledButton.icon(
              onPressed: controller.loading.value ? null : controller.submit,
              icon: controller.loading.value
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.login_rounded, size: 18),
              label: const Text('Se connecter'),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: TextButton.icon(
              onPressed: controller.fillDefault,
              icon: const Icon(Icons.help_outline_rounded, size: 15),
              label: const Text('Premiere ouverture ? (admin / admin)'),
            ),
          ),
        ],
      ),
    );
  }
}
