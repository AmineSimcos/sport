import 'package:flutter_test/flutter_test.dart';
import 'package:ironcore_gym/app/core/utils/extensions.dart';
import 'package:ironcore_gym/app/core/values/app_constants.dart';
import 'package:ironcore_gym/app/data/models/plan.dart';
import 'package:ironcore_gym/app/data/repositories/subscription_repository.dart';

void main() {
  group('Regles de duree des abonnements', () {
    final DateTime start = DateTime(2026, 3, 10);

    test('un forfait a duree fixe la date de fin', () {
      final Plan plan = Plan(
        name: 'Mensuel',
        type: PlanType.duration,
        price: 300,
        durationDays: 30,
      );
      final sub = SubscriptionRepository.build(
        memberId: 1,
        plan: plan,
        start: start,
      );
      expect(sub.endDate!.startOfDay, DateTime(2026, 4, 9));
      expect(sub.sessionsTotal, 0);
    });

    test('un carnet compte des seances et n\'expire pas', () {
      final Plan plan = Plan(
        name: 'Carnet 10',
        type: PlanType.sessions,
        price: 250,
        sessionsCount: 10,
      );
      final sub = SubscriptionRepository.build(
        memberId: 1,
        plan: plan,
        start: start,
      );
      expect(sub.endDate, isNull);
      expect(sub.sessionsTotal, 10);
      expect(sub.sessionsLeft, 10);
    });

    test('le solde restant suit le montant encaisse', () {
      final Plan plan = Plan(
        name: 'Mensuel',
        type: PlanType.duration,
        price: 300,
        durationDays: 30,
      );
      final sub = SubscriptionRepository.build(
        memberId: 1,
        plan: plan,
        start: start,
      ).copyWith(amountPaid: 200);
      expect(sub.balance, 100);
      expect(sub.isFullyPaid, isFalse);
    });
  });

  group('Recherche insensible aux accents', () {
    test('normalise les accents et la casse', () {
      expect('Amine BÉNALI'.searchable, 'amine benali');
    });
  });

  group('Constantes metier', () {
    test('les enums se relisent depuis leur nom', () {
      expect(PlanType.fromName('sessions'), PlanType.sessions);
      expect(PaymentMethod.fromName('card'), PaymentMethod.card);
      expect(StaffRole.fromName('admin').canManage, isTrue);
      expect(StaffRole.fromName('reception').canManage, isFalse);
    });
  });
}
