import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/utils/extensions.dart';
import '../../core/values/app_constants.dart';
import '../models/payment.dart';
import '../models/plan.dart';
import '../models/subscription.dart';
import '../providers/database_provider.dart';

/// Vente, renouvellement et suivi des abonnements.
class SubscriptionRepository {
  Database get _db => DatabaseProvider.to.db;

  Future<List<Subscription>> forMember(int memberId) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'subscriptions',
      where: 'member_id = ?',
      whereArgs: <Object?>[memberId],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(Subscription.fromMap).toList();
  }

  Future<Subscription?> byId(int id) async {
    final List<Map<String, Object?>> rows = await _db.query('subscriptions',
        where: 'id = ?', whereArgs: <Object?>[id], limit: 1);
    return rows.isEmpty ? null : Subscription.fromMap(rows.first);
  }

  /// Abonnement encore utilisable le plus recent d'un membre.
  Future<Subscription?> activeFor(int memberId) async {
    final List<Subscription> subs = await forMember(memberId);
    for (final Subscription s in subs) {
      if (s.isUsable) return s;
    }
    return null;
  }

  Future<List<Subscription>> all() async {
    final List<Map<String, Object?>> rows =
        await _db.query('subscriptions', orderBy: 'created_at DESC');
    return rows.map(Subscription.fromMap).toList();
  }

  /// Abonnements a duree arrivant a echeance dans [days] jours.
  Future<List<Map<String, Object?>>> expiringSoon(int days) async {
    final DateTime now = DateTime.now().startOfDay;
    final DateTime limit = now.add(Duration(days: days)).endOfDay;
    return _db.rawQuery('''
      SELECT s.*, m.first_name, m.last_name, m.code, m.phone, m.photo_path
      FROM subscriptions s
      JOIN members m ON m.id = s.member_id
      WHERE s.status = 'active' AND s.plan_type = 'duration'
        AND s.end_date IS NOT NULL
        AND s.end_date >= ? AND s.end_date <= ?
      ORDER BY s.end_date ASC
    ''', <Object?>[now.toIso8601String(), limit.toIso8601String()]);
  }

  /// Abonnements a duree deja depasses mais toujours marques actifs.
  Future<List<Map<String, Object?>>> expired() async {
    final DateTime now = DateTime.now().startOfDay;
    return _db.rawQuery('''
      SELECT s.*, m.first_name, m.last_name, m.code, m.phone, m.photo_path
      FROM subscriptions s
      JOIN members m ON m.id = s.member_id
      WHERE s.status = 'active' AND s.plan_type = 'duration'
        AND s.end_date IS NOT NULL AND s.end_date < ?
      ORDER BY s.end_date DESC
    ''', <Object?>[now.toIso8601String()]);
  }

  /// Abonnements dont le solde n'est pas entierement regle.
  Future<List<Map<String, Object?>>> unpaid() async {
    return _db.rawQuery('''
      SELECT s.*, m.first_name, m.last_name, m.code, m.phone
      FROM subscriptions s
      JOIN members m ON m.id = s.member_id
      WHERE s.status != 'cancelled' AND s.amount_paid < s.price - 0.009
      ORDER BY s.created_at DESC
    ''');
  }

  /// Construit un abonnement a partir d'une formule et d'une date de debut.
  static Subscription build({
    required int memberId,
    required Plan plan,
    required DateTime start,
    double? priceOverride,
  }) {
    final double price = priceOverride ?? plan.price;
    return Subscription(
      memberId: memberId,
      planId: plan.id,
      planName: plan.name,
      planType: plan.type,
      startDate: start.startOfDay,
      endDate: plan.type == PlanType.duration
          ? start.startOfDay.add(Duration(days: plan.durationDays)).endOfDay
          : (plan.type == PlanType.dayPass ? start.endOfDay : null),
      sessionsTotal: plan.type == PlanType.sessions
          ? plan.sessionsCount
          : (plan.type == PlanType.dayPass ? 1 : 0),
      price: price,
    );
  }

  /// Enregistre un abonnement et l'acompte associe dans une seule transaction.
  Future<int> create(
    Subscription sub, {
    double amountPaid = 0,
    PaymentMethod method = PaymentMethod.cash,
    int? staffId,
  }) async {
    return _db.transaction<int>((Transaction txn) async {
      final int id = await txn.insert(
        'subscriptions',
        sub.copyWith(amountPaid: amountPaid).toMap(),
      );
      if (amountPaid > 0) {
        await txn.insert(
          'payments',
          Payment(
            memberId: sub.memberId,
            subscriptionId: id,
            amount: amountPaid,
            method: method,
            kind: PaymentKind.subscription,
            label: sub.planName,
            staffId: staffId,
          ).toMap(),
        );
      }
      return id;
    });
  }

  /// Ajoute un reglement complementaire sur un abonnement existant.
  Future<void> addPayment(
    Subscription sub,
    double amount, {
    PaymentMethod method = PaymentMethod.cash,
    int? staffId,
  }) async {
    await _db.transaction<void>((Transaction txn) async {
      await txn.update(
        'subscriptions',
        <String, Object?>{'amount_paid': sub.amountPaid + amount},
        where: 'id = ?',
        whereArgs: <Object?>[sub.id],
      );
      await txn.insert(
        'payments',
        Payment(
          memberId: sub.memberId,
          subscriptionId: sub.id,
          amount: amount,
          method: method,
          kind: PaymentKind.subscription,
          label: 'Solde ${sub.planName}',
          staffId: staffId,
        ).toMap(),
      );
    });
  }

  Future<void> update(Subscription s) async {
    await _db.update('subscriptions', s.toMap(),
        where: 'id = ?', whereArgs: <Object?>[s.id]);
  }

  Future<void> setStatus(int id, SubscriptionStatus status) async {
    await _db.update('subscriptions', <String, Object?>{'status': status.name},
        where: 'id = ?', whereArgs: <Object?>[id]);
  }

  /// Gele un abonnement : la date de fin est repoussee du nombre de jours
  /// de suspension lors de la reprise.
  Future<void> freeze(Subscription s) async {
    await _db.update(
      'subscriptions',
      <String, Object?>{
        'status': SubscriptionStatus.frozen.name,
        'note': '${s.note ?? ''}\nGele le ${DateTime.now().toIso8601String()}'
            .trim(),
      },
      where: 'id = ?',
      whereArgs: <Object?>[s.id],
    );
  }

  Future<void> unfreeze(Subscription s, int frozenDays) async {
    await _db.update(
      'subscriptions',
      <String, Object?>{
        'status': SubscriptionStatus.active.name,
        'frozen_days': s.frozenDays + frozenDays,
        'end_date': s.endDate
            ?.add(Duration(days: frozenDays))
            .toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: <Object?>[s.id],
    );
  }

  Future<void> delete(int id) async {
    await _db.delete('subscriptions', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  /// Consomme une seance d'un carnet (appele par le pointage).
  Future<void> consumeSession(int subscriptionId, {Transaction? txn}) async {
    final DatabaseExecutor ex = txn ?? _db;
    await ex.rawUpdate(
      'UPDATE subscriptions SET sessions_used = sessions_used + 1 WHERE id = ?',
      <Object?>[subscriptionId],
    );
  }
}
