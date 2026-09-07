/// Constantes globales, clefs de reglages et enumerations metier partagees.
class AppConstants {
  AppConstants._();

  static const String appName = 'IronCore';
  static const String appTagline = 'Gestion de salle de sport & arts martiaux';
  static const String dbFileName = 'ironcore.db';
  static const int dbVersion = 1;

  /// Repertoire (relatif au dossier de donnees) ou sont stockees les photos.
  static const String photosDir = 'photos';
  static const String backupsDir = 'backups';

  // Clefs de la table settings ------------------------------------------
  static const String kGymName = 'gym_name';
  static const String kGymPhone = 'gym_phone';
  static const String kGymAddress = 'gym_address';
  static const String kCurrency = 'currency';
  static const String kThemeMode = 'theme_mode';
  static const String kFaceThreshold = 'face_threshold';
  static const String kFaceEngineUrl = 'face_engine_url';
  static const String kExpiryAlertDays = 'expiry_alert_days';
  static const String kTvaRate = 'tva_rate';
  static const String kReceiptFooter = 'receipt_footer';
  static const String kCheckInCooldown = 'checkin_cooldown_minutes';
  static const String kCameraDevice = 'camera_device';
  static const String kCameraPluginBroken = 'camera_plugin_broken';
  static const String kCameraAuto = 'camera_auto';

  /// Disciplines proposees par defaut lors de la creation d'un membre.
  static const List<String> disciplines = <String>[
    'Musculation',
    'Fitness / Cardio',
    'CrossFit',
    'Boxe anglaise',
    'Kickboxing',
    'Muay Thai',
    'MMA',
    'Judo',
    'Karate',
    'Taekwondo',
    'Jiu-jitsu bresilien',
    'Lutte',
    'Yoga / Pilates',
  ];

  /// Categories du point de vente.
  static const List<String> productCategories = <String>[
    'Boissons',
    'Complements',
    'Snacks',
    'Vetements',
    'Accessoires',
    'Divers',
  ];

  static const List<String> expenseCategories = <String>[
    'Loyer',
    'Salaires',
    'Electricite / Eau',
    'Materiel',
    'Achat stock',
    'Entretien',
    'Marketing',
    'Autre',
  ];
}

/// Type d'abonnement vendu par la salle.
enum PlanType {
  /// Forfait a duree fixe (mensuel, trimestriel, annuel...).
  duration,

  /// Carnet de seances (paiement a la seance).
  sessions,

  /// Acces a la journee.
  dayPass;

  String get label => switch (this) {
        PlanType.duration => 'Duree (abonnement)',
        PlanType.sessions => 'Carnet de seances',
        PlanType.dayPass => 'Seance / journee',
      };

  static PlanType fromName(String? v) => PlanType.values.firstWhere(
        (PlanType e) => e.name == v,
        orElse: () => PlanType.duration,
      );
}

/// Etat d'un abonnement souscrit.
enum SubscriptionStatus {
  active,
  expired,
  frozen,
  cancelled;

  String get label => switch (this) {
        SubscriptionStatus.active => 'Actif',
        SubscriptionStatus.expired => 'Expire',
        SubscriptionStatus.frozen => 'Gele',
        SubscriptionStatus.cancelled => 'Annule',
      };

  static SubscriptionStatus fromName(String? v) =>
      SubscriptionStatus.values.firstWhere(
        (SubscriptionStatus e) => e.name == v,
        orElse: () => SubscriptionStatus.active,
      );
}

/// Moyen par lequel le pointage a ete effectue.
enum CheckInMethod {
  face,
  qr,
  manual;

  String get label => switch (this) {
        CheckInMethod.face => 'Face ID',
        CheckInMethod.qr => 'QR / Carte',
        CheckInMethod.manual => 'Manuel',
      };

  static CheckInMethod fromName(String? v) => CheckInMethod.values.firstWhere(
        (CheckInMethod e) => e.name == v,
        orElse: () => CheckInMethod.manual,
      );
}

/// Moyen de paiement.
enum PaymentMethod {
  cash,
  card,
  transfer,
  cheque;

  String get label => switch (this) {
        PaymentMethod.cash => 'Especes',
        PaymentMethod.card => 'Carte bancaire',
        PaymentMethod.transfer => 'Virement',
        PaymentMethod.cheque => 'Cheque',
      };

  static PaymentMethod fromName(String? v) => PaymentMethod.values.firstWhere(
        (PaymentMethod e) => e.name == v,
        orElse: () => PaymentMethod.cash,
      );
}

/// Origine d'un encaissement.
enum PaymentKind {
  subscription,
  pos,
  other;

  String get label => switch (this) {
        PaymentKind.subscription => 'Abonnement',
        PaymentKind.pos => 'Boutique',
        PaymentKind.other => 'Autre',
      };

  static PaymentKind fromName(String? v) => PaymentKind.values.firstWhere(
        (PaymentKind e) => e.name == v,
        orElse: () => PaymentKind.other,
      );
}

/// Role d'un compte utilisateur du logiciel.
enum StaffRole {
  admin,
  manager,
  reception,
  coach;

  String get label => switch (this) {
        StaffRole.admin => 'Administrateur',
        StaffRole.manager => 'Gerant',
        StaffRole.reception => 'Accueil',
        StaffRole.coach => 'Coach',
      };

  /// Acces aux ecrans sensibles (statistiques financieres, reglages).
  bool get canManage => this == StaffRole.admin || this == StaffRole.manager;

  static StaffRole fromName(String? v) => StaffRole.values.firstWhere(
        (StaffRole e) => e.name == v,
        orElse: () => StaffRole.reception,
      );
}
