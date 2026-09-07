import 'dart:math';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/utils/extensions.dart';
import '../../core/values/app_constants.dart';
import '../providers/database_provider.dart';

/// Remplit la base au premier lancement : formules et catalogue par defaut,
/// puis un jeu de donnees de demonstration pour que les ecrans de
/// statistiques soient exploitables des l'installation.
class SeedService {
  Database get _db => DatabaseProvider.to.db;

  /// Cree le catalogue de base s'il est vide, puis, si la salle n'a encore
  /// aucun adherent, genere une annee d'historique fictif.
  Future<void> ensureSeeded() async {
    if (await _isEmpty('plans')) await seedPlans();
    if (await _isEmpty('products')) await seedProducts();
    if (await _isEmpty('members')) await seedDemoData();
  }

  Future<bool> _isEmpty(String table) async {
    final List<Map<String, Object?>> r =
        await _db.rawQuery('SELECT COUNT(*) AS c FROM $table');
    return (r.first['c'] as num? ?? 0) == 0;
  }

  // ── Catalogue par defaut ──────────────────────────────────────────────

  Future<void> seedPlans() async {
    final String now = DateTime.now().toIso8601String();
    final List<List<Object?>> rows = <List<Object?>>[
      // nom, type, prix, jours, seances, discipline, description, couleur
      <Object?>['Mensuel Musculation', 'duration', 300, 30, 0, 'Musculation',
          'Acces libre a la salle de musculation', 0xFFFF5A1F],
      <Object?>['Mensuel Illimite', 'duration', 450, 30, 0, null,
          'Toutes disciplines, acces illimite', 0xFF9B5CFF],
      <Object?>['Trimestriel', 'duration', 800, 90, 0, null,
          '3 mois, toutes disciplines', 0xFF4C8DFF],
      <Object?>['Annuel', 'duration', 2800, 365, 0, null,
          '12 mois, tarif le plus avantageux', 0xFF17C964],
      <Object?>['Mensuel Arts martiaux', 'duration', 350, 30, 0, 'MMA',
          'Cours encadres, 3 seances / semaine', 0xFFF3465B],
      <Object?>['Carnet 10 seances', 'sessions', 250, 0, 10, null,
          'A consommer sans limite de duree', 0xFF00C2B2],
      <Object?>['Carnet 20 seances', 'sessions', 450, 0, 20, null,
          'Ideal pour les rythmes irreguliers', 0xFFF5A524],
      <Object?>['Seance unique', 'dayPass', 40, 0, 1, null,
          'Acces a la journee', 0xFF8C9BAD],
    ];

    final Batch b = _db.batch();
    for (final List<Object?> r in rows) {
      b.insert('plans', <String, Object?>{
        'name': r[0],
        'type': r[1],
        'price': r[2],
        'duration_days': r[3],
        'sessions_count': r[4],
        'discipline': r[5],
        'description': r[6],
        'color_value': r[7],
        'is_active': 1,
        'created_at': now,
      });
    }
    await b.commit(noResult: true);
  }

  Future<void> seedProducts() async {
    final String now = DateTime.now().toIso8601String();
    final List<List<Object?>> rows = <List<Object?>>[
      // nom, categorie, prix, cout, stock, minStock, unite, couleur
      <Object?>['Eau minerale 50 cl', 'Boissons', 5, 2.5, 120, 24, 'bouteille', 0xFF4C8DFF],
      <Object?>['Eau minerale 1,5 L', 'Boissons', 8, 4, 60, 12, 'bouteille', 0xFF4C8DFF],
      <Object?>['Boisson energetique', 'Boissons', 15, 8, 48, 12, 'canette', 0xFFF5A524],
      <Object?>['Boisson isotonique', 'Boissons', 12, 6.5, 36, 12, 'bouteille', 0xFF00C2B2],
      <Object?>['Cafe', 'Boissons', 7, 2, 0, 0, 'tasse', 0xFF8C9BAD],
      <Object?>['Whey 1 kg (vanille)', 'Complements', 380, 260, 14, 4, 'pot', 0xFF9B5CFF],
      <Object?>['Whey 1 kg (chocolat)', 'Complements', 380, 260, 11, 4, 'pot', 0xFF9B5CFF],
      <Object?>['Dose de whey (30 g)', 'Complements', 20, 9, 200, 40, 'dose', 0xFF9B5CFF],
      <Object?>['Creatine 300 g', 'Complements', 220, 150, 8, 3, 'pot', 0xFF7A3DF0],
      <Object?>['BCAA 250 g', 'Complements', 190, 130, 6, 3, 'pot', 0xFF7A3DF0],
      <Object?>['Gainer 3 kg', 'Complements', 450, 320, 5, 2, 'sac', 0xFF6A2FD0],
      <Object?>['Barre proteinee', 'Snacks', 25, 14, 90, 20, 'piece', 0xFF17C964],
      <Object?>['Barre energetique', 'Snacks', 18, 9, 70, 20, 'piece', 0xFF17C964],
      <Object?>['Oeufs durs (x3)', 'Snacks', 15, 7, 40, 12, 'portion', 0xFFF5A524],
      <Object?>['Blanc de poulet grille', 'Snacks', 45, 28, 15, 5, 'portion', 0xFFFF8FA3],
      <Object?>['Amandes 50 g', 'Snacks', 20, 11, 35, 10, 'sachet', 0xFFB07BFF],
      <Object?>['T-shirt IronCore', 'Vetements', 150, 80, 30, 8, 'piece', 0xFFFF5A1F],
      <Object?>['Debardeur', 'Vetements', 140, 75, 22, 8, 'piece', 0xFFFF5A1F],
      <Object?>['Short entrainement', 'Vetements', 180, 100, 18, 6, 'piece', 0xFFD9430E],
      <Object?>['Legging femme', 'Vetements', 210, 120, 14, 5, 'piece', 0xFFFF8FA3],
      <Object?>['Gants de musculation', 'Accessoires', 120, 60, 25, 8, 'paire', 0xFF25313F],
      <Object?>['Ceinture de force', 'Accessoires', 260, 150, 9, 3, 'piece', 0xFF25313F],
      <Object?>['Bandes de boxe', 'Accessoires', 70, 35, 40, 10, 'paire', 0xFFF3465B],
      <Object?>['Protege-dents', 'Accessoires', 90, 45, 20, 6, 'piece', 0xFFF3465B],
      <Object?>['Corde a sauter', 'Accessoires', 85, 40, 16, 5, 'piece', 0xFF00C2B2],
      <Object?>['Shaker 700 ml', 'Accessoires', 60, 28, 45, 12, 'piece', 0xFF4C8DFF],
      <Object?>['Serviette microfibre', 'Accessoires', 75, 38, 28, 8, 'piece', 0xFF6FA8FF],
    ];

    final Batch b = _db.batch();
    for (final List<Object?> r in rows) {
      b.insert('products', <String, Object?>{
        'name': r[0],
        'category': r[1],
        'price': r[2],
        'cost': r[3],
        'stock': r[4],
        'min_stock': r[5],
        'unit': r[6],
        'color_value': r[7],
        'is_active': 1,
        'track_stock': (r[4] as num) > 0 ? 1 : 0,
        'created_at': now,
      });
    }
    await b.commit(noResult: true);
  }

  // ── Donnees de demonstration ──────────────────────────────────────────

  static const List<String> _firstNamesM = <String>[
    'Youssef', 'Mehdi', 'Amine', 'Reda', 'Hamza', 'Anas', 'Ayoub', 'Ismail',
    'Karim', 'Bilal', 'Othmane', 'Zakaria', 'Nabil', 'Soufiane', 'Yassine',
    'Adam', 'Ilyas', 'Marwan', 'Tarik', 'Khalid',
  ];
  static const List<String> _firstNamesF = <String>[
    'Salma', 'Imane', 'Nada', 'Sara', 'Hiba', 'Meryem', 'Aya', 'Ghita',
    'Chaimae', 'Kenza', 'Lina', 'Rim', 'Douae', 'Wiam', 'Ines',
  ];
  static const List<String> _lastNames = <String>[
    'Benali', 'El Amrani', 'Bouzid', 'Kadiri', 'Naciri', 'Tahiri', 'Sabri',
    'Chraibi', 'Berrada', 'Lahlou', 'Bennis', 'Fassi', 'Alaoui', 'Idrissi',
    'Ouazzani', 'Sekkat', 'Zniber', 'Cherkaoui', 'Mansouri', 'Rachidi',
    'Belhaj', 'Haddad', 'Ziani', 'Moutawakil', 'Guerrouj',
  ];

  /// Genere ~140 adherents, leurs abonnements, 12 mois de pointages,
  /// de ventes et de depenses.
  Future<void> seedDemoData({int memberCount = 140}) async {
    final Random rnd = Random(20260831);
    final DateTime now = DateTime.now();
    final DateTime origin = DateTime(now.year, now.month - 11, 1);

    final List<Map<String, Object?>> plans = await _db.query('plans');
    final List<Map<String, Object?>> products = await _db.query('products');
    if (plans.isEmpty || products.isEmpty) return;

    await _db.transaction<void>((Transaction txn) async {
      final List<int> memberIds = <int>[];
      final List<DateTime> joinDates = <DateTime>[];

      for (int i = 0; i < memberCount; i++) {
        final bool female = rnd.nextInt(100) < 38;
        final String first = female
            ? _firstNamesF[rnd.nextInt(_firstNamesF.length)]
            : _firstNamesM[rnd.nextInt(_firstNamesM.length)];
        final String last = _lastNames[rnd.nextInt(_lastNames.length)];
        final DateTime joined = origin.add(
          Duration(days: rnd.nextInt(now.difference(origin).inDays)),
        );
        final int age = 16 + rnd.nextInt(40);
        final int id = await txn.insert('members', <String, Object?>{
          'code': 'IC-${(i + 1).toString().padLeft(6, '0')}',
          'first_name': first,
          'last_name': last,
          'phone': '06${(10000000 + rnd.nextInt(89999999))}',
          'email': null,
          'gender': female ? 'F' : 'H',
          'birth_date':
              DateTime(now.year - age, 1 + rnd.nextInt(12), 1 + rnd.nextInt(28))
                  .toIso8601String(),
          'discipline': AppConstants
              .disciplines[rnd.nextInt(AppConstants.disciplines.length)],
          'is_active': rnd.nextInt(100) < 94 ? 1 : 0,
          'created_at': joined.toIso8601String(),
        });
        memberIds.add(id);
        joinDates.add(joined);
      }

      // Abonnements successifs : chaque membre renouvelle tant que la date
      // de fin precede aujourd'hui, avec un taux d'attrition realiste.
      for (int i = 0; i < memberIds.length; i++) {
        DateTime cursor = joinDates[i];
        bool active = true;
        int guard = 0;
        while (active && cursor.isBefore(now) && guard++ < 20) {
          final Map<String, Object?> plan = plans[rnd.nextInt(plans.length)];
          final String type = plan['type'] as String;
          final double price = (plan['price'] as num).toDouble();
          final int days = plan['duration_days'] as int;
          final int sessions = plan['sessions_count'] as int;
          final DateTime? end = type == 'duration'
              ? cursor.add(Duration(days: days)).endOfDay
              : (type == 'dayPass' ? cursor.endOfDay : null);
          final double paid = rnd.nextInt(100) < 88 ? price : price * 0.5;

          final int subId = await txn.insert('subscriptions', <String, Object?>{
            'member_id': memberIds[i],
            'plan_id': plan['id'],
            'plan_name': plan['name'],
            'plan_type': type,
            'start_date': cursor.startOfDay.toIso8601String(),
            'end_date': end?.toIso8601String(),
            'sessions_total': type == 'sessions' ? sessions : (type == 'dayPass' ? 1 : 0),
            'sessions_used': 0,
            'price': price,
            'amount_paid': paid,
            'status': 'active',
            'created_at': cursor.toIso8601String(),
          });

          await txn.insert('payments', <String, Object?>{
            'member_id': memberIds[i],
            'subscription_id': subId,
            'amount': paid,
            'method': <String>['cash', 'cash', 'cash', 'card', 'transfer'][rnd.nextInt(5)],
            'kind': 'subscription',
            'label': plan['name'],
            'paid_at': cursor.toIso8601String(),
          });

          // Pointages pendant la periode couverte.
          final int span = type == 'duration' ? days : 30;
          final int visits = type == 'sessions'
              ? min(sessions, 2 + rnd.nextInt(sessions))
              : (span * (2 + rnd.nextInt(4)) ~/ 7);
          int used = 0;
          for (int v = 0; v < visits; v++) {
            final DateTime day = cursor.add(Duration(days: rnd.nextInt(max(span, 1))));
            if (day.isAfter(now)) continue;
            final int hour = <int>[7, 8, 9, 10, 12, 17, 18, 18, 19, 19, 20, 21][rnd.nextInt(12)];
            await txn.insert('attendances', <String, Object?>{
              'member_id': memberIds[i],
              'subscription_id': subId,
              'check_in_at': DateTime(day.year, day.month, day.day, hour,
                      rnd.nextInt(60))
                  .toIso8601String(),
              'method': <String>['face', 'face', 'qr', 'qr', 'manual'][rnd.nextInt(5)],
              'confidence': null,
            });
            used++;
          }
          if (type != 'duration') {
            await txn.rawUpdate(
              'UPDATE subscriptions SET sessions_used = ? WHERE id = ?',
              <Object?>[min(used, type == 'dayPass' ? 1 : sessions), subId],
            );
          }

          cursor = (end ?? cursor.add(const Duration(days: 30)))
              .add(Duration(days: rnd.nextInt(6)));
          if (rnd.nextInt(100) < 22) active = false; // attrition
        }
      }

      // Ventes boutique : entre 3 et 14 tickets par jour ouvre.
      final int totalDays = now.difference(origin).inDays;
      for (int d = 0; d < totalDays; d++) {
        final DateTime day = origin.add(Duration(days: d));
        if (day.weekday == DateTime.sunday && rnd.nextBool()) continue;
        final int tickets = 3 + rnd.nextInt(12);
        for (int t = 0; t < tickets; t++) {
          final int lines = 1 + rnd.nextInt(3);
          double subtotal = 0;
          final List<Map<String, Object?>> items = <Map<String, Object?>>[];
          for (int l = 0; l < lines; l++) {
            final Map<String, Object?> p = products[rnd.nextInt(products.length)];
            final double qty = 1 + rnd.nextInt(2).toDouble();
            final double price = (p['price'] as num).toDouble();
            subtotal += qty * price;
            items.add(<String, Object?>{
              'product_id': p['id'],
              'name': p['name'],
              'quantity': qty,
              'unit_price': price,
              'unit_cost': (p['cost'] as num).toDouble(),
            });
          }
          final DateTime at = DateTime(day.year, day.month, day.day,
              9 + rnd.nextInt(12), rnd.nextInt(60));
          if (at.isAfter(now)) continue;
          final bool toMember = rnd.nextInt(100) < 65;
          final String method =
              <String>['cash', 'cash', 'cash', 'card'][rnd.nextInt(4)];
          final int saleId = await txn.insert('sales', <String, Object?>{
            'code': 'T-${day.year}${day.month.toString().padLeft(2, '0')}'
                '${day.day.toString().padLeft(2, '0')}-${(t + 1).toString().padLeft(4, '0')}',
            'member_id': toMember ? memberIds[rnd.nextInt(memberIds.length)] : null,
            'subtotal': subtotal,
            'discount': 0,
            'total': subtotal,
            'paid': subtotal,
            'method': method,
            'created_at': at.toIso8601String(),
          });
          for (final Map<String, Object?> it in items) {
            await txn.insert('sale_items', <String, Object?>{
              ...it,
              'sale_id': saleId,
            });
          }
          await txn.insert('payments', <String, Object?>{
            'sale_id': saleId,
            'amount': subtotal,
            'method': method,
            'kind': 'pos',
            'label': 'Ticket boutique',
            'paid_at': at.toIso8601String(),
          });
        }
      }

      // Depenses mensuelles recurrentes.
      for (int m = 0; m < 12; m++) {
        final DateTime month = DateTime(origin.year, origin.month + m, 3);
        if (month.isAfter(now)) break;
        const List<List<Object>> fixed = <List<Object>>[
          <Object>['Loyer du local', 'Loyer', 7000],
          <Object>['Salaires coachs', 'Salaires', 12000],
          <Object>['Electricite et eau', 'Electricite / Eau', 1800],
          <Object>['Entretien materiel', 'Entretien', 900],
        ];
        for (final List<Object> e in fixed) {
          await txn.insert('expenses', <String, Object?>{
            'label': e[0],
            'category': e[1],
            'amount': (e[2] as int) * (0.9 + rnd.nextDouble() * 0.25),
            'spent_at': month.toIso8601String(),
          });
        }
        if (rnd.nextBool()) {
          await txn.insert('expenses', <String, Object?>{
            'label': 'Reassort boutique',
            'category': 'Achat stock',
            'amount': 3000 + rnd.nextInt(4000).toDouble(),
            'spent_at': month.add(Duration(days: rnd.nextInt(20))).toIso8601String(),
          });
        }
      }
    });
  }

  /// Supprime toutes les donnees transactionnelles (utile pour repartir
  /// d'une base propre apres une demonstration).
  Future<void> wipeTransactionalData() async {
    await _db.transaction<void>((Transaction txn) async {
      for (final String t in <String>[
        'attendances',
        'sale_items',
        'sales',
        'payments',
        'expenses',
        'subscriptions',
        'stock_moves',
        'members',
      ]) {
        await txn.delete(t);
      }
    });
  }
}
