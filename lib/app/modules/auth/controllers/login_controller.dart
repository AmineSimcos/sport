import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/common.dart';
import '../../../data/services/auth_service.dart';
import '../../../routes/app_routes.dart';

/// Ecran de connexion au logiciel.
class LoginController extends GetxController {
  final TextEditingController username = TextEditingController(text: 'admin');
  final TextEditingController password = TextEditingController();

  final RxBool loading = false.obs;
  final RxBool obscure = true.obs;
  final RxString error = ''.obs;

  @override
  void onClose() {
    username.dispose();
    password.dispose();
    super.onClose();
  }

  void toggleObscure() => obscure.toggle();

  Future<void> submit() async {
    error.value = '';
    if (username.text.trim().isEmpty || password.text.isEmpty) {
      error.value = 'Renseignez votre identifiant et votre mot de passe.';
      return;
    }
    loading.value = true;
    try {
      final bool ok =
          await AuthService.to.login(username.text.trim(), password.text);
      if (!ok) {
        error.value = 'Identifiant ou mot de passe incorrect.';
        return;
      }
      password.clear();
      Get.offAllNamed<void>(Routes.home);
    } catch (e) {
      error.value = 'Connexion impossible : $e';
    } finally {
      loading.value = false;
    }
  }

  /// Rappel du compte par defaut lors de la toute premiere ouverture.
  void fillDefault() {
    username.text = 'admin';
    password.text = 'admin';
    Ui.info('Identifiants par defaut remplis. Changez-les dans les reglages.');
  }
}
