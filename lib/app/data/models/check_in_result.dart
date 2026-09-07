import '../../core/values/app_constants.dart';
import 'member.dart';
import 'subscription.dart';

/// Issue possible d'une tentative de pointage.
enum CheckInOutcome {
  granted,
  alreadyCheckedIn,
  noSubscription,
  expired,
  noSessionsLeft,
  frozen,
  inactiveMember,
  unknownFace,
  unknownCode,
  error;

  bool get isGranted =>
      this == CheckInOutcome.granted || this == CheckInOutcome.alreadyCheckedIn;

  String get title => switch (this) {
        CheckInOutcome.granted => 'Acces autorise',
        CheckInOutcome.alreadyCheckedIn => 'Deja pointe',
        CheckInOutcome.noSubscription => 'Aucun abonnement',
        CheckInOutcome.expired => 'Abonnement expire',
        CheckInOutcome.noSessionsLeft => 'Carnet epuise',
        CheckInOutcome.frozen => 'Abonnement gele',
        CheckInOutcome.inactiveMember => 'Compte desactive',
        CheckInOutcome.unknownFace => 'Visage non reconnu',
        CheckInOutcome.unknownCode => 'Carte inconnue',
        CheckInOutcome.error => 'Erreur',
      };

  String get message => switch (this) {
        CheckInOutcome.granted => 'Bon entrainement !',
        CheckInOutcome.alreadyCheckedIn =>
          'Ce membre est deja entre il y a quelques minutes.',
        CheckInOutcome.noSubscription =>
          'Ce membre n\'a aucune formule en cours. Passez a la caisse.',
        CheckInOutcome.expired =>
          'La periode de validite est terminee. Renouvellement requis.',
        CheckInOutcome.noSessionsLeft =>
          'Toutes les seances du carnet ont ete consommees.',
        CheckInOutcome.frozen =>
          'L\'abonnement est suspendu. Reactivez-le a l\'accueil.',
        CheckInOutcome.inactiveMember =>
          'Ce compte adherent a ete desactive.',
        CheckInOutcome.unknownFace =>
          'Aucune correspondance. Essayez la carte QR ou la recherche manuelle.',
        CheckInOutcome.unknownCode =>
          'Ce code ne correspond a aucun adherent.',
        CheckInOutcome.error => 'Une erreur est survenue pendant le pointage.',
      };
}

/// Resultat complet d'un pointage, affiche en grand sur la borne d'accueil.
class CheckInResult {
  const CheckInResult({
    required this.outcome,
    this.member,
    this.subscription,
    this.method = CheckInMethod.manual,
    this.confidence,
    this.at,
  });

  const CheckInResult.failure(this.outcome, {this.member})
      : subscription = null,
        method = CheckInMethod.manual,
        confidence = null,
        at = null;

  final CheckInOutcome outcome;
  final Member? member;
  final Subscription? subscription;
  final CheckInMethod method;
  final double? confidence;
  final DateTime? at;

  bool get granted => outcome.isGranted;

  /// Reste a consommer, tel qu'affiche sur l'ecran de la borne.
  String get remaining => subscription?.remainingLabel ?? '—';

  int get daysLeft => subscription?.planType == PlanType.duration
      ? (subscription?.daysLeft ?? 0)
      : 0;
}
