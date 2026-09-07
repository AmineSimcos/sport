/// Validateurs reutilisables pour les formulaires.
class V {
  V._();

  static String? required(String? v, [String label = 'Ce champ']) =>
      (v == null || v.trim().isEmpty) ? '$label est obligatoire' : null;

  static String? name(String? v) {
    if (v == null || v.trim().isEmpty) return 'Obligatoire';
    if (v.trim().length < 2) return 'Trop court';
    return null;
  }

  static String? phone(String? v) {
    if (v == null || v.trim().isEmpty) return null; // facultatif
    final String digits = v.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.length < 8) return 'Numero invalide';
    return null;
  }

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return null; // facultatif
    final RegExp re = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');
    return re.hasMatch(v.trim()) ? null : 'Email invalide';
  }

  static String? positiveNumber(String? v, {bool allowZero = false}) {
    if (v == null || v.trim().isEmpty) return 'Obligatoire';
    final double? d = double.tryParse(v.replaceAll(',', '.'));
    if (d == null) return 'Nombre invalide';
    if (d < 0) return 'Doit etre positif';
    if (!allowZero && d == 0) return 'Doit etre superieur a 0';
    return null;
  }

  static String? positiveInt(String? v, {bool allowZero = false}) {
    if (v == null || v.trim().isEmpty) return 'Obligatoire';
    final int? d = int.tryParse(v.trim());
    if (d == null) return 'Entier invalide';
    if (d < 0) return 'Doit etre positif';
    if (!allowZero && d == 0) return 'Doit etre superieur a 0';
    return null;
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Obligatoire';
    if (v.length < 4) return 'Au moins 4 caracteres';
    return null;
  }

  /// Convertit une saisie utilisateur ("12,50") en double.
  static double toDouble(String? v, [double fallback = 0]) =>
      double.tryParse((v ?? '').trim().replaceAll(',', '.')) ?? fallback;

  static int toInt(String? v, [int fallback = 0]) =>
      int.tryParse((v ?? '').trim()) ?? fallback;
}
