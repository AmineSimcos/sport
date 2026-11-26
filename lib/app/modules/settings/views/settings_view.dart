import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/utils/validators.dart';
import '../../../core/values/app_constants.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../data/models/staff.dart';
import '../../../data/providers/database_provider.dart';
import '../../../data/services/camera_service.dart';
import '../controllers/settings_controller.dart';

/// Reglages de la salle, Face ID, comptes et donnees.
class SettingsView extends GetView<SettingsController> {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const PageHeader(
            title: 'Reglages',
            subtitle:
                'Identite de la salle, reconnaissance faciale, comptes et donnees',
          ),
          const SizedBox(height: 18),
          Obx(
            () => Align(
              alignment: Alignment.centerLeft,
              child: SegmentedFilter<SettingsTab>(
                value: controller.tab.value,
                onChanged: controller.setTab,
                items: const <SettingsTab, String>{
                  SettingsTab.gym: 'Salle',
                  SettingsTab.faceId: 'Face ID & pointage',
                  SettingsTab.staff: 'Comptes',
                  SettingsTab.data: 'Donnees',
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Obx(
              () => switch (controller.tab.value as SettingsTab) {
                SettingsTab.gym => const _GymTab(),
                SettingsTab.faceId => const _FaceTab(),
                SettingsTab.staff => const _StaffTab(),
                SettingsTab.data => const _DataTab(),
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Salle ───────────────────────────────────────────────────────────────

class _GymTab extends StatefulWidget {
  const _GymTab();

  @override
  State<_GymTab> createState() => _GymTabState();
}

class _GymTabState extends State<_GymTab> {
  SettingsController get controller => Get.find<SettingsController>();

  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _currency;
  late final TextEditingController _footer;
  late final TextEditingController _alertDays;
  late final TextEditingController _cooldown;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: controller.settings.gymName);
    _phone = TextEditingController(text: controller.settings.gymPhone);
    _address = TextEditingController(text: controller.settings.gymAddress);
    _currency = TextEditingController(text: controller.settings.currency);
    _footer = TextEditingController(text: controller.settings.receiptFooter);
    _alertDays = TextEditingController(
      text: '${controller.settings.expiryAlertDays}',
    );
    _cooldown = TextEditingController(
      text: '${controller.settings.checkInCooldown}',
    );
  }

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _name,
      _phone,
      _address,
      _currency,
      _footer,
      _alertDays,
      _cooldown,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: <Widget>[
        SectionCard(
          title: 'Identite de la salle',
          subtitle:
              'Ces informations apparaissent sur les cartes et les tickets',
          icon: Icons.storefront_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              FieldRow(
                children: <Widget>[
                  Field(
                    label: 'NOM DE LA SALLE',
                    child: TextField(controller: _name),
                  ),
                  Field(
                    label: 'TELEPHONE',
                    child: TextField(controller: _phone),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Field(
                label: 'ADRESSE',
                child: TextField(controller: _address),
              ),
              const SizedBox(height: 14),
              FieldRow(
                children: <Widget>[
                  Field(
                    label: 'DEVISE',
                    hint: 'Symbole affiche apres les montants.',
                    child: TextField(controller: _currency),
                  ),
                  Field(
                    label: 'ALERTE D\'EXPIRATION (JOURS)',
                    hint: 'Delai avant echeance pour la liste de relance.',
                    child: TextField(
                      controller: _alertDays,
                      inputFormatters: integerInput,
                    ),
                  ),
                  Field(
                    label: 'ANTI-DOUBLON POINTAGE (MIN)',
                    hint: 'Duree avant qu\'un membre puisse repointer.',
                    child: TextField(
                      controller: _cooldown,
                      inputFormatters: integerInput,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Field(
                label: 'MESSAGE DE BAS DE TICKET',
                child: TextField(controller: _footer),
              ),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerRight,
                child: Obx(
                  () => FilledButton.icon(
                    onPressed: controller.saving.value
                        ? null
                        : () => controller.saveGym(
                            name: _name.text,
                            phone: _phone.text,
                            address: _address.text,
                            currency: _currency.text,
                            receiptFooter: _footer.text,
                            expiryAlertDays: V.toInt(_alertDays.text, 7),
                            cooldown: V.toInt(_cooldown.text, 120),
                          ),
                    icon: const Icon(Icons.save_rounded, size: 17),
                    label: const Text('Enregistrer'),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Apparence',
          subtitle: 'Theme de l\'interface',
          icon: Icons.palette_rounded,
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Le theme sombre est adapte aux ecrans d\'accueil, le theme '
                  'clair aux bureaux tres eclaires.',
                  style: context.texts.bodySmall,
                ),
              ),
              OutlinedButton.icon(
                onPressed: controller.settings.toggleTheme,
                icon: Icon(
                  context.palette.isDark
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                  size: 16,
                ),
                label: Text(
                  context.palette.isDark
                      ? 'Passer en clair'
                      : 'Passer en sombre',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Face ID ─────────────────────────────────────────────────────────────

class _FaceTab extends StatefulWidget {
  const _FaceTab();

  @override
  State<_FaceTab> createState() => _FaceTabState();
}

class _FaceTabState extends State<_FaceTab> {
  SettingsController get controller => Get.find<SettingsController>();

  late final TextEditingController _url = TextEditingController(
    text: controller.settings.faceEngineUrl,
  );
  late double _threshold = controller.settings.faceThreshold;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: <Widget>[
        Obx(
          () => Row(
            children: <Widget>[
              Expanded(
                child: StatCard(
                  label: 'Moteur de reconnaissance',
                  value: controller.engineOnline ? 'Connecte' : 'Mode demo',
                  icon: Icons.face_retouching_natural_rounded,
                  color: controller.engineOnline
                      ? AppColors.success
                      : AppColors.warning,
                  footnote: controller.engineOnline
                      ? 'Service local operationnel'
                      : 'Moteur integre, precision limitee',
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: StatCard(
                  label: 'Visages enroles',
                  value: '${controller.enrolledFaces}',
                  icon: Icons.groups_rounded,
                  color: AppColors.info,
                  footnote: 'Adherents pouvant entrer sans carte',
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: StatCard(
                  label: 'Seuil de similarite',
                  value: '${(_threshold * 100).toStringAsFixed(0)} %',
                  icon: Icons.tune_rounded,
                  color: AppColors.violet,
                  footnote: 'Plus haut = plus strict',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Webcam du poste',
          subtitle: 'Camera utilisee pour le pointage et l\'enrolement',
          icon: Icons.videocam_rounded,
          child: Obx(() {
            final List<CameraOption> devices = controller.cameraDevices;
            if (devices.isEmpty) {
              return Row(
                children: <Widget>[
                  const Icon(
                    Icons.videocam_off_rounded,
                    size: 17,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      controller.cameraError.value.isEmpty
                          ? 'Aucune webcam detectee. Le pointage par carte QR '
                                'fonctionne sans camera.'
                          : controller.cameraError.value,
                      style: context.texts.bodySmall,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: controller.probeCameras,
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Rechercher'),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: controller.rescanPlugin,
                    icon: const Icon(
                      Icons.settings_backup_restore_rounded,
                      size: 16,
                    ),
                    label: const Text('Retester le greffon Windows'),
                  ),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'Les portables exposent souvent une camera infrarouge '
                  '(Windows Hello) a cote de la vraie webcam. IronCore ecarte '
                  'l\'infrarouge automatiquement, mais vous pouvez imposer un '
                  'peripherique ici.',
                  style: context.texts.bodySmall,
                ),
                const SizedBox(height: 16),
                Field(
                  label: 'PERIPHERIQUE',
                  child: DropdownButtonFormField<String>(
                    initialValue:
                        devices.any(
                          (CameraOption d) =>
                              d.id == controller.activeCamera.value,
                        )
                        ? controller.activeCamera.value
                        : '',
                    isExpanded: true,
                    items: <DropdownMenuItem<String>>[
                      const DropdownMenuItem<String>(
                        value: '',
                        child: Text('Selection automatique'),
                      ),
                      ...devices.map(
                        (CameraOption d) => DropdownMenuItem<String>(
                          value: d.id,
                          child: Text(d.label, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                    onChanged: (String? id) {
                      if (id != null) controller.selectCamera(id);
                    },
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    OutlinedButton.icon(
                      onPressed: controller.probeCameras,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Reactualiser la liste'),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: controller.rescanPlugin,
                      icon: const Icon(
                        Icons.settings_backup_restore_rounded,
                        size: 16,
                      ),
                      label: const Text('Retester le greffon Windows'),
                    ),
                  ],
                ),
                if (controller.cameraError.value.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 16,
                        color: AppColors.danger,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          controller.cameraError.value,
                          style: context.texts.bodySmall?.copyWith(
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            );
          }),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Service de reconnaissance faciale',
          subtitle:
              'IronCore delegue le calcul des empreintes a un petit service local',
          icon: Icons.dns_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.palette.cardAlt,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: context.palette.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 17,
                      color: AppColors.info,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Le dossier tools/face_engine du projet contient un service '
                        'Python pret a l\'emploi (InsightFace). Lancez-le avant '
                        'd\'ouvrir la borne : la reconnaissance devient fiable. '
                        'Sans lui, l\'application bascule sur un moteur integre de '
                        'demonstration, suffisant pour tester le flux mais pas pour '
                        'une exploitation reelle.',
                        style: context.texts.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Field(
                label: 'ADRESSE DU SERVICE',
                child: TextField(
                  controller: _url,
                  decoration: const InputDecoration(
                    hintText: 'http://127.0.0.1:8777',
                    prefixIcon: Icon(Icons.link_rounded, size: 17),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text('SEUIL DE RECONNAISSANCE', style: context.texts.labelSmall),
              const SizedBox(height: 4),
              Text(
                'Un seuil eleve reduit les faux positifs mais oblige a mieux se '
                'placer devant la camera.',
                style: context.texts.bodySmall,
              ),
              Slider(
                value: _threshold,
                min: .3,
                max: .95,
                divisions: 65,
                label: _threshold.toStringAsFixed(2),
                activeColor: AppColors.primary,
                onChanged: (double v) => setState(() => _threshold = v),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: controller.testEngine,
                    icon: const Icon(Icons.wifi_tethering_rounded, size: 16),
                    label: const Text('Tester la connexion'),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: () => controller.saveFaceSettings(
                      url: _url.text,
                      threshold: _threshold,
                    ),
                    icon: const Icon(Icons.save_rounded, size: 17),
                    label: const Text('Enregistrer'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Comptes ─────────────────────────────────────────────────────────────

class _StaffTab extends GetView<SettingsController> {
  const _StaffTab();

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Comptes utilisateurs',
      subtitle: 'Qui peut ouvrir le logiciel et jusqu\'ou',
      icon: Icons.manage_accounts_rounded,
      height: double.infinity,
      actions: <Widget>[
        FilledButton.icon(
          onPressed: () => StaffForm.open(controller),
          icon: const Icon(Icons.person_add_rounded, size: 16),
          label: const Text('Nouveau compte'),
        ),
      ],
      child: Obx(
        () => ListView.separated(
          padding: EdgeInsets.zero,
          itemCount: controller.staff.length,
          separatorBuilder: (_, __) => Divider(
            height: 16,
            color: context.palette.border.withValues(alpha: .5),
          ),
          itemBuilder: (BuildContext context, int i) {
            final Staff s = controller.staff[i];
            return Row(
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    size: 18,
                    color: AppColors.info,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(s.name, style: context.texts.titleSmall),
                      Text('@${s.username}', style: context.texts.bodySmall),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: StatusPill(
                    label: s.role.label,
                    color: s.role.canManage
                        ? AppColors.primary
                        : AppColors.dTextMuted,
                    dense: true,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    s.isActive ? 'Actif' : 'Desactive',
                    style: context.texts.bodySmall?.copyWith(
                      color: s.isActive ? AppColors.success : AppColors.danger,
                    ),
                  ),
                ),
                IconAction(
                  icon: Icons.edit_outlined,
                  tooltip: 'Modifier',
                  onPressed: () => StaffForm.open(controller, existing: s),
                  size: 16,
                ),
                IconAction(
                  icon: s.isActive
                      ? Icons.block_rounded
                      : Icons.check_circle_outline_rounded,
                  tooltip: s.isActive ? 'Desactiver' : 'Activer',
                  onPressed: () => controller.toggleStaff(s),
                  size: 16,
                ),
                IconAction(
                  icon: Icons.delete_outline_rounded,
                  tooltip: 'Supprimer',
                  color: AppColors.danger,
                  onPressed: () => controller.deleteStaff(s),
                  size: 16,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Creation / modification d'un compte utilisateur.
class StaffForm extends StatefulWidget {
  const StaffForm({super.key, required this.controller, this.existing});

  final SettingsController controller;
  final Staff? existing;

  static Future<void> open(SettingsController c, {Staff? existing}) =>
      Ui.form<void>(StaffForm(controller: c, existing: existing), width: 480);

  @override
  State<StaffForm> createState() => _StaffFormState();
}

class _StaffFormState extends State<StaffForm> {
  late final TextEditingController _name;
  late final TextEditingController _username;
  late final TextEditingController _phone;
  final TextEditingController _password = TextEditingController();
  late StaffRole _role;

  @override
  void initState() {
    super.initState();
    final Staff? s = widget.existing;
    _name = TextEditingController(text: s?.name ?? '');
    _username = TextEditingController(text: s?.username ?? '');
    _phone = TextEditingController(text: s?.phone ?? '');
    _role = s?.role ?? StaffRole.reception;
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_name.text.trim().isEmpty || _username.text.trim().isEmpty) {
      Ui.warn('Le nom et l\'identifiant sont obligatoires.');
      return;
    }
    if (widget.existing == null && _password.text.length < 4) {
      Ui.warn('Choisissez un mot de passe d\'au moins 4 caracteres.');
      return;
    }
    final Staff s =
        (widget.existing ?? Staff(name: '', username: '', passwordHash: ''))
            .copyWith(
              name: _name.text.trim(),
              username: _username.text.trim(),
              phone: _phone.text.trim(),
              role: _role,
            );
    await widget.controller.saveStaff(s, password: _password.text);
    if (mounted) Get.back<void>();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DialogHeader(
            title: widget.existing == null
                ? 'Nouveau compte'
                : 'Modifier le compte',
            subtitle: 'Accueil, coach, gerant ou administrateur',
            icon: Icons.manage_accounts_rounded,
          ),
          const SizedBox(height: 22),
          FieldRow(
            children: <Widget>[
              Field(
                label: 'NOM COMPLET',
                child: TextField(controller: _name),
              ),
              Field(
                label: 'IDENTIFIANT',
                child: TextField(controller: _username),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FieldRow(
            children: <Widget>[
              Field(
                label: 'ROLE',
                child: DropdownButtonFormField<StaffRole>(
                  initialValue: _role,
                  isExpanded: true,
                  items: StaffRole.values
                      .map(
                        (StaffRole r) => DropdownMenuItem<StaffRole>(
                          value: r,
                          child: Text(r.label),
                        ),
                      )
                      .toList(),
                  onChanged: (StaffRole? r) =>
                      setState(() => _role = r ?? StaffRole.reception),
                ),
              ),
              Field(
                label: 'TELEPHONE',
                child: TextField(controller: _phone),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Field(
            label: widget.existing == null
                ? 'MOT DE PASSE'
                : 'NOUVEAU MOT DE PASSE',
            hint: widget.existing == null
                ? null
                : 'Laisser vide pour conserver le mot de passe actuel.',
            child: TextField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.lock_outline_rounded, size: 17),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Les roles Administrateur et Gerant donnent acces aux finances, aux '
            'statistiques et aux reglages. Accueil et Coach en sont exclus.',
            style: context.texts.bodySmall,
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              OutlinedButton(
                onPressed: () => Get.back<void>(),
                child: const Text('Annuler'),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.check_rounded, size: 17),
                label: const Text('Enregistrer'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Donnees ─────────────────────────────────────────────────────────────

class _DataTab extends GetView<SettingsController> {
  const _DataTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: <Widget>[
        SectionCard(
          title: 'Emplacement des donnees',
          subtitle: 'Base SQLite, photos et sauvegardes',
          icon: Icons.folder_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              InfoRow(
                label: 'Dossier',
                value: DatabaseProvider.to.dataDir,
                icon: Icons.folder_open_rounded,
              ),
              Obx(
                () => InfoRow(
                  label: 'Taille de la base',
                  value: controller.dbSize.value,
                  icon: Icons.storage_rounded,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: controller.openDataFolder,
                    icon: const Icon(Icons.folder_open_rounded, size: 16),
                    label: const Text('Ouvrir le dossier'),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: controller.backup,
                    icon: const Icon(Icons.backup_rounded, size: 17),
                    label: const Text('Sauvegarder la base'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Jeu de donnees',
          subtitle: 'Demonstration et remise a zero',
          icon: Icons.dataset_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'A la premiere ouverture, IronCore genere une annee d\'activite '
                'fictive pour que les statistiques soient exploitables tout de '
                'suite. Effacez ces donnees avant de mettre la salle en '
                'exploitation reelle.',
                style: context.texts.bodySmall,
              ),
              const SizedBox(height: 18),
              Row(
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: controller.regenerateDemoData,
                    icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                    label: const Text('Regenerer la demonstration'),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: controller.wipeData,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                    ),
                    icon: const Icon(Icons.delete_forever_rounded, size: 16),
                    label: const Text('Effacer toutes les donnees'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.fitness_center_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      '${AppConstants.appName} · ${AppConstants.appTagline}',
                      style: context.texts.titleSmall,
                    ),
                    Text(
                      'Application locale : aucune donnee ne quitte ce poste.',
                      style: context.texts.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
