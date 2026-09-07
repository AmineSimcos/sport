import 'dart:io';

import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/values/app_constants.dart';

/// Acces unique a la base SQLite locale.
///
/// L'application est mono-poste : la base vit dans le dossier de donnees de
/// l'utilisateur, a cote des photos des membres et des sauvegardes.
class DatabaseProvider extends GetxService {
  static DatabaseProvider get to => Get.find<DatabaseProvider>();

  late final Database db;
  late final String dataDir;

  String get photosPath => p.join(dataDir, AppConstants.photosDir);
  String get backupsPath => p.join(dataDir, AppConstants.backupsDir);
  String get dbPath => p.join(dataDir, AppConstants.dbFileName);

  /// [dataDirOverride] permet aux tests d'ouvrir une base jetable sans
  /// dependre du plugin path_provider.
  Future<DatabaseProvider> init({String? dataDirOverride}) async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    dataDir =
        dataDirOverride ??
        p.join((await getApplicationSupportDirectory()).path, 'IronCore');
    for (final String dir in <String>[dataDir, photosPath, backupsPath]) {
      final Directory d = Directory(dir);
      if (!d.existsSync()) d.createSync(recursive: true);
    }

    db = await databaseFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: AppConstants.dbVersion,
        onConfigure: (Database d) async {
          await d.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (Database d, int v) async {
          await _createSchema(d);
          await _seed(d);
        },
        onUpgrade: (Database d, int from, int to) async {
          // Point d'extension pour les futures migrations de schema.
        },
      ),
    );
    return this;
  }

  Future<void> _createSchema(Database d) async {
    final Batch b = d.batch();

    b.execute('''
      CREATE TABLE settings (
        key   TEXT PRIMARY KEY,
        value TEXT
      )''');

    b.execute('''
      CREATE TABLE staff (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        name          TEXT NOT NULL,
        username      TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        role          TEXT NOT NULL DEFAULT 'reception',
        phone         TEXT,
        is_active     INTEGER NOT NULL DEFAULT 1,
        created_at    TEXT NOT NULL
      )''');

    b.execute('''
      CREATE TABLE members (
        id                INTEGER PRIMARY KEY AUTOINCREMENT,
        code              TEXT NOT NULL UNIQUE,
        first_name        TEXT NOT NULL,
        last_name         TEXT NOT NULL,
        phone             TEXT,
        email             TEXT,
        gender            TEXT NOT NULL DEFAULT 'H',
        birth_date        TEXT,
        address           TEXT,
        discipline        TEXT,
        photo_path        TEXT,
        face_embedding    TEXT,
        emergency_contact TEXT,
        notes             TEXT,
        is_active         INTEGER NOT NULL DEFAULT 1,
        created_at        TEXT NOT NULL
      )''');
    b.execute(
      'CREATE INDEX idx_members_name ON members(last_name, first_name)',
    );

    b.execute('''
      CREATE TABLE plans (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        name           TEXT NOT NULL,
        type           TEXT NOT NULL,
        price          REAL NOT NULL,
        duration_days  INTEGER NOT NULL DEFAULT 0,
        sessions_count INTEGER NOT NULL DEFAULT 0,
        discipline     TEXT,
        description    TEXT,
        color_value    INTEGER NOT NULL DEFAULT 4294924831,
        is_active      INTEGER NOT NULL DEFAULT 1,
        created_at     TEXT NOT NULL
      )''');

    b.execute('''
      CREATE TABLE subscriptions (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        member_id      INTEGER NOT NULL REFERENCES members(id) ON DELETE CASCADE,
        plan_id        INTEGER REFERENCES plans(id) ON DELETE SET NULL,
        plan_name      TEXT NOT NULL,
        plan_type      TEXT NOT NULL,
        start_date     TEXT NOT NULL,
        end_date       TEXT,
        sessions_total INTEGER NOT NULL DEFAULT 0,
        sessions_used  INTEGER NOT NULL DEFAULT 0,
        price          REAL NOT NULL DEFAULT 0,
        amount_paid    REAL NOT NULL DEFAULT 0,
        status         TEXT NOT NULL DEFAULT 'active',
        note           TEXT,
        frozen_days    INTEGER NOT NULL DEFAULT 0,
        created_at     TEXT NOT NULL
      )''');
    b.execute('CREATE INDEX idx_subs_member ON subscriptions(member_id)');
    b.execute(
      'CREATE INDEX idx_subs_status ON subscriptions(status, end_date)',
    );

    b.execute('''
      CREATE TABLE attendances (
        id              INTEGER PRIMARY KEY AUTOINCREMENT,
        member_id       INTEGER NOT NULL REFERENCES members(id) ON DELETE CASCADE,
        subscription_id INTEGER REFERENCES subscriptions(id) ON DELETE SET NULL,
        check_in_at     TEXT NOT NULL,
        method          TEXT NOT NULL DEFAULT 'manual',
        confidence      REAL,
        note            TEXT
      )''');
    b.execute('CREATE INDEX idx_att_date ON attendances(check_in_at)');
    b.execute('CREATE INDEX idx_att_member ON attendances(member_id)');

    b.execute('''
      CREATE TABLE products (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        name        TEXT NOT NULL,
        category    TEXT NOT NULL,
        price       REAL NOT NULL DEFAULT 0,
        cost        REAL NOT NULL DEFAULT 0,
        stock       REAL NOT NULL DEFAULT 0,
        min_stock   REAL NOT NULL DEFAULT 0,
        unit        TEXT NOT NULL DEFAULT 'piece',
        barcode     TEXT,
        image_path  TEXT,
        color_value INTEGER NOT NULL DEFAULT 4283207167,
        is_active   INTEGER NOT NULL DEFAULT 1,
        track_stock INTEGER NOT NULL DEFAULT 1,
        created_at  TEXT NOT NULL
      )''');

    b.execute('''
      CREATE TABLE stock_moves (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL REFERENCES products(id) ON DELETE CASCADE,
        quantity   REAL NOT NULL,
        reason     TEXT NOT NULL,
        note       TEXT,
        created_at TEXT NOT NULL
      )''');

    b.execute('''
      CREATE TABLE sales (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        code       TEXT NOT NULL,
        member_id  INTEGER REFERENCES members(id) ON DELETE SET NULL,
        subtotal   REAL NOT NULL DEFAULT 0,
        discount   REAL NOT NULL DEFAULT 0,
        total      REAL NOT NULL DEFAULT 0,
        paid       REAL NOT NULL DEFAULT 0,
        method     TEXT NOT NULL DEFAULT 'cash',
        staff_id   INTEGER REFERENCES staff(id) ON DELETE SET NULL,
        note       TEXT,
        created_at TEXT NOT NULL
      )''');
    b.execute('CREATE INDEX idx_sales_date ON sales(created_at)');

    b.execute('''
      CREATE TABLE sale_items (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id    INTEGER NOT NULL REFERENCES sales(id) ON DELETE CASCADE,
        product_id INTEGER NOT NULL,
        name       TEXT NOT NULL,
        quantity   REAL NOT NULL,
        unit_price REAL NOT NULL,
        unit_cost  REAL NOT NULL DEFAULT 0
      )''');

    b.execute('''
      CREATE TABLE payments (
        id              INTEGER PRIMARY KEY AUTOINCREMENT,
        member_id       INTEGER REFERENCES members(id) ON DELETE SET NULL,
        subscription_id INTEGER REFERENCES subscriptions(id) ON DELETE SET NULL,
        sale_id         INTEGER REFERENCES sales(id) ON DELETE CASCADE,
        amount          REAL NOT NULL,
        method          TEXT NOT NULL DEFAULT 'cash',
        kind            TEXT NOT NULL DEFAULT 'other',
        label           TEXT,
        staff_id        INTEGER,
        paid_at         TEXT NOT NULL
      )''');
    b.execute('CREATE INDEX idx_pay_date ON payments(paid_at)');

    b.execute('''
      CREATE TABLE expenses (
        id       INTEGER PRIMARY KEY AUTOINCREMENT,
        label    TEXT NOT NULL,
        category TEXT NOT NULL,
        amount   REAL NOT NULL,
        note     TEXT,
        spent_at TEXT NOT NULL
      )''');

    await b.commit(noResult: true);
  }

  Future<void> _seed(Database d) async {
    final String now = DateTime.now().toIso8601String();
    final Batch b = d.batch();

    const Map<String, String> defaults = <String, String>{
      AppConstants.kGymName: 'IronCore Gym',
      AppConstants.kGymPhone: '',
      AppConstants.kGymAddress: '',
      AppConstants.kCurrency: 'DA',
      AppConstants.kThemeMode: 'dark',
      AppConstants.kFaceThreshold: '0.62',
      AppConstants.kFaceEngineUrl: 'http://127.0.0.1:8777',
      AppConstants.kExpiryAlertDays: '7',
      AppConstants.kTvaRate: '0',
      AppConstants.kReceiptFooter: 'Merci et bon entrainement !',
      AppConstants.kCheckInCooldown: '120',
    };
    defaults.forEach((String k, String v) {
      b.insert('settings', <String, Object?>{'key': k, 'value': v});
    });

    // Compte administrateur par defaut : admin / admin (a changer au 1er lancement).
    b.insert('staff', <String, Object?>{
      'name': 'Administrateur',
      'username': 'admin',
      // sha256('admin')
      'password_hash':
          '8c6976e5b5410415bde908bd4dee15dfb167a9c873fc4bb8a81f6f2ab448a918',
      'role': 'admin',
      'is_active': 1,
      'created_at': now,
    });

    await b.commit(noResult: true);
  }

  Future<void> close() async => db.close();
}
