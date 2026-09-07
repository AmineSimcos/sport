import '../../core/values/app_constants.dart';
import 'member.dart';
import 'subscription.dart';

/// Agregat « membre + abonnement courant » utilise par les listes et l'accueil.
class MemberView {
  const MemberView({
    required this.member,
    this.subscription,
    this.lastCheckIn,
    this.totalCheckIns = 0,
    this.totalSpent = 0,
  });

  final Member member;

  /// Abonnement le plus pertinent : actif s'il en existe un, sinon le dernier.
  final Subscription? subscription;
  final DateTime? lastCheckIn;
  final int totalCheckIns;
  final double totalSpent;

  bool get hasActiveSubscription => subscription?.isUsable ?? false;

  /// Jours restants ; 0 pour un carnet de seances.
  int get daysLeft => subscription?.planType == PlanType.duration
      ? (subscription?.daysLeft ?? 0)
      : 0;

  int get sessionsLeft => subscription?.sessionsLeft ?? 0;

  double get balance => subscription?.balance ?? 0;

  /// Statut synthetique affiche sous forme de pastille.
  MemberStatus get status {
    final Member m = member;
    if (!m.isActive) return MemberStatus.inactive;
    final Subscription? s = subscription;
    if (s == null) return MemberStatus.none;
    if (s.status == SubscriptionStatus.frozen) return MemberStatus.frozen;
    if (!s.isUsable) return MemberStatus.expired;
    if (s.planType == PlanType.sessions) {
      return s.sessionsLeft <= 2 ? MemberStatus.expiringSoon : MemberStatus.active;
    }
    return s.daysLeft <= 7 ? MemberStatus.expiringSoon : MemberStatus.active;
  }
}

enum MemberStatus {
  active,
  expiringSoon,
  expired,
  frozen,
  none,
  inactive;

  String get label => switch (this) {
        MemberStatus.active => 'Actif',
        MemberStatus.expiringSoon => 'Bientot expire',
        MemberStatus.expired => 'Expire',
        MemberStatus.frozen => 'Gele',
        MemberStatus.none => 'Sans abonnement',
        MemberStatus.inactive => 'Desactive',
      };
}
