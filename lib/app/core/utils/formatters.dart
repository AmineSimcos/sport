import 'package:intl/intl.dart';

/// Formatage des dates, montants et durees utilise dans toute l'application.
class Fmt {
  Fmt._();

  /// Devise affichee, alimentee par les reglages au demarrage.
  static String currency = 'DA';

  static final DateFormat _d = DateFormat('dd/MM/yyyy');
  static final DateFormat _dShort = DateFormat('dd/MM');
  static final DateFormat _dt = DateFormat('dd/MM/yyyy HH:mm');
  static final DateFormat _t = DateFormat('HH:mm');
  static final DateFormat _month = DateFormat('MMM yyyy', 'fr_FR');
  static final DateFormat _dayName = DateFormat('EEE', 'fr_FR');
  static final DateFormat _full = DateFormat('EEEE d MMMM yyyy', 'fr_FR');
  static final NumberFormat _num = NumberFormat('#,##0.##', 'fr_FR');
  static final NumberFormat _int = NumberFormat('#,##0', 'fr_FR');

  static String date(DateTime? v) => v == null ? '—' : _d.format(v);
  static String dateShort(DateTime? v) => v == null ? '—' : _dShort.format(v);
  static String dateTime(DateTime? v) => v == null ? '—' : _dt.format(v);
  static String time(DateTime? v) => v == null ? '—' : _t.format(v);
  static String month(DateTime v) => _month.format(v);
  static String dayName(DateTime v) => _dayName.format(v);
  static String fullDate(DateTime v) => _full.format(v);

  /// Montant suivi du symbole de devise. Les espaces fines insecables
  /// produites par le format francais sont remplacees par des espaces
  /// normales, mieux rendues par les polices systeme sous Windows.
  static String money(num? v) =>
      '${_num.format(v ?? 0)} $currency'.replaceAll(' ', ' ');

  static String number(num? v) => _num.format(v ?? 0);
  static String integer(num? v) => _int.format(v ?? 0);
  static String percent(num? v) => '${_num.format(v ?? 0)} %';

  /// Ecart humain entre maintenant et [v] (ex. « il y a 3 h »).
  static String relative(DateTime v) {
    final Duration diff = DateTime.now().difference(v);
    if (diff.inSeconds < 60) return 'a l\'instant';
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'il y a ${diff.inHours} h';
    if (diff.inDays < 7) return 'il y a ${diff.inDays} j';
    return date(v);
  }

  /// Formate un nombre de jours restants en libelle court.
  static String daysLeft(int days) {
    if (days < 0) return 'Expire depuis ${days.abs()} j';
    if (days == 0) return 'Dernier jour';
    if (days == 1) return '1 jour restant';
    return '$days jours restants';
  }

  static String initials(String first, String last) {
    final String a = first.trim().isEmpty ? '' : first.trim()[0];
    final String b = last.trim().isEmpty ? '' : last.trim()[0];
    final String out = (a + b).toUpperCase();
    return out.isEmpty ? '?' : out;
  }
}
