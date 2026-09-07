import 'package:get/get.dart';

import '../../core/values/app_constants.dart';
import '../models/staff.dart';
import '../repositories/staff_repository.dart';

/// Session de l'utilisateur connecte au logiciel.
class AuthService extends GetxService {
  static AuthService get to => Get.find<AuthService>();

  final StaffRepository _repo = StaffRepository();
  final Rxn<Staff> current = Rxn<Staff>();

  bool get isLoggedIn => current.value != null;
  Staff? get user => current.value;
  int? get userId => current.value?.id;
  String get userName => current.value?.name ?? '—';
  StaffRole get role => current.value?.role ?? StaffRole.reception;

  /// Droit d'acces aux ecrans sensibles (finances, reglages, comptes).
  bool get canManage => role.canManage;

  Future<bool> login(String username, String password) async {
    final Staff? s = await _repo.authenticate(username, password);
    if (s == null) return false;
    current.value = s;
    return true;
  }

  void logout() => current.value = null;

  Future<void> refresh() async {
    final int? id = userId;
    if (id == null) return;
    final List<Staff> all = await _repo.all();
    current.value = all.firstWhereOrNull((Staff s) => s.id == id);
  }
}
